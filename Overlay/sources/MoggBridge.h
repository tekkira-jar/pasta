#pragma once
#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

bool MoggOverlayMode(void);
void MoggOverlayRun(void);
void MoggOverlayStart(void);
void MoggOverlayStop(void);
bool MoggOverlayActive(void);
const char *MoggOverlayDebug(void);

#ifdef __cplusplus
}
#endif
