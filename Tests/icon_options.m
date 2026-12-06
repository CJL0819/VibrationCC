// Renders a sheet of icon designs for review. Not part of the package.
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

static void VCCBody(CGContextRef context, BOOL filled, CGFloat stroke) {
    CGRect rect = CGRectMake(8.2, 2.6, 7.6, 18.8);
    UIBezierPath *body = [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:2.8];
    if (filled) {
        CGContextSetRGBFillColor(context, 1, 1, 1, 1);
        CGContextAddPath(context, body.CGPath);
        CGContextFillPath(context);
        CGContextSetBlendMode(context, kCGBlendModeClear);
        UIBezierPath *home = [UIBezierPath bezierPathWithRoundedRect:
            CGRectMake(CGRectGetMidX(rect) - 1.5, CGRectGetMaxY(rect) - 3.4, 3.0, 1.5)
                                                           cornerRadius:0.75];
        CGContextAddPath(context, home.CGPath);
        CGContextFillPath(context);
        CGContextSetBlendMode(context, kCGBlendModeNormal);
    } else {
        body.lineWidth = stroke;
        [body stroke];
    }
}

static void VCCWaves(CGContextRef context, int count, CGFloat stroke,
                     const CGFloat *radii, CGFloat spread) {
    CGContextSetLineCap(context, kCGLineCapRound);
    for (int i = 0; i < count; i++) {
        UIBezierPath *right = [UIBezierPath bezierPathWithArcCenter:CGPointMake(15.8, 12)
                                                            radius:radii[i]
                                                        startAngle:-M_PI * spread
                                                          endAngle:M_PI * spread
                                                         clockwise:YES];
        right.lineWidth = stroke;
        [right stroke];
        UIBezierPath *left = [UIBezierPath bezierPathWithArcCenter:CGPointMake(8.2, 12)
                                                           radius:radii[i]
                                                       startAngle:M_PI * (1 - spread)
                                                         endAngle:M_PI * (1 + spread)
                                                        clockwise:YES];
        left.lineWidth = stroke;
        [left stroke];
    }
}

static void VCCBars(CGContextRef context, const CGFloat *offsets, const CGFloat *heights,
                    int count, CGFloat stroke) {
    CGContextSetLineCap(context, kCGLineCapRound);
    for (int i = 0; i < count; i++) {
        CGFloat h = heights[i];
        UIBezierPath *right = [UIBezierPath bezierPath];
        [right moveToPoint:CGPointMake(15.8 + offsets[i], 12 - h / 2)];
        [right addLineToPoint:CGPointMake(15.8 + offsets[i], 12 + h / 2)];
        right.lineWidth = stroke;
        [right stroke];
        UIBezierPath *left = [UIBezierPath bezierPath];
        [left moveToPoint:CGPointMake(8.2 - offsets[i], 12 - h / 2)];
        [left addLineToPoint:CGPointMake(8.2 - offsets[i], 12 + h / 2)];
        left.lineWidth = stroke;
        [left stroke];
    }
}

