// Bypass.mm — best-effort client-side hygiene for the sideloaded build.
// Targets the vectors that are actually present in this title (no managed
// ACTk/guard classes in the dump): dyld image enumeration, dladdr leaks,
// debugger attach flags, and ObjC-level jailbreak/path probes from SDKs.
// Deliberately NOT touched: DeviceCheck/App Attest token flow and any
// network/telemetry heartbeat — blocking those flags harder than the patch.

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import <mach-o/dyld.h>
#import <mach-o/loader.h>
#import <mach-o/nlist.h>
#import <mach/mach.h>
#import <objc/runtime.h>
#import <string.h>
#include "obfusheader.h"

// iPhoneOS SDK does not ship <sys/ptrace.h>; declare the SPI directly.
#ifndef PT_DENY_ATTACH
#define PT_DENY_ATTACH 31
#endif
extern int ptrace(int request, pid_t pid, const char *addr, int data);

static const char *const kPWMarker = OBF("libgraphicshelpers");

#pragma mark - dyld image hiding (classic indirect-symbol images only)

static uint32_t (*origPWImageCount)(void) = NULL;
static const char *(*origPWImageName)(uint32_t) = NULL;
static const struct mach_header *(*origPWImageHeader)(uint32_t) = NULL;
static int (*origPWdladdr)(const void *, Dl_info *) = NULL;

static BOOL PWIsOurImage(uint32_t index)
{
    if (!origPWImageName) return NO;
    const char *name = origPWImageName(index);
    return name && strstr(name, kPWMarker) != NULL;
}

static uint32_t PWMapLogicalIndex(uint32_t logical)
{
    if (!origPWImageCount) return UINT32_MAX;
    uint32_t total = origPWImageCount();
    uint32_t seen = 0;
    for (uint32_t i = 0; i < total; i++) {
        if (PWIsOurImage(i)) continue;
        if (seen == logical) return i;
        seen++;
    }
    return UINT32_MAX;
}

static uint32_t PWImageCount(void)
{
    if (!origPWImageCount) return 0;
    uint32_t total = origPWImageCount();
    uint32_t hidden = 0;
    for (uint32_t i = 0; i < total; i++) {
        if (PWIsOurImage(i)) hidden++;
    }
    return total > hidden ? total - hidden : total;
}

static const char *PWImageName(uint32_t index)
{
    uint32_t mapped = PWMapLogicalIndex(index);
    if (mapped == UINT32_MAX || !origPWImageName) return NULL;
    return origPWImageName(mapped);
}

static const struct mach_header *PWImageHeader(uint32_t index)
{
    uint32_t mapped = PWMapLogicalIndex(index);
    if (mapped == UINT32_MAX || !origPWImageHeader) return NULL;
    return origPWImageHeader(mapped);
}

static int PWdladdr(const void *addr, Dl_info *info)
{
    if (!origPWdladdr) return 0;
    int result = origPWdladdr(addr, info);
    if (result && info && info->dli_fname && strstr(info->dli_fname, kPWMarker)) {
        const char *mainName = origPWImageName ? origPWImageName(0) : NULL;
        if (mainName) {
            info->dli_fname = mainName;
        }
        if (origPWImageHeader) {
            info->dli_fbase = (void *)origPWImageHeader(0);
            info->dli_saddr = NULL;
            info->dli_sname = NULL;
        }
    }
    return result;
}

