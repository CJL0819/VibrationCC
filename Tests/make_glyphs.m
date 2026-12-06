// Draws the module's glyph and settings icon and writes them as PNGs.
// Run it on the device after linking it by hand; it is not part of the package.
#import <UIKit/UIKit.h>
#import <stdio.h>

// The glyph is a five bar waveform: symmetric, round caps, bold enough to read
// in a Control Center pill. It is drawn in a 24 unit square and the caller gives
// the square its real point size.
static const CGFloat VCCGlyphPoints = 34;

static UIImage *VCCImageRect(CGFloat width, CGFloat height, CGFloat scale,
                            void (^draw)(CGContextRef context)) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = scale;
    format.opaque = NO;
    UIGraphicsImageRenderer *renderer =
        [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(width, height) format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        draw(context.CGContext);
    }];
}

static UIImage *VCCImage(CGFloat points, CGFloat scale,
                         void (^draw)(CGContextRef context)) {
    return VCCImageRect(points, points, scale, draw);
}

static void VCCDrawWaveform(CGContextRef context) {
    static const CGFloat heights[5] = {8, 14, 21, 14, 8};
    const CGFloat spacing = 4.3;
    const CGFloat stroke = 2.7;
    CGContextSaveGState(context);
    CGContextSetShouldAntialias(context, true);
    CGContextSetRGBStrokeColor(context, 1, 1, 1, 1);
    CGContextSetLineCap(context, kCGLineCapRound);
    CGFloat x0 = 12 - spacing * 2;
    for (int i = 0; i < 5; i++) {
        CGFloat x = x0 + i * spacing;
        UIBezierPath *line = [UIBezierPath bezierPath];
        [line moveToPoint:CGPointMake(x, 12 - heights[i] / 2)];
        [line addLineToPoint:CGPointMake(x, 12 + heights[i] / 2)];
        line.lineWidth = stroke;
        [line stroke];
    }
    CGContextRestoreGState(context);
}

// Draws the glyph, scaled from its 24 unit square into the given box.
static void VCCDrawGlyphInBox(CGContextRef context, CGRect box) {
    CGFloat scale = box.size.width / 24.0;
    CGContextSaveGState(context);
    CGContextTranslateCTM(context, CGRectGetMinX(box), CGRectGetMinY(box));
    CGContextScaleCTM(context, scale, scale);
    VCCDrawWaveform(context);
    CGContextRestoreGState(context);
}

static UIImage *VCCGlyph(CGFloat points, CGFloat scale) {
    return VCCImage(points, scale, ^(CGContextRef context) {
        VCCDrawGlyphInBox(context, CGRectMake(0, 0, points, points));
    });
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc < 2) {
            printf("usage: make_glyphs <output directory> [preview file]\n");
            return 2;
        }
        NSString *directory = [NSString stringWithUTF8String:argv[1]];

        if (argc > 2) {
            // A pill shaped like the Control Center one, with the glyph at its
            // real size, so the result can be judged before installing it.
            UIImage *preview = VCCImageRect(156, 90, 2, ^(CGContextRef context) {
                [[UIColor colorWithWhite:0.44 alpha:1] setFill];
                [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, 0, 156, 90)
                                                cornerRadius:26] fill];
                CGContextSetRGBFillColor(context, 1, 1, 1, 1);
                CGContextSetRGBStrokeColor(context, 1, 1, 1, 1);
                CGRect box = CGRectMake(22, (90 - VCCGlyphPoints) / 2,
                                        VCCGlyphPoints, VCCGlyphPoints);
                VCCDrawGlyphInBox(context, box);
                [[UIColor whiteColor] setFill];
                [[NSString stringWithFormat:@"振动  已开启"]
                    drawAtPoint:CGPointMake(74, 33)
                  withAttributes:@{
                      NSFontAttributeName: [UIFont systemFontOfSize:19 weight:UIFontWeightRegular],
                      NSForegroundColorAttributeName: [UIColor whiteColor]
                  }];
            });
            NSString *previewPath = [NSString stringWithUTF8String:argv[2]];
            [UIImagePNGRepresentation(preview) writeToFile:previewPath atomically:YES];
            printf("preview: %s\n", [previewPath UTF8String]);
        }

        for (NSNumber *scale in @[@2, @3]) {
            // Both states share the glyph; Control Center tints it with the
            // module's selected colour, and the pill's label names the state.
            // Twice the pixels of the file's scale: the module declares the
            // artwork as a 34 point glyph, so Control Center downsamples it
            // instead of stretching it.
            NSData *png = UIImagePNGRepresentation(
                VCCGlyph(VCCGlyphPoints, scale.doubleValue * 2));
            for (NSString *name in @[@"Glyph", @"GlyphOn"]) {
                NSString *path = [directory stringByAppendingPathComponent:
                    [NSString stringWithFormat:@"%@@%@x.png", name, scale]];
                [png writeToFile:path atomically:YES];
                printf("%s: %lu bytes\n", [path UTF8String], (unsigned long)png.length);
            }

            // 29 points, the size Settings and the Control Center gallery show.
            UIImage *settingsIcon = VCCImage(29, scale.doubleValue, ^(CGContextRef context) {
                [[UIColor colorWithRed:0.11 green:0.19 blue:0.29 alpha:1] setFill];
                [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(1, 1, 27, 27)
                                                cornerRadius:6.5] fill];
                CGContextSetRGBFillColor(context, 1, 1, 1, 1);
                CGContextSetRGBStrokeColor(context, 1, 1, 1, 1);
                VCCDrawGlyphInBox(context, CGRectMake(4, 4, 21, 21));
            });
            NSData *iconPNG = UIImagePNGRepresentation(settingsIcon);
            NSString *iconPath = [directory stringByAppendingPathComponent:
                [NSString stringWithFormat:@"SettingsIcon@%@x.png", scale]];
            [iconPNG writeToFile:iconPath atomically:YES];
            printf("%s: %lu bytes\n", [iconPath UTF8String], (unsigned long)iconPNG.length);
        }
    }
    return 0;
}
