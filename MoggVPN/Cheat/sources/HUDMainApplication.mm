// HUDMainApplication.mm
// MoggVPN

#import <notify.h>
#import <stdint.h>

#import "HUDMainApplication.h"
#import "HUDHelper.h"
#import "UIApplication+Private.h"

@implementation MVMainApplication

- (instancetype)init
{
    self = [super init];
    if (self) {
        int outToken;
        notify_register_dispatch(NOTIFY_DESTROY_HUD, &outToken, dispatch_get_main_queue(), ^(int token) {
            notify_cancel(token);
            [self terminateWithSuccess];
        });
    }
    return self;
}

@end
