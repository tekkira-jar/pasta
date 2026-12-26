
// ================================================================================
// [TG] @imguisource_bot -> @ImGui_Source_FIXNEY (ImGui Source) -> @il2cpp_src (shit src 🧨)
// ================================================================================

#include <sys/syslimits.h>
#include <unistd.h>

// Defaults for building outside Theos:
//  - install prefix: empty (rootful). Rootless builds set "/var/jb".
//  - Overlay pid file shared by the writer (OverlayApp) and the reader (OverlayHelper).
#ifndef THEOS_PACKAGE_INSTALL_PREFIX
#define THEOS_PACKAGE_INSTALL_PREFIX ""
#endif
#ifndef PID_PATH
#define PID_PATH "/tmp/moggvpn.overlay.pid"
#endif

#ifdef XINA_SUPPORT // Only define this for rootful compilations that need support for xina
#define ROOT_PATH(cPath) !access("/var/LIY", F_OK) ? "/var/jb" cPath : cPath
#define ROOT_PATH_NS(path) !access("/var/LIY", F_OK) ? @"/var/jb" path : path
#define ROOT_PATH_NS_VAR !access("/var/LIY", F_OK) ? [@"/var/jb" stringByAppendingPathComponent:path] : path
#define ROOT_PATH_VAR(path) !access("/var/LIY", F_OK) ? ({ \
	char outPath[PATH_MAX]; \
	strlcpy(outPath, "/var/jb", PATH_MAX); \
	strlcat(outPath, path, PATH_MAX); \
	outPath; \
}) : path
#else
#define ROOT_PATH(cPath) THEOS_PACKAGE_INSTALL_PREFIX cPath
#define ROOT_PATH_NS(path) @THEOS_PACKAGE_INSTALL_PREFIX path
#define ROOT_PATH_NS_VAR(path) [@THEOS_PACKAGE_INSTALL_PREFIX stringByAppendingPathComponent:path]
#define ROOT_PATH_VAR(path) sizeof(THEOS_PACKAGE_INSTALL_PREFIX) > 1 ? ({ \
    char outPath[PATH_MAX]; \
    strlcpy(outPath, THEOS_PACKAGE_INSTALL_PREFIX, PATH_MAX); \
	strlcat(outPath, path, PATH_MAX); \
    outPath; \
}) : path
#endif
