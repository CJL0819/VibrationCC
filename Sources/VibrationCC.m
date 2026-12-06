#import "VibrationCC.h"
#import "VCCVibrationBackend.h"
#import <dispatch/dispatch.h>

// Preserve the stock control's activation handler instead of turning its
// containing UIView into an accessibility element with no activation action.
static UIControl *VCCFindButtonControl(UIView *view) {
    if ([view isKindOfClass:[UIControl class]]) {
        return (UIControl *)view;
    }
    for (UIView *subview in view.subviews) {
        UIControl *control = VCCFindButtonControl(subview);
        if (control) {
            return control;
        }
    }
    return nil;
}

// Use public UIKit appearance forwarding as a re-read opportunity. Do not
// depend on an unverified private Darwin notification string for correctness.
@interface VCCAppearanceObserverController : UIViewController
@property (nonatomic, copy) void (^onAppearance)(void);
@end

@implementation VCCAppearanceObserverController
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (self.onAppearance) {
        self.onAppearance();
    }
}
@end

@interface VibrationCC ()
@property (nonatomic, strong) VCCVibrationBackend *backend;
@property (nonatomic, strong) VCCAppearanceObserverController *appearanceObserver;
@property (nonatomic, weak) UIViewController<CCUIContentModuleContentViewController> *moduleController;
@property (nonatomic, assign) NSUInteger writeGeneration;
- (void)refreshModuleState;
- (void)verifyEnabled:(BOOL)desired attempt:(NSUInteger)attempt generation:(NSUInteger)generation;
- (void)updateAccessibilityForController:(UIViewController *)controller;
- (void)showErrorWithKey:(NSString *)key;
@end

@implementation VibrationCC

- (instancetype)init {
    self = [super init];
    if (self) {
        _backend = [VCCVibrationBackend new];

        [[NSNotificationCenter defaultCenter]
            addObserver:self selector:@selector(applicationBecameActive:)
            name:UIApplicationDidBecomeActiveNotification object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (NSBundle *)moduleBundle {
    return [NSBundle bundleForClass:[VibrationCC class]];
}

- (NSString *)text:(NSString *)key {
    return [[self moduleBundle] localizedStringForKey:key value:key table:nil];
}

// The glyph art is a 34 point design; the bundled PNGs carry more pixels than
// their file scale, so the image is declared at the design size and Control
// Center always downsamples it instead of stretching a small bitmap.
static const CGFloat VCCGlyphPoints = 34.0;

static UIImage *VCCGlyphImage(NSBundle *bundle, NSString *name) {
    UIImage *image = [UIImage imageNamed:name inBundle:bundle
                 compatibleWithTraitCollection:nil];
    if (!image || image.size.width <= 0 || image.scale <= 0) {
        return image;
    }
    CGFloat pixels = image.size.width * image.scale;
    return [UIImage imageWithCGImage:image.CGImage
                               scale:pixels / VCCGlyphPoints
                         orientation:UIImageOrientationUp];
}

- (UIImage *)iconGlyph {
    return VCCGlyphImage([self moduleBundle], @"Glyph");
}

- (UIImage *)selectedIconGlyph {
    return VCCGlyphImage([self moduleBundle], @"GlyphOn");
}

- (UIColor *)selectedColor {
    return [UIColor systemBlueColor];
}

- (BOOL)isSelected {
    // Never report an optimistic state held in a separate plugin preference.
    BOOL enabled = NO;
    return [self.backend readEnabled:&enabled] ? enabled : NO;
}

- (void)setSelected:(BOOL)selected {
    if (![NSThread isMainThread]) {
        __weak VibrationCC *weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf setSelected:selected];
        });
        return;
    }

    NSUInteger generation = ++self.writeGeneration;
    if (![self.backend requestEnabled:selected]) {
        [self refreshModuleState];
        [self showErrorWithKey:@"API_UNAVAILABLE"];
        return;
    }
    [self verifyEnabled:selected attempt:0 generation:generation];
}

