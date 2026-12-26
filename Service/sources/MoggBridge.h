#pragma once
#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

bool MoggSvcMode(void);
void MoggSvcRun(void);
void MoggSvcStart(void);
void MoggSvcStop(void);
bool MoggSvcActive(void);
const char *MoggSvcDebug(void);

#ifdef __cplusplus
}
#endif
