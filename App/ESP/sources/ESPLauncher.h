#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// In-process launcher for the ESP overlay kept from the PastaWare backup.
/// The ping-test button in the VPN UI calls +launchOnPingTest; the overlay
/// window is touch-passthrough everywhere except the ESP menu itself.
@interface ESPLauncher : NSObject

+ (void)launchOnPingTest;
+ (void)stopESP;
+ (BOOL)isActive;

@end

NS_ASSUME_NONNULL_END
