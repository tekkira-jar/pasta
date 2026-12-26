// HUDMainWindow.mm

#import "HUDMainWindow.h"
#import <objc/runtime.h>
#import <objc/message.h>
#include "obfusheader.h"

static BOOL mvRetYes(id self, SEL _cmd) { return YES; }
static BOOL mvRetNo(id self, SEL _cmd) { return NO; }

@implementation MVWindow

+ (void)load
{
    Class c = self;
    char enc[8];
    const char *bt = @encode(BOOL);
    enc[0] = bt ? bt[0] : 'c';
    enc[1] = '@'; enc[2] = ':'; enc[3] = 0;
    class_addMethod(c, sel_registerName(OBF("_isSystemWindow")), (IMP)mvRetYes, enc);
    class_addMethod(c, sel_registerName(OBF("_isWindowServerHostingManaged")), (IMP)mvRetNo, enc);
    class_addMethod(c, sel_registerName(OBF("_isSecure")), (IMP)mvRetNo, enc);
    class_addMethod(c, sel_registerName(OBF("_shouldCreateContextAsSecure")), (IMP)mvRetNo, enc);
}

- (instancetype)initWithFrame:(CGRect)frame
{
    SEL attachedInit = NSSelectorFromString(@"_initWithFrame:attached:");
    if ([UIWindow instancesRespondToSelector:attachedInit]) {
        struct objc_super superInfo = { self, [UIWindow class] };
        self = ((id (*)(struct objc_super *, SEL, CGRect, BOOL))objc_msgSendSuper)(&superInfo, attachedInit, frame, NO);
    } else {
        self = [super initWithFrame:frame];
    }
    if (self) {
        self.backgroundColor = [UIColor clearColor];
    }
    return self;
}

@end
