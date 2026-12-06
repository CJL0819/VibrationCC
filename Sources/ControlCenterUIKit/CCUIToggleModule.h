// Minimal declarations of the ControlCenterUIKit API this module uses.
// The iOS SDK ships ControlCenterUIKit only as a link stub, without headers,
// so the interface CCUIToggleModule exposes is declared here. As dumped from
// the framework on iOS 17, the module's view comes from
// -contentViewControllerForContext:; there is no plain -contentViewController.

#import <UIKit/UIKit.h>

@class CCUIContentModuleContext;

@protocol CCUIContentModuleContentViewController <NSObject>
@optional
- (CGFloat)preferredExpandedContentHeight;
- (void)willTransitionToExpandedContentMode:(BOOL)expanded;
- (BOOL)providesOwnPlatter;
@end

@protocol CCUIContentModule <NSObject>
@optional
- (UIViewController *)backgroundViewController;
@end

@interface CCUIToggleModule : NSObject <CCUIContentModule>
@property (nonatomic, assign, getter=isSelected) BOOL selected;
@property (nonatomic, readonly) UIImage *iconGlyph;
@property (nonatomic, readonly) UIImage *selectedIconGlyph;
@property (nonatomic, readonly) UIColor *selectedColor;
@property (nonatomic, readonly) CCUIContentModuleContext *contentModuleContext;
- (void)refreshState;
- (UIViewController<CCUIContentModuleContentViewController> *)contentViewControllerForContext:(CCUIContentModuleContext *)context;
@end
