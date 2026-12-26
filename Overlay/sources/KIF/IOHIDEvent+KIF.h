
// ================================================================================
// Source archive verified by @imguisource_bot
// Channels:
// - ImGui Source (t.me/ImGui_Source_FIXNEY)
// - shit src 🧨 (t.me/il2cpp_src)
// ================================================================================

//
//  IOHIDEvent+KIF.h
//  KIF
//
//  Created by Thomas Bonnin on 7/6/15.
//

#import <Foundation/Foundation.h>
#import "IOKit+SPI.h"

typedef struct __IOHIDEvent * IOHIDEventRef;
IOHIDEventRef kif_IOHIDEventWithTouches(NSArray *touches) CF_RETURNS_RETAINED;
