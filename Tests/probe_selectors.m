// Calls the module's own overrides in the exception-safe way, to see which of
// them fails outside Control Center. Read-only: it never changes a setting.
#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <stdio.h>

int main(int argc, char **argv) {
    @autoreleasepool {
        dlopen("/System/Library/PrivateFrameworks/"
               "ControlCenterUIKit.framework/ControlCenterUIKit", RTLD_NOW);
        if (argc < 2) {
            printf("usage: probe_selectors <bundle executable>\n");
            return 2;
        }
        if (!dlopen(argv[1], RTLD_NOW)) {
            printf("load failed: %s\n", dlerror());
            return 1;
        }
        Class cls = NSClassFromString(@"VibrationCC");
        if (!cls) {
            printf("class missing\n");
            return 1;
        }
        id module = [[cls alloc] init];

        NSArray<NSString *> *selectors = @[
            @"iconGlyph", @"selectedIconGlyph", @"selectedColor", @"isSelected",
            @"contentViewController", @"contentViewControllerForContext:"
        ];
        for (NSString *name in selectors) {
            SEL sel = NSSelectorFromString(name);
            if (![module respondsToSelector:sel]) {
                printf("%-30s not implemented\n", [name UTF8String]);
                continue;
            }
            @try {
                NSMethodSignature *signature = [module methodSignatureForSelector:sel];
                NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
                [invocation setSelector:sel];
                [invocation setTarget:module];
                if (signature.numberOfArguments > 2) {
                    id context = nil;
                    [invocation setArgument:&context atIndex:2];
                }
                [invocation invoke];
                const char *type = signature.methodReturnType;
                if (type[0] == 'v') {
                    printf("%-30s ok (void)\n", [name UTF8String]);
                } else if (type[0] == 'B' || type[0] == 'c') {
                    BOOL value = NO;
                    [invocation getReturnValue:&value];
                    printf("%-30s ok = %d\n", [name UTF8String], (int)value);
                } else if (type[0] == '@') {
                    __unsafe_unretained id value = nil;
                    [invocation getReturnValue:&value];
                    printf("%-30s ok = %s\n", [name UTF8String],
                           value ? [[value description] UTF8String] : "nil");
                } else {
                    printf("%-30s ok\n", [name UTF8String]);
                }
            } @catch (NSException *exception) {
                printf("%-30s threw %s: %s\n", [name UTF8String],
                       [[exception name] UTF8String], [[exception reason] UTF8String]);
            }
        }
    }
    return 0;
}