// Each design draws on the usual 24 point grid with a white template colour.
static void VCCDrawDesign(CGContextRef context, int design) {
    CGContextSaveGState(context);
    CGContextSetRGBStrokeColor(context, 1, 1, 1, 1);
    CGContextSetRGBFillColor(context, 1, 1, 1, 1);
    CGContextSetShouldAntialias(context, true);
    CGContextSetLineJoin(context, kCGLineJoinRound);

    static const CGFloat three[3] = {3.1, 5.3, 7.5};
    static const CGFloat two[2] = {3.6, 6.6};
    static const CGFloat twoWide[2] = {3.4, 6.2};
    static const CGFloat barOffsets[3] = {2.6, 4.4, 6.2};
    static const CGFloat barHeights[3] = {11, 7.5, 4};

    switch (design) {
        case 1: // solid phone, three arcs
            VCCBody(context, YES, 0);
            VCCWaves(context, 3, 1.9, three, 0.29);
            break;
        case 2: // solid phone, two heavier arcs
            VCCBody(context, YES, 0);
            VCCWaves(context, 2, 2.5, two, 0.33);
            break;
        case 3: // solid phone, vibration bars
            VCCBody(context, YES, 0);
            VCCBars(context, barOffsets, barHeights, 3, 2.0);
            break;
        case 4: // outlined phone, three arcs
            VCCBody(context, NO, 2.0);
            VCCWaves(context, 3, 2.0, twoWide, 0.30);
            break;
        case 5: { // bare vibrator: centre bar with arcs
            UIBezierPath *bar = [UIBezierPath bezierPathWithRoundedRect:
                CGRectMake(11.3, 3.6, 1.8, 16.8) cornerRadius:0.9];
            [bar fill];
            static const CGFloat bare[3] = {3.4, 5.9, 8.4};
            VCCWaves(context, 3, 2.0, bare, 0.30);
            break;
        }
        case 6: { // waveform bars only, tallest in the middle
            static const CGFloat heights[5] = {4, 9, 16, 9, 4};
            CGContextSetLineCap(context, kCGLineCapRound);
            for (int i = 0; i < 5; i++) {
                CGFloat x = 4.2 + i * 3.9;
                UIBezierPath *line = [UIBezierPath bezierPath];
                [line moveToPoint:CGPointMake(x, 12 - heights[i] / 2)];
                [line addLineToPoint:CGPointMake(x, 12 + heights[i] / 2)];
                line.lineWidth = 2.4;
                [line stroke];
            }
            break;
        }
        default:
            break;
    }
    CGContextRestoreGState(context);
}

static void VCCDrawGlyph(CGContextRef context, int design, CGRect box) {
    CGContextSaveGState(context);
    CGFloat scale = box.size.width / 24.0;
    CGContextTranslateCTM(context, CGRectGetMinX(box), CGRectGetMinY(box));
    CGContextScaleCTM(context, scale, scale);
    VCCDrawDesign(context, design);
    CGContextRestoreGState(context);
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc < 2) {
            printf("usage: icon_options <output png>\n");
            return 2;
        }
        NSString *path = [NSString stringWithUTF8String:argv[1]];
        const int count = 6;
        const CGFloat tile = 84, gap = 10, margin = 12, label = 20, glyph = 30;

        UIImage *sheet = VCCImage(margin * 2 + tile * 3 + gap * 2,
                                  margin * 2 + (tile + label) * 2 + gap,
                                  3, ^(CGContextRef context) {
            for (int i = 1; i <= count; i++) {
                int column = (i - 1) % 3;
                int row = (i - 1) / 3;
                CGFloat x = margin + column * (tile + gap);
                CGFloat y = margin + row * (tile + label + gap);

                [[UIColor colorWithWhite:0.44 alpha:1] setFill];
                [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(x, y, tile, tile)
                                                cornerRadius:20] fill];
                CGContextSetRGBFillColor(context, 1, 1, 1, 1);
                CGContextSetRGBStrokeColor(context, 1, 1, 1, 1);
                VCCDrawGlyph(context, i,
                             CGRectMake(x + (tile - glyph) / 2, y + (tile - glyph) / 2,
                                        glyph, glyph));

                NSString *labelText = [NSString stringWithFormat:@"%d", i];
                NSDictionary *attributes = @{
                    NSFontAttributeName: [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold],
                    NSForegroundColorAttributeName: [UIColor colorWithWhite:0.25 alpha:1]
                };
                [labelText drawAtPoint:CGPointMake(x + tile / 2 - 4, y + tile + 2)
                        withAttributes:attributes];
            }
        });
        [UIImagePNGRepresentation(sheet) writeToFile:path atomically:YES];
        printf("wrote %s\n", [path UTF8String]);
    }
    return 0;
}
