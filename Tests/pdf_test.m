// Compares a PNG backed glyph with a PDF backed one when both are drawn larger
// than their natural size, to see which stays sharp. Not part of the package.
#import <UIKit/UIKit.h>
#import <stdio.h>

static void VCCDrawWaveform(CGContextRef context, CGFloat size) {
    static const CGFloat heights[5] = {8, 14, 21, 14, 8};
    const CGFloat spacing = 4.3;
    const CGFloat stroke = 2.7;
    CGFloat unit = size / 24.0;
    CGContextSaveGState(context);
    CGContextSetShouldAntialias(context, true);
    CGContextSetRGBStrokeColor(context, 0, 0, 0, 1);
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

static UIImage *VCCBitmap(CGFloat points, CGFloat scale, void (^draw)(CGContextRef)) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = scale;
    UIGraphicsImageRenderer *renderer =
        [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(points, points) format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        draw(context.CGContext);
    }];
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc < 2) {
            printf("usage: pdf_test <output directory>\n");
            return 2;
        }
        NSString *directory = [NSString stringWithUTF8String:argv[1]];

        // The glyph as a PDF page 34 by 34 points: the same artwork, vector.
        NSURL *pdfURL = [NSURL fileURLWithPath:
            [directory stringByAppendingPathComponent:@"glyph-test.pdf"]];
        UIGraphicsPDFRendererFormat *pdfFormat = [UIGraphicsPDFRendererFormat defaultFormat];
        UIGraphicsPDFRenderer *pdfRenderer =
            [[UIGraphicsPDFRenderer alloc] initWithBounds:CGRectMake(0, 0, 34, 34)
                                                  format:pdfFormat];
        NSData *pdf = [pdfRenderer PDFDataWithActions:^(UIGraphicsPDFRendererContext *context) {
            [context beginPage];
            CGContextRef cg = context.CGContext;
            CGContextSetRGBFillColor(cg, 1, 1, 1, 1);
            CGContextFillRect(cg, CGRectMake(0, 0, 34, 34));
            VCCDrawWaveform(cg, 34);
        }];
        [pdf writeToURL:pdfURL atomically:YES];

        // The same artwork as a 34 point @3x PNG, the way the bundle ships it.
        UIImage *png = VCCBitmap(34, 3, ^(CGContextRef context) {
            CGContextSetRGBFillColor(context, 1, 1, 1, 1);
            CGContextFillRect(context, CGRectMake(0, 0, 34, 34));
            VCCDrawWaveform(context, 34);
        });
        NSData *pngData = UIImagePNGRepresentation(png);
        [pngData writeToFile:[directory stringByAppendingPathComponent:@"glyph-test.png"]
                  atomically:YES];

        UIImage *fromPNG = [UIImage imageWithData:pngData];
        UIImage *fromPDF = [UIImage imageWithContentsOfFile:pdfURL.path];
        printf("pdf file: %s, %lu bytes\n",
               [[NSFileManager defaultManager] fileExistsAtPath:pdfURL.path] ? "exists" : "missing",
               (unsigned long)pdf.length);
        printf("png image: size %.1f scale %.1f\n", fromPNG.size.width, fromPNG.scale);
        printf("pdf imageWithContentsOfFile: %s size %.1f\n",
               fromPDF ? "loaded" : "nil", fromPDF.size.width);
        UIImage *fromPDFData = [UIImage imageWithData:pdf];
        printf("pdf imageWithData: %s size %.1f scale %.1f\n",
               fromPDFData ? "loaded" : "nil", fromPDFData.size.width, fromPDFData.scale);
        CGImageSourceRef source = CGImageSourceCreateWithURL((__bridge CFURLRef)pdfURL, NULL);
        printf("ImageIO pdf source: %s, pages %lu\n", source ? "opened" : "nil",
               source ? (unsigned long)CGImageSourceGetCount(source) : 0UL);
        if (source) {
            CGImageRef page = CGImageSourceCreateImageAtIndex(source, 0, NULL);
            printf("ImageIO page zero: %s %zux%zu\n", page ? "decoded" : "nil",
                   page ? CGImageGetWidth(page) : (size_t)0,
                   page ? CGImageGetHeight(page) : (size_t)0);
            if (page) {
                CGImageRelease(page);
            }
            CFRelease(source);
        }
        if (!fromPDF && fromPDFData) {
            fromPDF = fromPDFData;
        }

        // Draw both at twice the natural size into a 4x bitmap and compare edges.
        for (NSString *name in @[@"from-png", @"from-pdf"]) {
            UIImage *image = [name isEqualToString:@"from-png"] ? fromPNG : fromPDF;
            if (!image) {
                continue;
            }
            UIImage *blown = VCCBitmap(68, 4, ^(CGContextRef context) {
                [image drawInRect:CGRectMake(0, 0, 68, 68)];
            });
            NSString *path = [directory stringByAppendingPathComponent:
                [NSString stringWithFormat:@"upscaled-%@.png", name]];
            [UIImagePNGRepresentation(blown) writeToFile:path atomically:YES];
            printf("wrote %s\n", [path UTF8String]);
        }
    }
    return 0;
}
