#import "VCCVibrationBackend.h"
#import <CoreFoundation/CoreFoundation.h>
#import <dlfcn.h>
#import <dispatch/dispatch.h>

// Candidate C declarations also used by an existing open-source CC module.
// SDK .tbd files confirm symbol names, not exact C types; see docs/IMPLEMENTATION.md.
typedef Boolean (*VCCGetVibrationDisabled)(void);
typedef void (*VCCSetVibrationDisabled)(Boolean disabled);

static VCCGetVibrationDisabled VCCGetDisabled = NULL;
static VCCSetVibrationDisabled VCCSetDisabled = NULL;

static void VCCResolveSystemAPI(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        // The system-library path and both exports exist in iOS 17 SDK stubs.
        // Keep the successful handle open while its function pointers are used.
        void *handle = dlopen("/usr/lib/libAccessibility.dylib", RTLD_NOW | RTLD_LOCAL);
        if (handle) {
            VCCGetVibrationDisabled getter =
                (VCCGetVibrationDisabled)dlsym(handle, "_AXSVibrationDisabled");
            VCCSetVibrationDisabled setter =
                (VCCSetVibrationDisabled)dlsym(handle, "_AXSSetVibrationDisabled");
            if (getter && setter) {
                VCCGetDisabled = getter;
                VCCSetDisabled = setter;
                return;
            }
            dlclose(handle);
        }
        NSLog(@"[VibrationCC] Global vibration symbols are unavailable.");
    });
}

@implementation VCCVibrationBackend

- (instancetype)init {
    self = [super init];
    if (self) {
        VCCResolveSystemAPI();
    }
    return self;
}

- (BOOL)isAvailable {
    return VCCGetDisabled != NULL && VCCSetDisabled != NULL;
}

- (BOOL)readEnabled:(BOOL *)enabled {
    if (!self.available || !enabled) {
        return NO;
    }
    // This API reports "disabled"; the CC button reports "enabled".
    *enabled = !VCCGetDisabled();
    return YES;
}

- (BOOL)requestEnabled:(BOOL)enabled {
    if (!self.available) {
        return NO;
    }
    VCCSetDisabled((Boolean)!enabled);
    return YES; // Invocation only. The module separately verifies by reading.
}

@end
