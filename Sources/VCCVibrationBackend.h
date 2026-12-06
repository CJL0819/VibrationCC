#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Thin adapter for the same global vibration switch used by Accessibility.
/// There is intentionally no guessed CFPreferences fallback.
@interface VCCVibrationBackend : NSObject

@property (nonatomic, readonly, getter=isAvailable) BOOL available;

/// Returns NO if the required system API is unavailable; never invents a state.
- (BOOL)readEnabled:(BOOL *)enabled;

/// Calls the system setter. The caller must read back before claiming success.
- (BOOL)requestEnabled:(BOOL)enabled;

@end

NS_ASSUME_NONNULL_END
