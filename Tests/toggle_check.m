// Exercises the module's tap path without changing the current state: it writes
// the value the system already reports, then reads it back.
#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <stdio.h>
#import <unistd.h>

int main(int argc, char **argv) {
    @autoreleasepool {
        dlopen("/System/Library/PrivateFrameworks/"
               "ControlCenterUIKit.framework/ControlCenterUIKit", RTLD_NOW);
        if (argc < 2 || !dlopen(argv[1], RTLD_NOW)) {
            printf("usage: toggle_check <bundle executable>\n");
            return 2;
        }
        Class cls = NSClassFromString(@"VibrationCC");
        id module = [[cls alloc] init];

        SEL readSel = NSSelectorFromString(@"isSelected");
        BOOL (*read)(id, SEL) = (BOOL (*)(id, SEL))[module methodForSelector:readSel];
        BOOL before = read(module, readSel);
        printf("isSelected before: %d\n", (int)before);

        SEL setSel = NSSelectorFromString(@"setSelected:");
        NSMethodSignature *signature = [module methodSignatureForSelector:setSel];
        NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
        [invocation setTarget:module];
        [invocation setSelector:setSel];
        BOOL value = before; // same value: nothing changes on the device
        [invocation setArgument:&value atIndex:2];
        @try {
            [invocation invoke];
            printf("setSelected:%d returned\n", (int)value);
        } @catch (NSException *exception) {
            printf("setSelected threw %s: %s\n", [[exception name] UTF8String],
                   [[exception reason] UTF8String]);
            return 1;
        }

        usleep(800000);
        printf("isSelected after: %d\n", (int)read(module, readSel));
    }
    return 0;
}