static void PWRebindImages(void)
{
    uint32_t images = _dyld_image_count();

    for (uint32_t img = 0; img < images; img++) {
        const struct mach_header_64 *header =
            (const struct mach_header_64 *)_dyld_get_image_header(img);
        if (!header || header->magic != MH_MAGIC_64) continue;

        const struct symtab_command *symtab = NULL;
        const struct dysymtab_command *dysymtab = NULL;
        uint64_t textVmaddr = 0;
        BOOL chained = NO;

        struct load_command *cmd = (struct load_command *)((uintptr_t)header + sizeof(struct mach_header_64));
        for (uint32_t c = 0; c < header->ncmds; c++) {
            if (cmd->cmd == LC_SEGMENT_64) {
                struct segment_command_64 *seg = (struct segment_command_64 *)cmd;
                if (strcmp(seg->segname, "__TEXT") == 0) {
                    textVmaddr = seg->vmaddr;
                }
            } else if (cmd->cmd == LC_SYMTAB) {
                symtab = (const struct symtab_command *)cmd;
            } else if (cmd->cmd == LC_DYSYMTAB) {
                dysymtab = (const struct dysymtab_command *)cmd;
            } else if (cmd->cmd == LC_DYLD_CHAINED_FIXUPS) {
                chained = YES;
            }
            cmd = (struct load_command *)((uintptr_t)cmd + cmd->cmdsize);
        }

        // Chained-fixup images encode binds differently; classic indirect
        // symbol patching would corrupt them, so leave those images alone.
        if (chained || !symtab || !dysymtab) continue;

        uintptr_t slide = (uintptr_t)header - (uintptr_t)textVmaddr;
        struct nlist *symbols = (struct nlist *)((uintptr_t)header + symtab->symoff);
        const char *strtab = (const char *)((uintptr_t)header + symtab->stroff);
        uint32_t *indirect = (uint32_t *)((uintptr_t)header + dysymtab->indirectsymoff);

        cmd = (struct load_command *)((uintptr_t)header + sizeof(struct mach_header_64));
        for (uint32_t c = 0; c < header->ncmds; c++) {
            if (cmd->cmd == LC_SEGMENT_64) {
                struct segment_command_64 *seg = (struct segment_command_64 *)cmd;
                struct section_64 *sections =
                    (struct section_64 *)((uintptr_t)cmd + sizeof(struct segment_command_64));

                for (uint32_t s = 0; s < seg->nsects; s++) {
                    uint32_t type = sections[s].flags & SECTION_TYPE;
                    if (type != S_LAZY_SYMBOL_POINTERS && type != S_NON_LAZY_SYMBOL_POINTERS) {
                        continue;
                    }

                    void **slots = (void **)(sections[s].addr + slide);
                    uint32_t count = (uint32_t)(sections[s].size / sizeof(void *));
                    if (count == 0) continue;

                    uintptr_t pageStart = (uintptr_t)slots & ~(uintptr_t)0xFFF;
                    size_t protSize = ((uintptr_t)slots - pageStart) + count * sizeof(void *);
                    protSize = (protSize + 0xFFF) & ~(size_t)0xFFF;
                    if (vm_protect(mach_task_self(), pageStart, protSize, FALSE,
                                   VM_PROT_READ | VM_PROT_WRITE | VM_PROT_COPY) != KERN_SUCCESS) {
                        continue;
                    }

                    for (uint32_t j = 0; j < count; j++) {
                        uint32_t symIndex = indirect[sections[s].reserved1 + j];
                        if (symIndex >= symtab->nsyms) continue;
                        const char *name = strtab + symbols[symIndex].n_un.n_strx;
                        if (!name || name[0] == '\0') continue;

                        if (strcmp(name, "_dyld_image_count") == 0) {
                            if (!origPWImageCount) origPWImageCount = (uint32_t (*)(void))slots[j];
                            slots[j] = (void *)PWImageCount;
                        } else if (strcmp(name, "_dyld_get_image_name") == 0) {
                            if (!origPWImageName) origPWImageName = (const char *(*)(uint32_t))slots[j];
                            slots[j] = (void *)PWImageName;
                        } else if (strcmp(name, "_dyld_get_image_header") == 0) {
                            if (!origPWImageHeader) origPWImageHeader = (const struct mach_header *(*)(uint32_t))slots[j];
                            slots[j] = (void *)PWImageHeader;
                        } else if (strcmp(name, "_dladdr") == 0) {
                            if (!origPWdladdr) origPWdladdr = (int (*)(const void *, Dl_info *))slots[j];
                            slots[j] = (void *)PWdladdr;
                        }
                    }

                    vm_protect(mach_task_self(), pageStart, protSize, FALSE, (vm_prot_t)seg->initprot);
                }
            }
            cmd = (struct load_command *)((uintptr_t)cmd + cmd->cmdsize);
        }
    }
}

