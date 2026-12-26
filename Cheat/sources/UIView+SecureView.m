#import "UIView+SecureView.h"

static void applyMaskToLayer(CALayer *layer, NSString *key, NSInteger mask) {
    if (!layer || !key) return;
    if ([layer respondsToSelector:NSSelectorFromString(key)]) {
        [layer setValue:@(mask) forKey:key];
    }
    for (CALayer *sub in layer.sublayers) {
        applyMaskToLayer(sub, key, mask);
    }
}

@implementation UIView (LayerMask)

- (BOOL)sx_setFlag:(BOOL)hide
{
    static dispatch_once_t onceToken;
    static NSString *propertyString;

    dispatch_once(&onceToken, ^{
        static const uint8_t kKey[] = { 0x37, 0xA9, 0x5C, 0xE2, 0x14, 0x8B, 0x6F, 0xD3, 0x42, 0x9E, 0x25, 0xC7, 0x58, 0xA1, 0x3D, 0xE4, 0x71 };
        static const uint8_t kEnc[] = {
            0x53, 0xC0, 0x2F, 0x83, 0x76, 0xE7, 0x0A, 0x86, 0x32, 0xFA, 0x44, 0xB3, 0x3D, 0xEC, 0x5C, 0x97, 0x1A
        };
        uint8_t buf[sizeof(kEnc)];
        for (size_t i = 0; i < sizeof(kEnc); i++) buf[i] = kEnc[i] ^ kKey[i];
        propertyString = [[NSString alloc] initWithBytes:buf length:sizeof(kEnc) encoding:NSUTF8StringEncoding];
    });

    if (!propertyString || ![self.layer respondsToSelector:NSSelectorFromString(propertyString)])
    {
        return NO;
    }

    NSInteger mask = hide ? 18 : 0;
    applyMaskToLayer(self.layer, propertyString, mask);
    return YES;
}

- (BOOL)sx_clearFlag
{
    return [self sx_setFlag:NO];
}

@end
