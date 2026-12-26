#pragma once
#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

bool MoggHudMode(void);
void MoggHudRun(void);
void MoggHudStart(void);
void MoggHudStop(void);
bool MoggHudActive(void);

#ifdef __cplusplus
}
#endif