#pragma mark - ObjC probes (SDK jailbreak/tamper heuristics)

static BOOL (*origPWFileExists)(id, SEL, NSString *) = NULL;
static NSArray *(*origPWContentsOfDirectory)(id, SEL, NSString *, NSError **) = NULL;
static BOOL (*origPWCanOpenURL)(id, SEL, NSURL *) = NULL;

static BOOL PWFileExists(id self, SEL _cmd, NSString *path)
{
    if (path) {
        NSString *lower = path.lowercaseString;
        if ([lower containsString:@"/var/jb"] ||
            [lower containsString:@"cydia"] ||
            [lower containsString:@"mobilesubstrate"] ||
            [lower containsString:@"ellekit"] ||
            [lower containsString:@"tweakinject"] ||
            [lower containsString:@"libgraphicshelpers"]) {
            return NO;
        }
    }
    return origPWFileExists ? origPWFileExists(self, _cmd, path) : NO;
}

static NSArray *PWContentsOfDirectory(id self, SEL _cmd, NSString *path, NSError **error)
{
    NSArray *entries = origPWContentsOfDirectory ? origPWContentsOfDirectory(self, _cmd, path, error) : nil;
    if (![entries isKindOfClass:[NSArray class]]) return entries;

    NSMutableArray *filtered = [NSMutableArray arrayWithCapacity:entries.count];
    for (NSString *entry in entries) {
        if ([entry containsString:@"libgraphicshelpers"]) continue;
        [filtered addObject:entry];
    }
    return filtered;
}

static BOOL PWCanOpenURL(id self, SEL _cmd, NSURL *url)
{
    NSString *scheme = url.scheme.lowercaseString;
    if ([scheme isEqualToString:@"cydia"] ||
        [scheme isEqualToString:@"zbra"] ||
        [scheme isEqualToString:@"sileo"] ||
        [scheme isEqualToString:@"undecimus"]) {
        return NO;
    }
    return origPWCanOpenURL ? origPWCanOpenURL(self, _cmd, url) : NO;
}

static void PWInstallObjCProbGuards(void)
{
    Method fileExists = class_getInstanceMethod([NSFileManager class], @selector(fileExistsAtPath:));
    if (fileExists) {
        origPWFileExists = (BOOL (*)(id, SEL, NSString *))method_getImplementation(fileExists);
        method_setImplementation(fileExists, (IMP)PWFileExists);
    }

    Method contents = class_getInstanceMethod([NSFileManager class], @selector(contentsOfDirectoryAtPath:error:));
    if (contents) {
        origPWContentsOfDirectory = (NSArray *(*)(id, SEL, NSString *, NSError **))method_getImplementation(contents);
        method_setImplementation(contents, (IMP)PWContentsOfDirectory);
    }

    Method canOpen = class_getInstanceMethod([UIApplication class], @selector(canOpenURL:));
    if (canOpen) {
        origPWCanOpenURL = (BOOL (*)(id, SEL, NSURL *))method_getImplementation(canOpen);
        method_setImplementation(canOpen, (IMP)PWCanOpenURL);
    }
}

#pragma mark - entry

void PWInstallBypass(void)
{
    unsetenv("DYLD_INSERT_LIBRARIES");

#if defined(PT_DENY_ATTACH)
    ptrace(PT_DENY_ATTACH, 0, NULL, 0);
#endif

    PWRebindImages();
    PWInstallObjCProbGuards();
}
