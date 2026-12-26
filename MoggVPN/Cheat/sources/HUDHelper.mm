//
//  HUDHelper.mm
//  MoggVPN
//
//  In-process HUD lifecycle. The overlay lives inside the main application
//  process; no child daemon, fork, spawn or PID file is involved.
//

#import <Foundation/Foundation.h>
#import <unistd.h>

#import "HUDHelper.h"
#import "MoggBridge.h"

bool MoggHudMode(void)
{
    // The daemon entry point is intentionally disabled: the overlay is hosted
    // by the main application itself.
    return false;
}

BOOL BGIsRunning(void)
{
    return MVHudAttached() ? YES : NO;
}

void BGSetRunning(BOOL isEnabled)
{
    if (isEnabled) {
        MoggHudStart();
    } else {
        MoggHudStop();
    }
}

void MoggHudStart(void)
{
    if (MVHudAttached()) return;

    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            MoggHudStart();
        });
        return;
    }

    unlink("/tmp/.netd.state");

    if (MVHudAttach()) return;

    // The host scene can still be in a transition right after launch. Retry
    // once on the next runloop turn instead of leaving the HUD unavailable.
    static bool sRetryScheduled = false;
    if (!sRetryScheduled) {
        sRetryScheduled = true;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            sRetryScheduled = false;
            if (!MVHudAttached()) {
                MVHudAttach();
            }
        });
    }
}

void MoggHudStop(void)
{
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            MoggHudStop();
        });
        return;
    }

    // Detach on the next runloop turn: the Unload button inside the overlay
    // calls this from its own event handler, so tearing the window down
    // synchronously would release the sender while it is still on the stack.
    dispatch_async(dispatch_get_main_queue(), ^{
        MVHudDetach();
        unlink("/tmp/.netd.state");
    });
}

bool MoggHudActive(void)
{
    return MVHudAttached() ? true : false;
}