- (void)verifyEnabled:(BOOL)desired attempt:(NSUInteger)attempt
           generation:(NSUInteger)generation {
    if (generation != self.writeGeneration) {
        return; // A newer tap superseded this verification.
    }

    BOOL actual = NO;
    BOOL readable = [self.backend readEnabled:&actual];
    [self refreshModuleState];
    if (readable && actual == desired) {
        return;
    }
    if (!readable) {
        [self showErrorWithKey:@"API_UNAVAILABLE"];
        return;
    }

    // Allow bounded retries in case the system updates its cache asynchronously.
    // These finite retries are only for a user action, not a background poll.
    if (attempt < 3) {
        NSTimeInterval delay = 0.15 * (attempt + 1);
        __weak VibrationCC *weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
            (int64_t)(delay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [weakSelf verifyEnabled:desired attempt:attempt + 1
                    generation:generation];
            });
        return;
    }
    [self showErrorWithKey:@"VERIFY_FAILED"];
}

- (void)applicationBecameActive:(NSNotification *)notification {
    (void)notification;
    [self refreshModuleState];
}

- (void)refreshModuleState {
    if (![NSThread isMainThread]) {
        __weak VibrationCC *weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf refreshModuleState];
        });
        return;
    }
    [super refreshState];
    [self updateAccessibilityForController:self.moduleController];
}

// ControlCenterUIKit asks for the module's view through this method. CCUIToggleModule
// has no plain -contentViewController, so messaging it for one raises an exception
// and leaves the Control Center item empty.
- (UIViewController<CCUIContentModuleContentViewController> *)contentViewControllerForContext:(CCUIContentModuleContext *)context {
    if (self.moduleController) {
        return self.moduleController;
    }
    UIViewController<CCUIContentModuleContentViewController> *controller =
        [super contentViewControllerForContext:context];
    self.moduleController = controller;
    if (!self.appearanceObserver) {
        self.appearanceObserver = [VCCAppearanceObserverController new];
        __weak VibrationCC *weakSelf = self;
        self.appearanceObserver.onAppearance = ^{
            // Defer until the host finishes its own appearance transition.
            dispatch_async(dispatch_get_main_queue(), ^{
                [weakSelf refreshModuleState];
            });
        };
    }
    VCCAppearanceObserverController *observer = self.appearanceObserver;
    if (controller && observer.parentViewController != controller) {
        if (observer.parentViewController) {
            [observer willMoveToParentViewController:nil];
            [observer.view removeFromSuperview];
            [observer removeFromParentViewController];
        }
        [controller addChildViewController:observer];
        observer.view.frame = CGRectZero;
        observer.view.userInteractionEnabled = NO;
        observer.view.accessibilityElementsHidden = YES;
        [controller.view addSubview:observer.view];
        [observer didMoveToParentViewController:controller];
    }
    [self updateAccessibilityForController:controller];
    return controller;
}

// A host that asks the older way gets the same view.
- (UIViewController *)contentViewController {
    return [self contentViewControllerForContext:[self contentModuleContext]];
}

- (void)updateAccessibilityForController:(UIViewController *)controller {
    // Label the real UIControl; leave the host's default accessibility intact
    // if its private hierarchy changes and no standard control can be found.
    UIView *view = VCCFindButtonControl(controller.view);
    if (!view) {
        return;
    }
    BOOL enabled = NO;
    BOOL readable = [self.backend readEnabled:&enabled];
    view.isAccessibilityElement = YES;
    view.accessibilityLabel = [self text:@"MODULE_NAME"];
    view.accessibilityValue = [self text:
        readable ? (enabled ? @"ON" : @"OFF") : @"UNAVAILABLE"];
    view.accessibilityHint = [self text:@"TOGGLE_HINT"];
    view.accessibilityTraits = UIAccessibilityTraitButton |
        ((readable && enabled) ? UIAccessibilityTraitSelected : 0);
}

- (void)showErrorWithKey:(NSString *)key {
    NSLog(@"[VibrationCC] %@", [self text:key]);
    UIViewController *presenter = self.moduleController;
    if (!presenter.isViewLoaded || !presenter.view.window ||
        presenter.presentedViewController) {
        return; // Do not attempt to present on a detached CC module.
    }
    UIAlertController *alert = [UIAlertController
        alertControllerWithTitle:[self text:@"ERROR_TITLE"]
        message:[self text:key] preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:[self text:@"OK"]
        style:UIAlertActionStyleDefault handler:nil]];
    [presenter presentViewController:alert animated:YES completion:nil];
}

@end
