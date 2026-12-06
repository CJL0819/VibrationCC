// On-device check for the private API and the installed module bundle.
// Build, sign and run it by hand; it is not part of the package.
#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <stdio.h>

typedef Boolean (*VCCGetVibrationDisabled)(void);
typedef void (*VCCSetVibrationDisabled)(Boolean);

int main(int argc, char **argv) {
    @autoreleasepool {
        void *ax = dlopen("/usr/lib/libAccessibility.dylib", RTLD_NOW);
        printf("libAccessibility: %s\n", ax ? "opened" : dlerror());

        VCCGetVibrationDisabled get =
            ax ? (VCCGetVibrationDisabled)dlsym(ax, "_AXSVibrationDisabled") : NULL;
        VCCSetVibrationDisabled set =
            ax ? (VCCSetVibrationDisabled)dlsym(ax, "_AXSSetVibrationDisabled") : NULL;
        printf("_AXSVibrationDisabled: %s\n", get ? "found" : "missing");
        printf("_AXSSetVibrationDisabled: %s\n", set ? "found" : "missing");
        if (get) {
            printf("vibration disabled now: %d\n", (int)get());
        }

        void *ccui = dlopen("/System/Library/PrivateFrameworks/"
                            "ControlCenterUIKit.framework/ControlCenterUIKit",
                            RTLD_NOW);
        printf("ControlCenterUIKit: %s\n", ccui ? "opened" : dlerror());
        printf("CCUIToggleModule: %s\n",
               NSClassFromString(@"CCUIToggleModule") ? "present" : "missing");

        if (argc > 1) {
            void *module = dlopen(argv[1], RTLD_NOW);
            printf("module bundle: %s\n", module ? "opened" : dlerror());
            Class cls = NSClassFromString(@"VibrationCC");
            printf("VibrationCC: %s\n", cls ? "present" : "missing");
            if (cls) {
                id instance = [[cls alloc] init];
                SEL isSelected = NSSelectorFromString(@"isSelected");
                BOOL (*readSelected)(id, SEL) =
                    (BOOL (*)(id, SEL))[instance methodForSelector:isSelected];
                printf("isSelected: %d\n", (int)readSelected(instance, isSelected));

                SEL glyph = NSSelectorFromString(@"iconGlyph");
                id (*readGlyph)(id, SEL) =
                    (id (*)(id, SEL))[instance methodForSelector:glyph];
                printf("iconGlyph: %s\n", readGlyph(instance, glyph) ? "image" : "nil");

                NSBundle *bundle = [NSBundle bundleWithPath:
                    [[NSString stringWithUTF8String:argv[1]] stringByDeletingLastPathComponent]];
                NSString *label = [bundle localizedStringForKey:@"MODULE_NAME"
                                                          value:@"?"
                                                          table:nil];
                printf("localized MODULE_NAME: %s\n", [label UTF8String]);
            }
        }
    }
    return 0;
}
