// Renders waveform glyph refinements for review. Not part of the package.
#import <UIKit/UIKit.h>
#import <stdio.h>

static UIImage *VCCImage(CGFloat width, CGFloat height, CGFloat scale,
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

// Waveform bars centred on x = 12 of the 24 point grid, round caps, white.
static void VCCWaveform(CGContextRef context, const CGFloat *heights, int count,
                        CGFloat stroke, CGFloat spacing) {
    CGContextSaveGState(context);
    CGContextSetRGBStrokeColor(context, 1, 1, 1, 1);
    CGContextSetLineCap(context, kCGLineCapRound);
    CGFloat width = spacing * (count - 1);
    CGFloat x0 = 12 - width / 2;
    for (int i = 0; i < count; i++) {
        CGFloat x = x0 + i * spacing;
        UIBezierPath *line = [UIBezierPath bezierPath];
        [line moveToPoint:CGPointMake(x, 12 - heights[i] / 2)];
        [line addLineToPoint:CGPointMake(x, 12 + heights[i] / 2)];
        line.lineWidth = stroke;
        [line stroke];
    }
    CGContextRestoreGState(context);
}

static void VCCDrawCandidate(CGContextRef context, int candidate, CGRect box) {
    CGFloat scale = box.size.width / 24.0;
    CGContextSaveGState(context);
    CGContextTranslateCTM(context, CGRectGetMinX(box), CGRectGetMinY(box));
    CGContextScaleCTM(context, scale, scale);

    switch (candidate) {
        case 1: { // five bars, deep centre
            static const CGFloat heights[5] = {5.5, 11, 18, 11, 5.5};
            VCCWaveform(context, heights, 5, 2.6, 4.2);
            break;
        }
        case 2: { // five bars, soft envelope
            static const CGFloat heights[5] = {6.5, 12.5, 19, 12.5, 6.5};
            VCCWaveform(context, heights, 5, 2.4, 4.0);
            break;
        }
        case 3: { // six bars, twin peaks
            static const CGFloat heights[6] = {5, 10, 16.5, 16.5, 10, 5};
            VCCWaveform(context, heights, 6, 2.4, 3.4);
            break;
        }
        case 4: { // seven bars, fine but wide
            static const CGFloat heights[7] = {4.5, 8, 13, 17, 13, 8, 4.5};
            VCCWaveform(context, heights, 7, 2.2, 2.9);
            break;
        }
        default:
            break;
    }
    CGContextRestoreGState(context);
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc < 2) {
            printf("usage: wave_options <output png>\n");
            return 2;
        }
        NSString *path = [NSString stringWithUTF8String:argv[1]];
        const int count = 4;
        const CGFloat tileWidth = 120, tileHeight = 66, gap = 10, margin = 12,
                      labelHeight = 22, glyph = 30;

        UIImage *sheet = VCCImage(margin * 2 + tileWidth,
                                  margin * 2 + (tileHeight + labelHeight) * count + gap * (count - 1),
                                  3, ^(CGContextRef context) {
            for (int i = 1; i <= count; i++) {
                CGFloat y = margin + (i - 1) * (tileHeight + labelHeight + gap);
                [[UIColor colorWithWhite:0.44 alpha:1] setFill];
                [[UIBezierPath bezierPathWithRoundedRect:
                    CGRectMake(margin, y, tileWidth, tileHeight) cornerRadius:18] fill];
                CGContextSetRGBFillColor(context, 1, 1, 1, 1);
                CGContextSetRGBStrokeColor(context, 1, 1, 1, 1);
                VCCDrawCandidate(context, i,
                                 CGRectMake(margin + 14, y + (tileHeight - glyph) / 2,
                                            glyph, glyph));
                [[UIColor colorWithWhite:0.25 alpha:1] setFill];
                UIFont *font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
                [[NSString stringWithFormat:@"%d", i]
                    drawAtPoint:CGPointMake(margin + tileWidth / 2 - 5, y + tileHeight + 2)
                  withAttributes:@{NSFontAttributeName: font,
                                   NSForegroundColorAttributeName:
                                       [UIColor colorWithWhite:0.25 alpha:1]}];
            }
        });
        [UIImagePNGRepresentation(sheet) writeToFile:path atomically:YES];
        printf("wrote %s\n", [path UTF8String]);
    }
    return 0;
}
