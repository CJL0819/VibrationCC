// Prints the runtime interface of ControlCenterUIKit's CCUIToggleModule and of
// the principal class of each bundle given on the command line, so the module's
// overrides can be compared with a bundle known to work on this device.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <dlfcn.h>
#import <stdio.h>

static void VCCDumpClass(Class cls) {
    if (!cls) {
        printf("  (no class)\n");
        return;
    }
    printf("  class %s, superclass %s\n", class_getName(cls),
           class_getSuperclass(cls) ? class_getName(class_getSuperclass(cls)) : "(none)");
    unsigned int count = 0;
    Method *methods = class_copyMethodList(cls, &count);
    printf("  instance methods (%u):", count);
    for (unsigned int i = 0; i < count; i++) {
        printf(" %s", sel_getName(method_getName(methods[i])));
    }
    printf("\n");
    free(methods);
    methods = class_copyMethodList(object_getClass(cls), &count);
    printf("  class methods (%u):", count);
    for (unsigned int i = 0; i < count; i++) {
        printf(" %s", sel_getName(method_getName(methods[i])));
    }
    printf("\n");
    free(methods);
}

int main(int argc, char **argv) {
    @autoreleasepool {
        void *ccui = dlopen("/System/Library/PrivateFrameworks/"
                            "ControlCenterUIKit.framework/ControlCenterUIKit",
                            RTLD_NOW);
        printf("ControlCenterUIKit: %s\n", ccui ? "opened" : dlerror());
        printf("CCUIToggleModule:\n");
        VCCDumpClass(NSClassFromString(@"CCUIToggleModule"));
        printf("CCUIContentModuleContext:\n");
        VCCDumpClass(NSClassFromString(@"CCUIContentModuleContext"));

        for (int i = 1; i < argc; i++) {
            NSBundle *bundle = [NSBundle bundleWithPath:
                [NSString stringWithUTF8String:argv[i]]];
            NSString *executable = [bundle executablePath];
            printf("\n== %s\n", argv[i]);
            printf("bundle: %s, executable: %s\n", bundle ? "read" : "unread",
                   executable ? [executable UTF8String] : "(none)");
            NSDictionary *info = [bundle infoDictionary];
            printf("NSPrincipalClass=%s CCSToggle=%s\n",
                   [[info objectForKey:@"NSPrincipalClass"] UTF8String] ?: "(none)",
                   info[@"CCSToggle"] ? "yes" : "no");
            void *handle = executable ? dlopen([executable UTF8String], RTLD_NOW) : NULL;
            printf("loaded: %s\n", handle ? "yes" : dlerror());
            NSString *principal = info[@"NSPrincipalClass"];
            if (principal) {
                VCCDumpClass(NSClassFromString(principal));
            }
        }
    }
    return 0;
}
