#import <Foundation/Foundation.h>

#ifndef NOTIFY_DESTROY_HUD
#define NOTIFY_DESTROY_HUD "net.session.end"
#endif

#ifndef NOTIFY_READY_HUD
#define NOTIFY_READY_HUD "net.session.ready"
#endif

BOOL BGIsRunning(void);
void BGSetRunning(BOOL isEnabled);
