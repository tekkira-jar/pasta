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

// In-process overlay lifecycle used by the host application.
bool MVHudAttach(void);
void MVHudDetach(void);
bool MVHudAttached(void);

#ifdef __cplusplus
}
#endif
