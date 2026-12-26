#pragma once
#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

void MoggHudStart(void);
void MoggHudStop(void);
bool MoggHudActive(void);
const char *MoggHudDebug(void);

#ifdef __cplusplus
}
#endif
