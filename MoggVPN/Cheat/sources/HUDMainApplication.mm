
// ================================================================================
// Release channel: t.me/ImGui_Source_FIXNEY (ImGui Source)
// Second channel: t.me/il2cpp_src (shit src 🧨)
// Telegram bot: t.me/imguisource_bot
// ================================================================================

//
//  HUDMainApplication.mm
//  TrollSpeed
//
//  Created by Lessica on 2024/1/24.
//

#import <notify.h>
#import <pthread.h>
#import <mach/mach.h>
#import <mach-o/dyld.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include "obfusheader.h"

#import "pac_helper.h"
#import "UIEventFetcher.h"
#import "UIEventDispatcher.h"
#import "HUDMainApplication.h"
#import "HUDHelper.h"
#import "UIApplication+Private.h"

@implementation MVMainApplication

- (instancetype)init
{
    if (self = [super init])
    {
        {
            int outToken;
            notify_register_dispatch(NOTIFY_DESTROY_HUD, &outToken, dispatch_get_main_queue(), ^(int token) {
                notify_cancel(token);
                [self terminateWithSuccess];
            });
        }

        do {
            UIEventDispatcher *dispatcher = (UIEventDispatcher *)[self valueForKey:@(OBF("eventDispatcher"))];
            if (!dispatcher) break;

            SEL primeSel = sel_registerName(OBF("_installEventRunLoopSources:"));
            if ([dispatcher respondsToSelector:primeSel])
            {
                CFRunLoopRef mainRunLoop = CFRunLoopGetMain();
                ((void(*)(id,SEL,CFRunLoopRef))objc_msgSend)(dispatcher, primeSel, mainRunLoop);
            }
            else
            {
                IMP runMethodIMP = class_getMethodImplementation([self class], sel_registerName(OBF("_run")));
                if (!runMethodIMP) break;

                uint32_t *runMethodPtr = (uint32_t *)make_sym_readable((void *)runMethodIMP);

                void (*orig_UIEventDispatcher__primeSources_)(id _Nonnull, SEL _Nonnull, CFRunLoopRef) = NULL;
                for (int i = 0; i < 0x140; i++)
                {
                    // mov x2, x0
                    // mov x0, x?
                    if (runMethodPtr[i] != 0xaa0003e2 || (runMethodPtr[i + 1] & 0xff000000) != 0xaa000000)
                        continue;
                    
                    // bl -[UIEventDispatcher _primeSources:]
                    uint32_t blInst = runMethodPtr[i + 2];
                    uint32_t *blInstPtr = &runMethodPtr[i + 2];
                    if ((blInst & 0xfc000000) != 0x94000000) continue;

                    int32_t blOffset = blInst & 0x03ffffff;
                    if (blOffset & 0x02000000)
                        blOffset |= 0xfc000000;
                    blOffset <<= 2;

                    uint64_t blAddr = (uint64_t)blInstPtr + blOffset;
                    
                    // cbz x0, loc_?????????
                    uint32_t cbzInst = *((uint32_t *)make_sym_readable((void *)blAddr));
                    if ((cbzInst & 0xff000000) != 0xb4000000) continue;

                    orig_UIEventDispatcher__primeSources_ = (void (*)(id  _Nonnull __strong, SEL _Nonnull, CFRunLoopRef))make_sym_callable((void *)blAddr);
                }

                if (!orig_UIEventDispatcher__primeSources_) break;

                CFRunLoopRef mainRunLoop = CFRunLoopGetMain();
                orig_UIEventDispatcher__primeSources_(dispatcher, primeSel, mainRunLoop);
            }

            NSString *fetcherKey = @(OBF("eventFetcher"));
            UIEventFetcher *fetcher = [[objc_getClass("UIEventFetcher") alloc] init];
            [dispatcher setValue:fetcher forKey:fetcherKey];

            SEL sinkSel = sel_registerName(OBF("setEventFetcherSink:"));
            if ([fetcher respondsToSelector:sinkSel]) {
                ((void(*)(id,SEL,id))objc_msgSend)(fetcher, sinkSel, dispatcher);
            }
            else
            {
                /* Tested on iOS 15.1.1 and below */
                [fetcher setValue:dispatcher forKey:@(OBF("eventFetcherSink"))];
            }

            [self setValue:fetcher forKey:fetcherKey];
        } while (NO);
    }
    return self;
}

@end
