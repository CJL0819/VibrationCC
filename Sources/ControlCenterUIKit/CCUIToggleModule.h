// Minimal declarations of the ControlCenterUIKit API this module uses.
// The iOS SDK ships ControlCenterUIKit only as a link stub, without headers,
// so the interface CCUIToggleModule exposes is declared here.

#import <UIKit/UIKit.h>

@protocol CCUIContentModuleContentViewController <NSObject>
@optional
- (CGFloat)preferredExpandedContentHeight;
- (void)willTransitionToExpandedContentMode:(BOOL)expanded;
- (BOOL)providesOwnPlatter;
@end

@protocol CCUIContentModule <NSObject>
- (UIViewController *)contentViewController;
@optional
- (UIViewController *)backgroundViewController;
@end

@interface CCUIToggleModule : NSObject <CCUIContentModule>
@property (nonatomic, assign, getter=isSelected) BOOL selected;
@property (nonatomic, readonly) UIImage *iconGlyph;
@property (nonatomic, readonly) UIImage *selectedIconGlyph;
@property (nonatomic, readonly) UIColor *selectedColor;
- (void)refreshState;
- (UIViewController<CCUIContentModuleContentViewController> *)contentViewController;
@end
