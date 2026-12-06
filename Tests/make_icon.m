// Draws the package icon and the settings icon. Not part of the package.
#import <UIKit/UIKit.h>
#import <stdio.h>

// The module's waveform, drawn into a square of the given side.
static void VCCDrawWaveform(CGContextRef context, CGFloat side) {
    static const CGFloat heights[5] = {8, 14, 21, 14, 8};
    const CGFloat spacing = 4.3;
    const CGFloat stroke = 2.7;
    CGFloat unit = side / 24.0;
    CGContextSaveGState(context);
    CGContextSetShouldAntialias(context, true);
    CGContextSetRGBStrokeColor(context, 1, 1, 1, 1);
    CGContextSetLineCap(context, kCGLineCapRound);
    CGFloat x0 = 12 - spacing * 2;
    for (int i = 0; i < 5; i++) {
        CGFloat x = (x0 + i * spacing) * unit;
        UIBezierPath *line = [UIBezierPath bezierPath];
        [line moveToPoint:CGPointMake(x, (12 - heights[i] / 2) * unit)];
        [line addLineToPoint:CGPointMake(x, (12 + heights[i] / 2) * unit)];
        line.lineWidth = stroke * unit;
        [line stroke];
    }
    CGContextRestoreGState(context);
}

static UIImage *VCCImage(CGFloat width, CGFloat height, CGFloat scale,
                         void (^draw)(CGContextRef)) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = scale;
    format.opaque = NO;
    UIGraphicsImageRenderer *renderer =
        [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(width, height) format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        draw(context.CGContext);
    }];
}

// A deep blue tile with the waveform: one family with the Control Center glyph,
// but shaped like a package icon.
static UIImage *VCCIcon(CGFloat points, CGFloat scale) {
    return VCCImage(points, points, scale, ^(CGContextRef context) {
        UIBezierPath *shape = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, 0, points, points)
                                                            cornerRadius:points * 0.225];
        [shape addClip];

        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        CGFloat colors[8] = {0.09, 0.15, 0.31, 1.0, 0.13, 0.38, 0.82, 1.0};
        CGFloat locations[2] = {0.0, 1.0};
        CGGradientRef gradient = CGGradientCreateWithColorComponents(space, colors, locations, 2);
        CGContextDrawLinearGradient(context, gradient,
                                    CGPointMake(0, points * 0.1),
                                    CGPointMake(points, points), 0);
        CGGradientRelease(gradient);

        CGFloat glow[8] = {1, 1, 1, 0.22, 1, 1, 1, 0.0};
        CGGradientRef shine = CGGradientCreateWithColorComponents(space, glow, locations, 2);
        CGContextDrawRadialGradient(context, shine,
                                    CGPointMake(points * 0.5, points * 0.12), 0,
                                    CGPointMake(points * 0.5, points * 0.12), points * 0.75, 0);
        CGGradientRelease(shine);
        CGColorSpaceRelease(space);

        CGFloat glyph = points * 0.54;
        CGContextSaveGState(context);
        CGContextTranslateCTM(context, (points - glyph) / 2, (points - glyph) / 2);
        VCCDrawWaveform(context, glyph);
        CGContextRestoreGState(context);
    });
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc < 2) {
            printf("usage: make_icon <output directory> [preview file]\n");
            return 2;
        }
        NSString *directory = [NSString stringWithUTF8String:argv[1]];

        // The master a package icon is made from: 1024 by 1024 pixels.
        NSData *masterPNG = UIImagePNGRepresentation(VCCIcon(512, 2));
        NSString *masterPath = [directory stringByAppendingPathComponent:@"icon-1024.png"];
        [masterPNG writeToFile:masterPath atomically:YES];
        printf("%s: %lu bytes\n", [masterPath UTF8String], (unsigned long)masterPNG.length);

        // The size package managers fetch over the network for the listing.
        NSData *smallPNG = UIImagePNGRepresentation(VCCIcon(256, 1));
        NSString *smallPath = [directory stringByAppendingPathComponent:@"icon-256.png"];
        [smallPNG writeToFile:smallPath atomically:YES];
        printf("%s: %lu bytes\n", [smallPath UTF8String], (unsigned long)smallPNG.length);

        // Settings and the Control Center gallery show 29 points.
        for (NSNumber *scale in @[@2, @3]) {
            NSData *png = UIImagePNGRepresentation(VCCIcon(29, scale.doubleValue));
            NSString *path = [directory stringByAppendingPathComponent:
                [NSString stringWithFormat:@"SettingsIcon@%@x.png", scale]];
            [png writeToFile:path atomically:YES];
            printf("%s: %lu bytes\n", [path UTF8String], (unsigned long)png.length);
        }

        if (argc > 2) {
            NSString *previewPath = [NSString stringWithUTF8String:argv[2]];
            UIImage *sheet = VCCImage(320, 160, 2, ^(CGContextRef context) {
                [[UIColor colorWithWhite:0.96 alpha:1] setFill];
                CGContextFillRect(context, CGRectMake(0, 0, 320, 160));
                [VCCIcon(96, 1) drawInRect:CGRectMake(24, 32, 96, 96)];
                [VCCIcon(58, 1) drawInRect:CGRectMake(148, 51, 58, 58)];
                [VCCIcon(29, 1) drawInRect:CGRectMake(226, 65, 29, 29)];
            });
            [UIImagePNGRepresentation(sheet) writeToFile:previewPath atomically:YES];
            printf("preview: %s\n", [previewPath UTF8String]);
        }
    }
    return 0;
}
