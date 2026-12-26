
// ================================================================================
// Бот с сурсами: @imguisource_bot
// Основной канал (ImGui Source): @ImGui_Source_FIXNEY
// Дополнительный канал (shit src 🧨): @il2cpp_src
// ================================================================================

#import "esp.h"
#import "tt.h"
#import <UIKit/UIGestureRecognizerSubclass.h>
#import <AVFoundation/AVFoundation.h>
#import <objc/runtime.h>
#import <sys/sysctl.h>
#include <pthread.h>
#include <time.h>
#include "obfusheader.h"
#include "nc_svc_table.h"   // service klass-name -> world-field offset (1.2.0)
#import "../sources/UIView+SecureView.h"
#include <atomic>
#include <vector>
#include "external_box.hpp"  // Axiom 1.2.0 verified 2D-box reader + geometry + frame consistency
// Rifles
#import "assets/rifles/akr.h"
#import "assets/rifles/akr12.h"
#import "assets/rifles/famas.h"
#import "assets/rifles/fnfal.h"
#import "assets/rifles/m16.h"
#import "assets/rifles/m4.h"
#import "assets/rifles/val.h"
// Pistols
#import "assets/pistols/berettas.h"
#import "assets/pistols/desert_eagle.h"
#import "assets/pistols/five_seven.h"
#import "assets/pistols/g22.h"
#import "assets/pistols/p350.h"
#import "assets/pistols/tec9.h"
#import "assets/pistols/usp.h"
// SMGs
#import "assets/smgs/mac10.h"
#import "assets/smgs/mp5.h"
#import "assets/smgs/mp7.h"
#import "assets/smgs/p90.h"
#import "assets/smgs/ump45.h"
#import "assets/smgs/uzi.h"
// Heavy
#import "assets/heavy/fabm.h"
#import "assets/heavy/m60.h"
#import "assets/heavy/sm1014.h"
#import "assets/heavy/spas.h"
// Snipers
#import "assets/snipers/awm.h"
#import "assets/snipers/m110.h"
#import "assets/snipers/m40.h"
#import "assets/snipers/mallard.h"
// Knives
#import "assets/knives/butterfly.h"
#import "assets/knives/dual_daggers.h"
#import "assets/knives/fang.h"
#import "assets/knives/flipknife.h"
#import "assets/knives/jkommando.h"
#import "assets/knives/kabar.h"
#import "assets/knives/karambit.h"
#import "assets/knives/kukri.h"
#import "assets/knives/kunai.h"
#import "assets/knives/m9bayonet.h"
#import "assets/knives/mantis.h"
#import "assets/knives/scorpion.h"
#import "assets/knives/stiletto.h"
#import "assets/knives/sting.h"
#import "assets/knives/tanto.h"
// Grenades
#import "assets/grenades/flash.h"
#import "assets/grenades/he.h"
#import "assets/grenades/molotov.h"
#import "assets/grenades/smoke.h"
#import "assets/grenades/thermite.h"
// Other
#import "assets/other/bomb.h"

// Дефолты меню — Box + TeamCheck включены сразу как в Axiom:
// ESP появляется в первом же кадре, а не через время.
volatile bool esp_box_enabled = true;
volatile bool esp_box_outline = false;
volatile bool esp_box_fill = false;
volatile bool esp_box_corner = false;
// Вид бокса одним индексом: 0 обычный, 1 уголки, 2 засечки, 3 объёмный.
// Индекс, а не булевы флаги: в меню это один переключатель, и лишних
// комбинаций «уголки и засечки сразу» не существует.
volatile int  esp_box_style = 0;
volatile bool esp_box_3d = false;
volatile bool esp_line_enabled = false;
volatile bool esp_line_outline = false;
volatile bool esp_snapline = false;
// 0 = screen centre, 1 = top edge, 2 = bottom edge.
volatile int  esp_snapline_origin = 0;
volatile bool esp_invisible = false;
volatile bool esp_addscore = false;
volatile bool esp_inf_ammo = false;
volatile bool esp_no_spread = false;
volatile bool esp_air_jump = false;
volatile bool esp_fast_knife = false;
volatile bool esp_bunny_hop = false;
volatile bool esp_wallshot = false;
volatile bool esp_fire_rate = false;
volatile bool esp_team_check = true;
volatile bool esp_screenshot_safe = true;

volatile bool aimbot_enabled        = false;
volatile bool aimbot_visible_check  = false;
volatile bool aimbot_shooting_check = false;
volatile bool aimbot_knife_bot      = false;
volatile float aimbot_smooth        = 0.0f;   // 0 — доворот без сглаживания, по просьбе с девайса
volatile float aimbot_trigger_delay = 0.1f;
// Сколько костей предлагает меню (tt.mm, сетка на экране Aim) и полная маска
// выбора. Число пунктов меню и порядок case в AimMenuToBone — это одно и то
// же, поэтому счётчик живёт здесь, рядом с самой маской.
#define AIM_BONE_MENU_COUNT 3
#define AIM_BONE_ALL        ((1 << AIM_BONE_MENU_COUNT) - 1)

// Какие кости аима выбраны — бит на пункт меню (0 — Head, 1 — Neck, 2 — Body).
// Раньше тут лежал номер одной кости, и целиться можно было ровно в неё:
// «голова» означала голову всегда, даже когда цель лежит и видно только
// корпус. Теперь костей можно держать несколько, а аим берёт из них ту, что
// ближе всех к прицелу. По умолчанию выбрана одна голова — единственное, что
// осталось выставленным в пустом меню, по просьбе с девайса.
volatile int   aimbot_bone_mask     = (1 << 0);
// Which of whq's two Transforms takes which axis. Both are declared as plain
// `Transform` in dump.cs, so there is nothing in the dump to tell them apart and
// the split can only come from the reference - which has already been got wrong
// once here. Getting it backwards does not break the aim, it makes the two axes
// drive each other: the camera swings off to the side instead of turning. It is
// a menu row because it is the one thing here that cannot be settled without a
// device, and settling it should take five seconds rather than a rebuild.
//   false (default) = whq+0x48 takes PITCH, whq+0x50 takes YAW
//   true            = the other way round
volatile bool  aimbot_swap_pivot    = false;
// Set by the menu when the swap is flipped: the addresses are cached, so the rig
// has to be rebuilt before the new assignment takes effect.
volatile bool  g_ncAimReset        = false;

volatile bool  esp_rcs_enabled   = false;
volatile float esp_rcs_h         = 0.0f;
volatile float esp_rcs_v         = 0.0f;

volatile int   esp_bhop_setting  = 5;
volatile bool aimbot_triggerbot   = false;
// FOV circle on out of the box, as asked.
volatile bool aimbot_fov_visible  = true;
// 180 px, a working default rather than zero. With the circle on and the
// radius at 0 the gate fell back to the slider floor of 20 px - twenty pixels
// from the crosshair - so almost nothing was ever inside it and the aim looked
// dead while the circle was plainly on screen. Saved settings keep their own
// value; this is only what a fresh install starts from.
volatile float aimbot_fov         = 180.0f;
// Team Check on by default, and that is what the menu page says it does
// ("чтобы стрелять по своим иначе можно случайно"). The value said false while
// the comment said otherwise, so out of the box the aimbot picked the nearest
// body on the map - teammates included. Settings saved before this keep their
// own value; only a fresh install changes.
volatile bool aimbot_team_check   = true;
volatile float aimbot_pitch_offset = 0.0f;
// Max aim distance in metres, 0 = off. The old overlay gated on FOV only;
// a far roof camper across the map could steal the aim through the circle.
volatile float aimbot_max_dist     = 0.0f;

// The FOV slider's floor is 20 px (tt.mm) but aimbot_fov starts at 0, so with
// the circle on and the slider untouched the menu SHOWS 20 while the setting is
// still 0. Both the drawn circle and the aim gate read this, so what is on
// screen and what constrains the aim are the same number - a gate keyed off
// the raw setting would sit disabled under a circle the user believes is
// limiting it.
#define NC_FOV_MIN_RADIUS 20.0f
static inline CGFloat NcFovRadius(void) {
    return aimbot_fov > NC_FOV_MIN_RADIUS ? aimbot_fov : NC_FOV_MIN_RADIUS;
}

// Диагностика Air Jump (мёртвый код: esp_air_jump выставить нечем). Вынесена
// на уровень файла, чтобы вотермарка собиралась в одном месте.
static NSString *g_ajText = nil;

// Единственная сборка текста вотермарки: диагностика Air Jump. Ссылки на
// канал здесь больше нет — строка в углу экрана осталась только под показания
// сканера. Живёт в одной функции, поэтому ни один путь выхода (включая
// CLEAR_BOXES) не оставит вотермарку без строки состояния: сканеру нечего
// сказать — метка прячется целиком, а не висит пустой.
// 1.0.0 ESP diagnostics: short stage trace, printed instead of a watermark so
// a black screen can be attributed to a specific step (klass -> world -> ents
// -> cam). Purely informational, read-only.
// Which hop the walk died on, and how far it got. There is no scan left to
// hide a failure, so a blank overlay has to say where it stopped.
//   1 no klass pointers   2 no PlayerLoopHelper class   3 no static fields
//   4 no runners          5 no loop items               6 no service list
//   7 walked, no world     8 walked, no camera          9 ok
static mach_vm_address_t g_ncStaticCam = 0;      // managed Camera from the player loop
// The `loa` service itself - the main camera controller, not its Camera field.
// The aimbot writes here: loa+0x38 is `ktud`, the Vector3 look direction, which
// is the same Vector3 the game exposes through the `xkz` interface that dozens
// of gameplay classes take as their `mainCameraController` argument
// (dump.cs: loa at 1833898, xkz at 1833882). Anything a caller can read through
// that interface is a field the game genuinely drives the camera from.
static mach_vm_address_t g_ncCamCtrl = 0;
static mach_vm_address_t g_ncCamAlt = 0;        // camera seen, but not confirmed as loa
static volatile int g_walkStage = 0;
static volatile int g_walkRunners = 0, g_walkItems = 0, g_walkSvcs = 0;

// Walk state into the watermark. With the scan gone there is nothing to fall
// back on, so a blank overlay has to name the hop it died on.
// Which bones the dictionary actually resolves, as a bitmask over
// HumanBodyBones. Purely diagnostic: it answers, on a real device, whether the
// shoulders are in the dictionary at all - the thing that decides whether the
// arm chain can start at a shoulder or has to be bridged from the chest.
static uint32_t g_skelMask = 0;
// Task port for the read-only aim probe in the watermark. Set by the draw
// pass; the probe never writes, so a stale port is harmless.
static task_t g_ncProbeTask = 0;
// Klass-scan fallback state, shared by the scan thread and the watermark:
// running flag, world found by the scan, accepted camera candidates.
#define NC_CAM_CAND_MAX 64
static int g_ncCamCandCount = 0;
static mach_vm_address_t g_ncCamCand[NC_CAM_CAND_MAX];
static std::atomic<bool> g_ncScanRunning{false};
static std::atomic<uint64_t> g_ncScanStartedMs{0};
static std::atomic<uint64_t> g_ncWorldFound{0};
// klass matches for the world: accepted / rejected by NcValidChain.
static std::atomic<int> g_ncScanWorldHits{0};
static std::atomic<int> g_ncScanWorldRej{0};
static mach_vm_address_t g_ncWorld = 0;
static mach_vm_address_t g_ncCamNative = 0;
static SO2_Matrix g_ncVP = {0};
static bool g_ncCamLocked = false;
// Diagnostic: did the gfd name-check actually win (1), or did the walk fall
// through to the first sibling Camera (0)? A wrong sibling projects with a
// valid-looking but wrong view matrix - the "slides on rotation" symptom.
static volatile int g_ncCamGfd = 0;
// Consecutive failed camera re-reads while locked. A torn read keeps the last
// good matrix; only a sustained run drops the lock (camera truly gone).
static int g_ncCamFail = 0;
// Last accepted raw view/projection, kept for the watermark so a device run
// shows the camera world position and focal length instead of guessing.
static float g_ncCamV[16] = {0};
static float g_ncCamP[16] = {0};
// Diagnostic samples, reset each frame. Local player world pos: the render camera
// sits at its eye, so a camera position (cp) far from this means gfd.iggv is not
// the render camera. First drawn enemy world/screen pos: projection self-check.
static float g_ncDbgLocal[3] = {0,0,0};
static bool  g_ncDbgHasLocal = false;
static float g_ncDbgWP[3] = {0,0,0};
static float g_ncDbgSP[3] = {0,0,0};
static bool  g_ncDbgHasEnemy = false;
// Axiom-path diagnostic: boxes produced this frame + whether ReadFrame's camera
// consistency gate passed. ax=0 with enemies present means the anchor chain or
// the camera gate is failing, not the projection.
static int  g_axDbgCount = 0;
static bool g_axDbgOk = false;
// Overlay size in points (w/h). The projection maps the frustum (aspect P5/P0) to
// NDC; WorldToScreen stretches NDC to w/h. If w/h != P5/P0 the image is distorted
// and every box/skeleton point slides on rotation. Shown so a device run can compare.
static float g_ncDbgW = 0, g_ncDbgH = 0;
// How long the last player-loop walk took, microseconds. Published by the
// background probe and shown in the watermark, so "is it lagging" is answered
// by a number instead of an impression.
static std::atomic<uint32_t> g_ncWalkUs{0};
static std::atomic<uint32_t> g_ncProbeUs{0};
static std::atomic<uint32_t> g_ncDrawUs{0};

// ---- Aim target probe (READ ONLY) -------------------------------------------
// A write target is only safe if we know what is at it, and "safe to write" here
// means something narrower than "we guessed an offset": it means the 16 bytes
// there are a unit quaternion, which is what a rotation has to look like before
// it can be replaced.
//
// This never writes. It reads the candidate addresses off the live camera
// controller and prints the ones that hold a normalised quaternion, so one run
// on a device says where the aim actually goes instead of the source guessing.
//
// Format: AT <label>+<off> <x y z w> for each hit, NV <off> when none.
static NSString *NcProbeAimTarget(task_t task) {
    mach_vm_address_t ctrl = g_ncCamCtrl;
    if (ctrl < 0x1000000) return @"AT no-ctrl";

    NSMutableArray *hits = [NSMutableArray array];
    // Every 8-byte slot on the controller and on its Transform, which is where a
    // rotation would live if the controller drives one.
    mach_vm_address_t bases[2];
    const char *names[2] = { "ctrl", "xform" };
    bases[0] = ctrl;
    // evu+0x18 is `wpig`, the controller's own Transform.
    mach_vm_address_t tf = Read<mach_vm_address_t>(ctrl + 0x18, task);
    if (tf > 0x1000000) {
        mach_vm_address_t nat = Read<mach_vm_address_t>(tf + 0x10, task);
        bases[1] = nat > 0x1000000 ? nat : 0;
    } else {
        bases[1] = 0;
    }

    for (int b = 0; b < 2; b++) {
        if (bases[b] < 0x1000000) continue;
        for (int off = 0x10; off <= 0x60; off += 4) {
            float q[4];
            if (!ReadBuf(bases[b] + (mach_vm_address_t)off, q, sizeof(q), task)) continue;
            for (int i = 0; i < 4; i++) {
                if (!isfinite(q[i]) || fabsf(q[i]) > 1.001f) { q[0] = 2.0f; break; }
            }
            if (q[0] > 1.5f) continue;
            float len = sqrtf(q[0]*q[0] + q[1]*q[1] + q[2]*q[2] + q[3]*q[3]);
            if (len < 0.98f || len > 1.02f) continue;   // a rotation is unit length
            [hits addObject:[NSString stringWithFormat:@"%s+0x%X %.2f %.2f %.2f %.2f",
                              names[b], off, q[0], q[1], q[2], q[3]]];
        }
    }
    if (hits.count == 0) return @"AT none";
    return [@"AT " stringByAppendingString:[hits componentsJoinedByString:@" | "]];
}

// ---- Aim chain status ------------------------------------------------------
//
// An aimbot that silently does nothing looks exactly like one that was never
// switched on, and the failure is not visible anywhere else - the ring on the
// bone is drawn from the target the pass chose, which happens BEFORE the write,
// so a ring on screen says nothing about whether the write landed. This reports
// where the chain stopped, and - the part that actually decides where to look -
// reads each pivot back AFTER writing to it:
//
//   wrote=1   our quaternion is in the slot. The write landed and the game
//             moved it on, so the target is wrong, not the address.
//   wrote=0   the slot still holds the old rotation. Either the address is not
//             the one the game reads, or the write is not going through.
enum {
    NC_AIM_OFF = 0, NC_AIM_NOOWNER, NC_AIM_NOEYE, NC_AIM_NOSTY,
    NC_AIM_NOPPK, NC_AIM_NOWHQ, NC_AIM_NOLHT, NC_AIM_NOTF,
    NC_AIM_NOTARGET, NC_AIM_BADREAD, NC_AIM_OK, NC_AIM_WROTE,
    NC_AIM_COUNT
};
static volatile int      g_ncAimStage = NC_AIM_OFF;
static volatile int      g_ncAimWrote = -1;          // -1 = not tried this frame
static volatile uint64_t g_ncAimAddrPitch = 0;
static volatile uint64_t g_ncAimAddrYaw = 0;

static NSString *NcAimDiag(void) {
    static const char *kStages[NC_AIM_COUNT] = {
        "off", "no-local", "no-eye", "no-sty", "no-ppk", "no-whq",
        "no-lht", "no-tf", "no-target", "bad-read", "ok", "wrote"
    };
    int st = g_ncAimStage;
    if (st < 0 || st >= NC_AIM_COUNT) st = 0;
    int wrote = g_ncAimWrote;
    return [NSString stringWithFormat:@"AIM %@ w=%d",
            @(kStages[st]), wrote];
}

// Scene collider boxes for the visible check (filled by NcColliderScan on
// the probe queue, read by the aim). Count lives up here so the watermark
// below can print box= without a forward declaration.
static int g_ncColCount = 0;

static NSString *NcCamDiag(void) {
    // Camera world position from the view matrix (column-major): pos = -R^T * t,
    // t = (V[12],V[13],V[14]). The render camera sits at the local player's eye,
    // so cp must be near lp (local player world pos). cp at origin/garbage or far
    // from lp means idi.iggv is not the render camera. f = projection focal lengths.
    const float *V = g_ncCamV;
    float cx = -(V[0]*V[12] + V[1]*V[13] + V[2]*V[14]);
    float cy = -(V[4]*V[12] + V[5]*V[13] + V[6]*V[14]);
    float cz = -(V[8]*V[12] + V[9]*V[13] + V[10]*V[14]);
    // Project the local player: the camera sits at its eye, so its body must land
    // near screen centre-bottom. A large offset here is a systematic projection error.
    Vector3 lpV = {g_ncDbgLocal[0], g_ncDbgLocal[1], g_ncDbgLocal[2]};
    Vector3 lsp = WorldToScreen(lpV, g_ncVP, (CGFloat)g_ncDbgW, (CGFloat)g_ncDbgH);
    float ar  = (g_ncDbgH > 0) ? g_ncDbgW / g_ncDbgH : 0;
    float par = (g_ncCamP[0] != 0) ? g_ncCamP[5] / g_ncCamP[0] : 0;
    // Axis-direction test: project a point 5 m to the camera's RIGHT and 5 m UP.
    // Camera axes in world are the rows of V's rotation (column-major V[col*4+row]).
    // RIGHT must land right of centre (x>w/2); UP must land above centre (y<h/2).
    // If RIGHT lands left of centre, the screen X sign is flipped (the +90deg overlay
    // rotation mirrors X) - that is a rotation-slide the Y-only fix never caught.
    Vector3 tR = {cx + V[0]*5 - V[2]*10, cy + V[4]*5 - V[6]*10, cz + V[8]*5 - V[10]*10};
    Vector3 tU = {cx + V[1]*5 - V[2]*10, cy + V[5]*5 - V[6]*10, cz + V[9]*5 - V[10]*10};
    Vector3 sR = WorldToScreen(tR, g_ncVP, (CGFloat)g_ncDbgW, (CGFloat)g_ncDbgH);
    Vector3 sU = WorldToScreen(tU, g_ncVP, (CGFloat)g_ncDbgW, (CGFloat)g_ncDbgH);
    return [NSString stringWithFormat:
            @"CAM gfd=%d fail=%d cp=%.0f,%.0f,%.0f f=%.2f,%.2f v15=%.2f ax=%d ok=%d\n"
            @"lp=%.0f,%.0f,%.0f enemy wp=%.0f,%.0f,%.0f sp=%.0f,%.0f\n"
            @"wh=%.0fx%.0f ar=%.2f par=%.2f lsp=%.0f,%.0f\n"
            @"R=%.0f,%.0f U=%.0f,%.0f (cx=%.0f cy=%.0f)",
            g_ncCamGfd, g_ncCamFail, (double)cx, (double)cy, (double)cz,
            (double)g_ncCamP[0], (double)g_ncCamP[5], (double)V[15],
            g_axDbgCount, g_axDbgOk ? 1 : 0,
            (double)g_ncDbgLocal[0], (double)g_ncDbgLocal[1], (double)g_ncDbgLocal[2],
            (double)g_ncDbgWP[0], (double)g_ncDbgWP[1], (double)g_ncDbgWP[2],
            (double)g_ncDbgSP[0], (double)g_ncDbgSP[1],
            (double)g_ncDbgW, (double)g_ncDbgH, (double)ar, (double)par,
            (double)lsp.x, (double)lsp.y,
            (double)sR.x, (double)sR.y, (double)sU.x, (double)sU.y,
            (double)(g_ncDbgW*0.5f), (double)(g_ncDbgH*0.5f)];
}

static NSString *NcWalkDiag(void) {
    static const char *kStages[] = {
        "", "no klass pointers", "no PlayerLoopHelper class", "no static fields",
        "no runners", "no loop items", "no service list",
        "walked, no world", "walked, no camera", "ok"
    };
    int st = g_walkStage;
    if (st < 0 || st > 9) st = 0;
    return [NSString stringWithFormat:
            @"WALK %@ r=%d i=%d s=%d cam=%08llx sc=%d h=%d/%d/%llx cn=%llx/%d cd=%d bm=%04x box=%d walk=%.1fms probe=%.1fms draw=%.1fms %@ %@ %@",
            @(kStages[st]), (int)g_walkRunners, (int)g_walkItems, (int)g_walkSvcs,
            (unsigned long long)g_ncStaticCam,
            g_ncScanRunning.load() ? 1 : 0,
            g_ncScanWorldHits.load(), g_ncScanWorldRej.load(),
            (unsigned long long)g_ncWorldFound.load(),
            (unsigned long long)g_ncCamNative, g_ncCamLocked ? 1 : 0,
            g_ncCamCandCount, g_skelMask, g_ncColCount,
            (double)g_ncWalkUs.load() / 1000.0, (double)g_ncProbeUs.load() / 1000.0,
            (double)g_ncDrawUs.load() / 1000.0,
            NcProbeAimTarget(g_ncProbeTask), NcAimDiag(), NcCamDiag()];
}

static NSString *g_ncDiag = nil;

// Diagnostics watermark. Off: the walk stage, the bone mask and the timings all
// still feed it, so flipping this back to 1 is the whole of restoring it if
// something ever needs tracing again.
#define NC_DIAG_WATERMARK 0

static void PastaWatermark(UILabel *label) {
    if (!label) return;
#if !NC_DIAG_WATERMARK
    label.hidden = YES;
    return;
#endif
    NSString *text = g_ncDiag ?: g_ajText ?: @"";
    label.hidden = (text.length == 0);
    // Текст вотермарки почти всегда один и тот же, а sizeToFit — замер Core
    // Text. Ставим и перезамеряем только на изменении строки.
    if ([label.text isEqualToString:text]) return;
    label.text = text;
    [label sizeToFit];
}

// ── Метки ESP: текст и замер только при реальном изменении ───────────
// UILabel.sizeToFit — полный замер текста через Core Text. На десяти игроках
// и четырёх метках это 40 замеров за кадр, при том что имя не меняется
// никогда, а HP — несколько раз за бой. Ключ отрисовки (текст + режим
// обводки) хранится в accessibilityIdentifier метки: свойство иначе не
// используется, лишнего состояния заводить не нужно.
static inline BOOL LabelKeyChanged(UILabel *lbl, NSString *key) {
    if ([lbl.accessibilityIdentifier isEqualToString:key]) return NO;
    lbl.accessibilityIdentifier = key;
    return YES;
}

// Шрифт метки ESP — один объект на весь процесс вместо поиска по дескриптору
// на каждую метку каждый кадр.
static UIFont *ESPLabelFont(void) {
    static UIFont *f = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ f = [UIFont systemFontOfSize:10 weight:UIFontWeightBold]; });
    return f;
}

// Атрибуты обводки — тоже неизменны, словарь строился заново на каждого игрока.
#if 0 // 1.0.0 disabled: outline labels (name/weapon branches off)
static NSDictionary *ESPOutlineAttrs(void) {
    static NSDictionary *a = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        a = @{
            NSFontAttributeName: ESPLabelFont(),
            NSForegroundColorAttributeName: [UIColor whiteColor],
            NSStrokeColorAttributeName: [UIColor blackColor],
            NSStrokeWidthAttributeName: @(-2.0),
        };
    });
    return a;
}
#endif // 1.0.0 disabled: outline labels end

// ── Скелет игрока ─────────────────────────────────────────────────────
//
// Тестовая отрисовка под включённым аимботом: видно, где на самом деле лежат
// кости и куда именно наводится прицел. Определение — ниже, рядом с работой
// по костям; здесь объявление, потому что зовётся оно из update_data.
#if 0 // 1.0.0 disabled: BipedMap skeleton gone (no PlayerCharacterView chain)
static void DrawPlayerBones(mach_vm_address_t player, Vector3 feet,
                            SO2_Matrix viewMatrix, CGFloat w, CGFloat h,
                            task_t task, UIBezierPath *bonePath,
                            UIBezierPath *aimPath,
                            bool isAimTarget);

// Скелет рисуется только по ближним. Одна кость — это обход цепочки
// родительских трансформов в get_position_by_transform, ~15-20 чтений;
// полный скелет на игрока выходит около 400 сисколлов за кадр. Дальше 30 м
// кости на экране всё равно не различить, а платить за них пришлось бы.
#define BONE_MAX_DIST 30.0f

// GetBonePosition/BipedForPlayer определены ниже (рядом с таблицей BipedMap),
// а зовутся раньше — из ESP-цикла (верх бокса по реальной голове) и из аима.
// Форвардные объявления, чтобы update_data собирался.
static Vector3 GetBonePosition(mach_vm_address_t player, int boneIdx, task_t task);
// BipedForPlayer ниже прошёл цепочку головы, пока проверял, жив ли скелет,
// и кладёт её в кэш позиций костей через эту функцию (определение — там же,
// рядом с g_bonePosCache). Объявление здесь, потому что BipedForPlayer стоит
// ВЫШЕ кэша.
static inline void BonePosCacheSeed(mach_vm_address_t player, int boneIdx, Vector3 pos);
static bool PlayerFeet(mach_vm_address_t player, Vector3 *out, task_t task);
static inline bool IsZeroVec(const Vector3 &v);
// BB_HEAD — индекс головы в kBipedBones (таблица ниже, первая запись).
#define BB_HEAD_IDX 0
#endif // 1.0.0 disabled: bone forward decls

// ═════════════════════════════════════════════════════════════════════
//  PHOTON PROPS — один разбор словаря на игрока за кадр
//
//  Свойства игрока: player + 0x160 -> photon, photon + 0x38 -> Hashtable
//     props + 0x18 -> entries (массив),  props + 0x20 -> count
//     запись j:  ключ (string)   entries + 0x28 + 0x18*j
//                значение (box)  entries + 0x30 + 0x18*j
//     строка:    len на +0x10, UTF-16 символы с +0x14
//     int-бокс:  значение на +0x10
//
//  Было: четыре геттера (team / health / avatar / platform), каждый со своим
//  полным сканом словаря — 6 + 3*count вызовов Read<T>, то есть столько же
//  сисколлов. На игрока это ~150, плюс цикл аима повторял два геттера ещё
//  раз. Десять игроков — больше полутора тысяч сисколлов за кадр, при бюджете
//  кадра 16.6 мс. Отсюда и лаги боксов на A10.
//
//  Стало: массив записей читается ЦЕЛИКОМ одним ReadBuf, индексы нужных
//  ключей запоминаются между кадрами и каждый кадр перепроверяются одним
//  чтением ключа — то есть кэш не может отдать протухший слот после
//  рехэша словаря. Итог: ~13 сисколлов на игрока за кадр вместо ~150,
//  и все четыре геттера в одном кадре стоят один разбор.
// ═════════════════════════════════════════════════════════════════════

#if 0 // 1.0.0 disabled: Photon props gone (jug/gda/side replace team/hp)
#define PHOTON_SLOTS      32   // игроков в кэше; в матче их до 10-16
#define PHOTON_MAX_ENTRIES 32  // записей словаря, которые разбираем

// Ключи: длина строки + первые четыре UTF-16 символа.
#define PHOTON_KEY_TEAM_LEN   4
#define PHOTON_KEY_TEAM_CHARS 0x006D006100650074ULL   // "team"
#define PHOTON_KEY_HEAL_LEN   6
#define PHOTON_KEY_HEAL_CHARS 0x006C006100650068ULL   // "heal" + ещё 2 символа
#define PHOTON_KEY_AVAT_LEN   6
#define PHOTON_KEY_AVAT_CHARS 0x0074006100760061ULL   // "avat" + ещё 2 символа
#define PHOTON_KEY_PL_LEN     2
#define PHOTON_KEY_PL_CHARS   0x0000006C00700000ULL   // "pl", см. маску ниже

struct PhotonEntry {
    mach_vm_address_t player;
    mach_vm_address_t entries;     // массив записей, по нему валидируем индексы
    uint64_t          frame;       // кадр, в котором слот заполнен
    int               idxTeam;     // -1 — ключ не найден
    int               idxHeal;
    int               idxAvat;
    int               idxPl;
    int               team;        // -1 — свойства нет / не прочиталось
    int               health;      // -1 — то же; 0 — игрок мёртв
    int               platform;    // 0 — свойства нет
    mach_vm_address_t avatarBox;   // 0 — свойства нет
    bool              chainOk;     // цепочка props прочиталась
};

static PhotonEntry g_photon[PHOTON_SLOTS];
static uint64_t    g_photonFrame = 0;

// Кадр сменился — все слоты становятся «надо перечитать значения».
// Отдельного сброса кэша нет и не нужно: слот проверяется по адресу игрока и
// номеру кадра, а индексы ключей каждый кадр перепроверяются на месте, так что
// адреса прошлой сессии живыми не выдаются — они просто не совпадут.
static inline void PhotonBeginFrame(void) { g_photonFrame++; }

// Читает длину и первые 4 символа ключа одним чтением 12 байт.
struct PhotonKeyHead { int32_t len; uint64_t chars; } __attribute__((packed));

static inline bool PhotonKeyIs(const PhotonKeyHead *k, int len, uint64_t chars) {
    if (k->len != len) return false;
    // "pl" — всего 2 символа, сравнивать надо только младшие 4 байта.
    if (len == PHOTON_KEY_PL_LEN) return (uint32_t)k->chars == 0x006C0070u;
    return k->chars == chars;
}

// Разбирает свойства игрока не чаще одного раза за кадр. Возвращает слот
// кэша; он всегда валиден (NULL только на мусорном указателе игрока).
static const PhotonEntry *PhotonGet(mach_vm_address_t player, task_t task) {
    if (!player || player < 0x1000000) return NULL;

    PhotonEntry *c = &g_photon[(player >> 4) % PHOTON_SLOTS];
    if (c->player == player && c->frame == g_photonFrame) return c;

    bool samePlayer = (c->player == player);
    if (!samePlayer) {
        memset(c, 0, sizeof(*c));
        c->player  = player;
        c->idxTeam = c->idxHeal = c->idxAvat = c->idxPl = -1;
    }
    c->frame    = g_photonFrame;
    c->team     = -1;
    c->health   = -1;
    c->platform = 0;
    c->avatarBox = 0;
    c->chainOk  = false;

    mach_vm_address_t photon = Read<mach_vm_address_t>(player + 0x160, task);
    if (photon < 0x1000000) return c;
    mach_vm_address_t props = Read<mach_vm_address_t>(photon + 0x38, task);
    if (props < 0x1000000) return c;
    int sz = Read<int>(props + 0x20, task);
    if (sz <= 0) return c;
    if (sz > PHOTON_MAX_ENTRIES) sz = PHOTON_MAX_ENTRIES;
    mach_vm_address_t entries = Read<mach_vm_address_t>(props + 0x18, task);
    if (entries < 0x1000000) return c;

    // Весь массив записей — одним сисколлом.
    uint8_t buf[0x28 + 0x18 * PHOTON_MAX_ENTRIES];
    size_t need = 0x28 + 0x18 * (size_t)sz;
    if (!ReadBuf(entries, buf, need, task)) return c;
    c->chainOk = true;

    // Указатели ключа и значения записи j — прямо из буфера, без сисколлов.
    auto keyAt = [&](int j) -> mach_vm_address_t {
        mach_vm_address_t v; memcpy(&v, buf + 0x28 + 0x18 * j, sizeof(v)); return v;
    };
    auto valAt = [&](int j) -> mach_vm_address_t {
        mach_vm_address_t v; memcpy(&v, buf + 0x30 + 0x18 * j, sizeof(v)); return v;
    };

    // Запомненный индекс годен, только если массив тот же и ключ на месте —
    // одно чтение на проверку. Иначе весь словарь разбирается заново.
    auto indexStillHolds = [&](int idx, int len, uint64_t chars) -> bool {
        if (idx < 0 || idx >= sz) return false;
        mach_vm_address_t pk = keyAt(idx);
        if (pk < 0x1000000) return false;
        PhotonKeyHead k;
        if (!ReadBuf(pk + 0x10, &k, sizeof(k), task)) return false;
        return PhotonKeyIs(&k, len, chars);
    };

    bool haveIdx = samePlayer && c->entries == entries
                && indexStillHolds(c->idxHeal, PHOTON_KEY_HEAL_LEN, PHOTON_KEY_HEAL_CHARS)
                && indexStillHolds(c->idxTeam, PHOTON_KEY_TEAM_LEN, PHOTON_KEY_TEAM_CHARS);

    if (!haveIdx) {
        c->entries = entries;
        c->idxTeam = c->idxHeal = c->idxAvat = c->idxPl = -1;
        for (int j = 0; j < sz; j++) {
            mach_vm_address_t pk = keyAt(j);
            if (pk < 0x1000000) continue;
            PhotonKeyHead k;
            if (!ReadBuf(pk + 0x10, &k, sizeof(k), task)) continue;

            if      (PhotonKeyIs(&k, PHOTON_KEY_TEAM_LEN, PHOTON_KEY_TEAM_CHARS)) c->idxTeam = j;
            else if (PhotonKeyIs(&k, PHOTON_KEY_HEAL_LEN, PHOTON_KEY_HEAL_CHARS)) c->idxHeal = j;
            else if (PhotonKeyIs(&k, PHOTON_KEY_AVAT_LEN, PHOTON_KEY_AVAT_CHARS)) c->idxAvat = j;
            else if (PhotonKeyIs(&k, PHOTON_KEY_PL_LEN,   PHOTON_KEY_PL_CHARS))   c->idxPl   = j;
        }
    }

    // Значения — по известным индексам, по одному чтению на свойство.
    if (c->idxTeam >= 0) {
        mach_vm_address_t pv = valAt(c->idxTeam);
        if (pv > 0x1000000) c->team = Read<int>(pv + 0x10, task);
    }
    if (c->idxHeal >= 0) {
        mach_vm_address_t pv = valAt(c->idxHeal);
        if (pv > 0x1000000) c->health = Read<int>(pv + 0x10, task);
    }
    if (c->idxPl >= 0) {
        mach_vm_address_t pv = valAt(c->idxPl);
        if (pv > 0x1000000) c->platform = Read<int>(pv + 0x10, task);
    }
    if (c->idxAvat >= 0) {
        mach_vm_address_t pv = valAt(c->idxAvat);
        if (pv > 0x1000000) c->avatarBox = pv;
    }

    return c;
}

// ── Список игроков — ОДИН разбор словаря на кадр ─────────────────────
//
//   playersDict + 0x18 -> массив слотов;  слот j идёт с шагом 0x18,
//   указатель на игрока лежит по +0x10 внутри слота (то же, что +0x30
//   от самого массива), длина массива — по +0x18.
//
// Было: список строился ДВАЖДЫ за кадр (ESP-цикл и цикл аима), и каждый
// слот читался отдельным Read<T>. Массив словаря — до сотни слотов, то есть
// до двухсот сисколлов за кадр только на перечисление игроков, при бюджете
// кадра 16.6 мс. Стало: один ReadBuf на кадр, оба цикла берут готовый массив.
#define PLAYER_LIST_MAX 100

static mach_vm_address_t g_playerList[PLAYER_LIST_MAX];
static int               g_playerListCount = 0;
static uint64_t          g_playerListFrame = 0;

// Возвращает число игроков; сам массив — в g_playerList. Кэш привязан к
// номеру кадра (его двигает PhotonBeginFrame), поэтому пережить кадр он
// не может и стухших адресов не отдаёт.
static int PlayersThisFrame(mach_vm_address_t playersDict, task_t task) {
    if (g_playerListFrame == g_photonFrame) return g_playerListCount;
    g_playerListFrame = g_photonFrame;
    g_playerListCount = 0;

    if (playersDict < 0x1000000) return 0;

    mach_vm_address_t arr = Read<mach_vm_address_t>(playersDict + 0x18, task);
    if (arr < 0x1000000) return 0;

    int cap = Read<int>(arr + 0x18, task);
    if (cap <= 0) return 0;
    if (cap > PLAYER_LIST_MAX) cap = PLAYER_LIST_MAX;

    static uint8_t slots[0x20 + 0x18 * PLAYER_LIST_MAX];
    if (!ReadBuf(arr, slots, 0x20 + 0x18 * (size_t)cap, task)) return 0;

    int n = 0;
    for (int i = 0; i < cap; i++) {
        mach_vm_address_t p;
        memcpy(&p, slots + 0x20 + 0x18 * (size_t)i + 0x10, sizeof(p));
        if (p > 0x1000000) g_playerList[n++] = p;
    }
    g_playerListCount = n;
    return n;
}

// ── Аватар игрока: готовый UIImage с кэшем ───────────────────────────
//
// Единственное место, где из чужого процесса читаются КИЛОБАЙТЫ, а следом
// идёт полный декод PNG/JPEG. Делалось это на каждого игрока каждый кадр —
// шесть декодов в секунду на игрока при шестидесяти кадрах. За матч картинка
// не меняется, поэтому готовый UIImage держим и перечитываем не чаще раза в
// AVATAR_REFRESH_SEC: сменился указатель на свойство — перечитали сразу.
#define AVATAR_REFRESH_SEC 3.0

static UIImage* GetPlayerAvatarImage(mach_vm_address_t player, task_t task) {
    const PhotonEntry *px = PhotonGet(player, task);
    if (!px || !px->avatarBox) return nil;

    static NSMutableDictionary<NSNumber *, NSArray *> *cache = nil;
    if (!cache) cache = [NSMutableDictionary dictionary];
    if (cache.count > 64) [cache removeAllObjects];

    NSNumber *key = @(player);
    NSArray  *hit = cache[key];
    double    now = CACurrentMediaTime();
    if (hit && [hit[1] unsignedLongLongValue] == px->avatarBox
            && now - [hit[2] doubleValue] < AVATAR_REFRESH_SEC) {
        return (hit[0] == [NSNull null]) ? nil : hit[0];
    }

    NSData *data = nil;
    int arrLen = Read<int>(px->avatarBox + 0x18, task);
    if (arrLen > 0 && arrLen < 500000) {
        void *buf = malloc((size_t)arrLen);
        if (buf) {
            if (ReadBuf(px->avatarBox + 0x20, buf, (size_t)arrLen, task))
                data = [NSData dataWithBytesNoCopy:buf length:(NSUInteger)arrLen freeWhenDone:YES];
            else
                free(buf);
        }
    }

    UIImage *img = data ? [UIImage imageWithData:data] : nil;
    cache[key] = @[ img ?: (id)[NSNull null], @(px->avatarBox), @(now) ];
    return img;
}
#endif // 1.0.0 disabled: PhotonGet/PlayersThisFrame/avatar (see NetCode block below)
// 1.0.0 NETCODE ESP (remaster, Photon gone). Source: esp/dump ios 1.0.0/dump.cs.
// Player entity = jug (TDI 15754) on eqx base:
//   eqx+0x10 NetObjectId, OwnerId byte at +0x4 (entity+0x14)
//   eqx+0x28 vaa parts: vaa+0x10 List<jas>, list+0x10 items/+0x18 size,
//                       part+0x28/+0x30 Transform candidates
//   jug+0x70 gda stats: hp ushort at +0x10
//   jug+0x90 side byte
// World = yde (TDI 16503): +0x40 wsa -> +0x30 lnq -> +0x18 cgd<ofl>
// (items+0x10, count+0x18); +0xC0 ndm transport (fsr): +0xB0 fzs actor
// (vxc, id byte at +0x13).
// Camera: native Camera object holds view+proj (128 bytes) at +0x70. The
// object is found by a background pattern scan and validated by projecting
// known entities; view/proj are combined on CPU for WorldToScreen.
// This ESP is READ-ONLY: no memory writes, no aimbot. All old write paths
// (hacks, aim) are fenced by 1.0.0 ifdefs below because their managed
// chains (PlayerController/PlayerManager/Photon) no longer exist.
#include <math.h>

// Health bar geometry and colour, in their own translation unit (hfs.mm).
BOOL HfsBarGeom(CGFloat boxX, CGFloat footY, CGFloat boxH, int hpVal,
                CGFloat *outX1, CGFloat *outY1, CGFloat *outX2, CGFloat *outY2);
UIColor *HfsBarStrokeColor(void);
typedef struct {
    BOOL ticks, corner;
} HfsBoxStyle;
void HfsAppendBox2D(UIBezierPath *p, CGRect r, HfsBoxStyle st);

// ---- 1.2.0 TypeInfo RVAs (script.json of the 1.2.0 iOS dump) --------------
// Old names in the comments are the 1.0.0 ones; the classes were matched by
// field layout, not by name (obfuscated names rotate every build).
#define NC_JUG_RVA 194511608u // pey   (was jug)  player entity
#define NC_YDE_RVA 194503496u // kbo   (was yde)  world (implements sif)
#define NC_BWT_RVA 194522904u // wep   - second world class (server/lobby sif impl)
#define NC_CAM_RVA 194428784u // UnityEngine.Camera_TypeInfo
#define NC_DWY_RVA 194507704u // msw   (was dwy)  body-root part, Transform @0x28
#define NC_VXC_RVA 194508512u // nfu   (was vxc)  snapshot actor, name @0x18, id @0x13
#define NC_MQY_RVA 194508512u // nfu   - per-actor info merged into the actor itself
#define NC_YYC_RVA 194498376u // gxi   (was yyc)  world snapshot manager, +0x48 = NetObject list
#define NC_NWB_RVA 194508512u // nfu   - snapshot-frame chain is gone; alias of the actor class
#define NC_KPE_RVA 194492512u // dge   (was kpe)  weaponry part
#define NC_BQW_RVA 194512696u // pxc   (was bqw)  render part: CharacterBindings @0x30
#define NC_HHW_RVA 194499072u // hhw   - PlayerInfo element in the actor's List<gij>, name @+0x18
// Skeleton chain, from dump.cs (1.0.0). The old BipedMap slot table is gone —
// no class in this build holds a fixed array of bone Transforms (a scan for
// >=5 Transform fields finds none), so bones come from a dictionary instead:
//   jug -> parts (List<jas>) -> element with klass bqw
//   bqw+0x30 CharacterBindings -> +0x20 BonesDictionary
//   BonesDictionary : SerializableDictionary<HumanBodyBones, Transform>
// SerializableDictionaryBase declares no fields itself, so the generic ones
// sit right after the arm64 object header, in declaration order:
//   +0x10 m_dict, +0x18 m_keys (HumanBodyBones[]), +0x20 m_values (Transform[])
#define NC_BQW_BINDINGS 0x30
#define NC_CB_BONES 0x20
// BonesDictionary+0x10 is a Dictionary`2. Mono keeps the bones in `entries`,
// not in the parallel keys/values arrays, so that is what gets walked:
//   dictionary +0x18 entries[]  Entry<HumanBodyBones, Transform>, stride 24
//                                hashCode +0, next +4, key +8, value +0x10
//   dictionary +0x20 count,  +0x2C freeCount
// Layout taken from the working reference (Axiom), which reads the same chain.
#define NC_DICT_ENTRIES 0x18
#define NC_DICT_COUNT   0x20
#define NC_ENT_STRIDE   24
// Weapon chain, all from dump.cs (1.0.0):
//   jug -> eqx+0x20 sty (component registry) -> sty+0x10 dtq[] -> kpe
//   kpe is also reachable straight from the parts list (jug+0x28), which is
//   where the body-root part lives, so both walks are tried.
//   kpe+0x30 WeaponContext -> +0x48 ActiveWeapon (gjw) -> +0x10 WeaponId.Raw
#define NC_E_STY 0x20         // jug -> sty component registry
#define NC_STY_COMP 0x10      // sty -> dtq[] components
#define NC_STY_COMP2 0x38     // sty -> dtq[] components (late-registered)
#define NC_KPE_WCTX 0x30      // kpe -> WeaponContext
#define NC_WCTX_ACTIVE 0x48   // WeaponContext -> gjw ActiveWeapon
#define NC_GJW_WEAPONID 0x10  // gjw -> WeaponId.Raw (byte)
#define NC_E_NETID 0x10        // jug NetObjectId (u64)
#define NC_E_DWY   0x68        // jug -> dwy body root
#define NC_DWY_TF  0x28        // dwy -> Transform
#define NC_E_OWNER 0x14
#define NC_E_PARTS 0x28
#define NC_E_STATS 0x70
#define NC_E_SIDE  0x90
#define NC_GDA_HP  0x10
// 1.2.0 world -> entity registry, exactly as the working reference walks it:
//   kbo + 0x40 -> ycu (ObjectRegistry)   [wep uses +0x50]
//   ycu + 0x30 -> nxy (NetObjectStore)
//   nxy + 0x18 -> fqf<dwh>  (array @+0x10, count @+0x18, data @array+0x20)
// The old gxi/iul guess is replaced by this registry chain, which is what the
// working binary actually enumerates players from.
#define NC_W_WSA   0x40
#define NC_W_WSA_LOBBY 0x50
#define NC_WSA_LNQ 0x30
#define NC_NXY_LIST 0x18
#define NC_LNQ_CGD 0x0  // unused: nxy+0x18 already is the fqf<dwh> list
// Nickname chain, exactly as the working reference walks it (name_cache):
//   world+0x30 -> uyo (kbo) / +0x60 (wep) ; uyo+0x10 -> ufi<rgl>
//   ufi+0x18 -> rgl[] snapshot array (count @arr+0x18, data @arr+0x20)
//   -> newest rgl (max uint @rgl+0x18) -> rgl+0x28 -> iul<uxm>
//   -> iul+0x10 actor array, count @iul+0x18 -> nfu
//   -> nfu+0x28 is List<gij>; the hhw element holds the real nickname at
//      hhw+0x18. (nfu+0x18 is an opaque account uid - hex garbage labels.)
#define NC_W_YYC   0x30
#define NC_YYC_ODC 0x10
#define NC_ODC_ARR 0x18
#define NC_NWB_ID  0x18
#define NC_NWB_AAB 0x28
#define NC_AAB_ARR 0x10
#define NC_AAB_CNT 0x18
#define NC_VXC_LIST 0x28
#define NC_MQY_NAME 0x18
#define NC_BONE_MAX 18
#define NC_LIST_ARR 0x10
#define NC_LIST_CNT 0x18
#define NC_ARR_LEN 0x18
#define NC_ARR_DATA 0x20
#define NC_W_TRANSPORT 0xC0
#define NC_T_ACTOR 0xB0
#define NC_A_ID    0x13
#define NC_MAX_ENT 64
#define NC_PART_SLOTS 64

// ---- Static world discovery (no memory scan) --------------------------
// Walking Unity's PlayerLoop from VContainer's static fields reaches the
// gameplay services directly, which is where the live world lives. This is
// the working reference's approach and it costs ~100 pointer reads instead of
// a multi-gigabyte sweep, so the overlay is up on the first frame after the
// map loads.
//
//   PlayerLoopHelper_TypeInfo -> Il2CppClass
//     +0xB8 static fields -> +0x00 List<PlayerLoopRunner>
//       runner +0x10 -> class, +0x18 -> the loop item list
//         item +0x10 -> service collection, +0x20 must be 0
//           service is one of the four below -> service+off is the world
//
// The four services are the ones holding a `ven` (the world interface) at that
// exact offset, confirmed in dump.cs: dir.nnbo, lan.xtig, iul.ytgn, onb.dnsw.
#define NC_PLH_RVA  194466192u  // VContainer.Unity.PlayerLoopHelper_TypeInfo (1.2.0)
#define NC_SUX_RVA  193029496u  // sux  - ajg @0x10
#define NC_MHY_RVA  193020664u  // mhy  - ajg @0x10
#define NC_ZZQ_RVA  193039576u  // zzq  - ajg @0x10
#define NC_DIR_RVA  193008992u  // dir  - ven @0x10
#define NC_LAN_RVA  193019024u  // lan  - ven @0x10
#define NC_IUL_RVA  193016024u  // iul  - ven @0x40
#define NC_ONB_RVA  193023584u  // onb  - ven @0x38
#define NC_CFX_RVA  193007648u  // cfx  - ajg @0x20
#define NC_UEW_RVA  193031376u  // uew  - ajg @0x28
#define NC_ILB_RVA  193015576u  // ilb  - ajg @0x10
#define NC_XHV_RVA  193036016u  // xhv  - ajg @0x10
// Camera: loa is <mainCameraController>, qst is <armsCameraController>. Both
// are evu, so both carry a Camera at evu+0x20 - only loa may be taken, and the
// two are told apart by class NAME at runtime (NcKlassNameIs), not by the
// *_TypeInfo RVAs that used to live here.
#define NC_LOA_CAM_OFF 0x20

extern "C" kern_return_t mach_vm_region(vm_map_t, mach_vm_address_t *,
    mach_vm_size_t *, vm_region_flavor_t, vm_region_info_t,
    mach_msg_type_number_t *, mach_port_t *);

static uint64_t g_entFrame = 0; // entity/part caches are keyed on this
static mach_vm_address_t g_ncUnity = 0;
static mach_vm_address_t g_ncJugKlass = 0;
// Set when the live world is the server/lobby world (`wep`) rather than the
// match client world (`kbo`). Same registry below the world, different offset
// to reach it, so everything downstream just has to ask where the registry is.
static bool g_ncWorldLobby = false;

// Offset of the `wsa` registry on whichever world is live.
static int NcWorldWsaOff(void) {
    return g_ncWorldLobby ? NC_W_WSA_LOBBY : NC_W_WSA;
}

// Offset of the `uyo` snapshot holder. kbo keeps it at +0x30, wep at +0x60.
static int NcWorldYycOff(void) {
    return g_ncWorldLobby ? 0x60 : NC_W_YYC;
}
static mach_vm_address_t g_ncYdeKlass = 0;
static mach_vm_address_t g_ncBwtKlass = 0;

// Either world class counts, and this also records which one is live so
// the registry offset can be chosen. wep is the server/lobby world: the ESP
// used to go blank until a match started, because only kbo was ever accepted.
static bool NcWorldIsWorld(mach_vm_address_t obj, task_t task) {
    if (obj < 0x1000000) return false;
    mach_vm_address_t k = Read<mach_vm_address_t>(obj, task);
    if (k == g_ncYdeKlass && g_ncYdeKlass > 0x1000000) {
        g_ncWorldLobby = false;
        return true;
    }
    if (k == g_ncBwtKlass && g_ncBwtKlass > 0x1000000) {
        g_ncWorldLobby = true;
        return true;
    }
    return false;
}

// The Il2CppClass* of an object: every managed object starts with it. Every
// class-name test in this file goes through this - NcKlassNameIs reads
// Il2CppClass at its argument, so handing it the object itself reads a class
// name out of unrelated memory and matches nothing.
static inline mach_vm_address_t NcKlassOf(mach_vm_address_t obj, task_t task) {
    if (obj < 0x1000000) return 0;
    mach_vm_address_t k = Read<mach_vm_address_t>(obj, task);
    return k < 0x1000000 ? 0 : k;
}

static mach_vm_address_t g_ncCamKlass = 0;
static mach_vm_address_t g_ncDwyKlass = 0;
static mach_vm_address_t g_ncVxcKlass = 0;
static mach_vm_address_t g_ncMqyKlass = 0;
static mach_vm_address_t g_ncYycKlass = 0;
static mach_vm_address_t g_ncNwbKlass = 0;
static mach_vm_address_t g_ncKpeKlass = 0;
static mach_vm_address_t g_ncBqwKlass = 0;
static mach_vm_address_t g_ncHhwKlass = 0;

// actorId byte -> nickname, refreshed every frame from the live snapshot
// actor list (vxc). Keyed by the same byte the entity owner uses.
struct NcNameEnt { uint8_t aid; NSString *name; };
static NcNameEnt g_ncNames[64];
static int g_ncNameCount = 0;

// Il2Cpp System.String -> NSString. Length at +0x10, UTF-16 at +0x14.
// Mirrors Axiom: reject len 0, over the cap, unpaired surrogates and any
// control character (all of which showed up as garbage labels before).
static NSString *NcReadIl2String(mach_vm_address_t s, task_t task, int maxLen) {
    if (s < 0x1000000) return nil;
    int len = Read<int>(s + 0x10, task);
    if (len <= 0 || len > maxLen) return nil;
    uint16_t chars[64];
    if (len > 64) return nil;
    if (!ReadBuf(s + 0x14, chars, (size_t)len * 2u, task)) return nil;
    for (int i = 0; i < len; i++) {
        unsigned c = chars[i];
        if (c < 0x20 || c == 0xFFFF) return nil;
        if (c >= 0xD800 && c <= 0xDBFF) { // high surrogate must pair
            if (i + 1 >= len) return nil;
            unsigned lo = chars[i + 1];
            if (lo < 0xDC00 || lo > 0xDFFF) return nil;
            i++;
        } else if (c >= 0xDC00 && c <= 0xDFFF) {
            return nil;
        }
    }
    return [NSString stringWithCharacters:(const unichar *)chars length:len];
}

// Il2CppClass::name for a klass pointer, compared against a C string.
//
// `name` is a plain char* at +0x10 - a NUL-terminated C string, NOT an
// Il2CppString, so NcReadIl2String does not apply here. Axiom reads it exactly
// this way (validate printable, stop at NUL).
//
// Why a name and not a *_TypeInfo pointer: a TypeInfo RVA is a file offset
// that moves whenever the game updates, and the compare then silently stops
// matching - it never fails, it just quietly matches nothing. That is not a
// theoretical risk here, it is the bug this replaced: NC_LOA_RVA and
// NC_QST_RVA had both gone stale at the same time, so the main camera was
// never found AND the arms camera was never rejected, and the walk handed
// back the arms camera on every run. A class name cannot rot that way.
static bool NcKlassNameIs(mach_vm_address_t klass, const char *want, task_t task) {    if (klass < 0x1000000) return false;
    mach_vm_address_t np = Read<mach_vm_address_t>(klass + 0x10, task);
    if (np < 0x1000000) return false;
    char buf[24];
    if (!ReadBuf(np, buf, sizeof(buf), task)) return false;
    buf[sizeof(buf) - 1] = '\0';
    size_t i = 0;
    while (want[i] != '\0' && buf[i] == want[i]) i++;
    return want[i] == '\0' && buf[i] == '\0';
}

// Resolve the hhw element inside an nfu actor's List<gij> and read its
// nickname. The working reference compares the element's klass to hhw
// (PlayerInfo); treat a TypeInfo compare as advisory instead of a hard filter
// so a wrong guess here does not blank every name.
static NSString *NcNameFromActor(mach_vm_address_t vxc, task_t task) {
    mach_vm_address_t list = Read<mach_vm_address_t>(vxc + NC_VXC_LIST, task);
    if (list < 0x1000000) return nil;
    mach_vm_address_t arr = Read<mach_vm_address_t>(list + NC_LIST_ARR, task);
    int cnt = Read<int>(list + NC_LIST_CNT, task);
    if (arr < 0x1000000 || cnt <= 0 || cnt > 16) return nil;
    NSString *fallback = nil;
    for (int i = 0; i < cnt; i++) {
        mach_vm_address_t el = Read<mach_vm_address_t>(arr + NC_ARR_DATA + (mach_vm_address_t)i * 8u, task);
        if (el < 0x1000000) continue;
        bool isHhw = (g_ncHhwKlass > 0x1000000 &&
                      Read<mach_vm_address_t>(el, task) == g_ncHhwKlass);
        NSString *s = NcReadIl2String(
            Read<mach_vm_address_t>(el + NC_MQY_NAME, task), task, 64);
        if (isHhw && s) return s;
        if (!fallback && s) fallback = s;
    }
    return fallback;
}

// Walk world -> snapshot -> actor list, exactly like Axiom's snapshot_actors.
// Built into a scratch table first: a frame where any hop fails keeps the
// previous names instead of blanking every label to ???.
static uint64_t NcNowMs(void);
static uint64_t NcNowUs(void);

// Nickname table. This used to rebuild every frame, ~260 reads of pure waste:
// a nickname only changes when someone renames or reconnects, so a full pass
// at 2 Hz is indistinguishable - a rename shows inside half a second, next to
// a box that is itself moving every frame.
//
// Between full passes the strings already in hand are reused. The actor list
// still gets walked (that is how a joining player is noticed), but the string
// read for each known id is skipped, which is the expensive half. A periodic
// full refresh keeps a real rename from being hidden forever.
static void NcReadSnapshotNames(mach_vm_address_t world, task_t task) {
    static NcNameEnt tmp[64];
    uint8_t seen[64] = {0};
    static uint64_t lastPassMs = 0;
    static uint64_t lastFullMs = 0;
    // Seeded from the previous table. Replacing it wholesale meant any pass
    // that saw fewer actors than the last one dropped the difference, and those
    // players showed ??? until the next pass happened to read them again.
    int tmpCount = 0;
    {
        int keep = g_ncNameCount;
        if (keep > 64) keep = 64;
        for (int i = 0; i < keep; i++) tmp[tmpCount++] = g_ncNames[i];
    }
    if (world < 0x1000000) return;
    // 1.2.0: world -> uyo -> ufi<rgl> -> rgl[] -> newest rgl -> iul<uxm> ->
    // nfu actors. This is the working reference's name_cache chain; the actor
    // id byte is at nfu+0x13 and the nickname comes from NcNameFromActor.

    uint64_t nowMs = NcNowMs();
    if (lastPassMs != 0 && nowMs - lastPassMs < 500u) return;   // 2 Hz
    lastPassMs = nowMs;
    bool full = (lastFullMs == 0 || nowMs - lastFullMs >= 3000u);
    if (full) lastFullMs = nowMs;

    mach_vm_address_t yyc = Read<mach_vm_address_t>(world + NcWorldYycOff(), task);
    if (yyc < 0x1000000) return;
    mach_vm_address_t odc = Read<mach_vm_address_t>(yyc + NC_YYC_ODC, task);
    if (odc < 0x1000000) return;
    mach_vm_address_t snapArr = Read<mach_vm_address_t>(odc + NC_ODC_ARR, task);
    if (snapArr < 0x1000000) return;
    int snapCnt = Read<int>(snapArr + NC_ARR_LEN, task);
    if (snapCnt <= 0 || snapCnt > 256) return;

    // newest snapshot = highest nwb id (Axiom picks the max, not the last)
    mach_vm_address_t bestNwb = 0;
    uint32_t bestId = 0;
    for (int i = 0; i < snapCnt; i++) {
        mach_vm_address_t nwb = Read<mach_vm_address_t>(snapArr + NC_ARR_DATA + (mach_vm_address_t)i * 8u, task);
        if (nwb < 0x1000000) continue;
        uint32_t id = Read<uint32_t>(nwb + NC_NWB_ID, task);
        if (bestNwb == 0 || id > bestId) { bestId = id; bestNwb = nwb; }
    }
    if (bestNwb == 0) return;

    mach_vm_address_t aab = Read<mach_vm_address_t>(bestNwb + NC_NWB_AAB, task);
    if (aab < 0x1000000) return;
    mach_vm_address_t actArr = Read<mach_vm_address_t>(aab + NC_AAB_ARR, task);
    int actCnt = Read<int>(aab + NC_AAB_CNT, task);
    if (actArr < 0x1000000 || actCnt <= 0 || actCnt > 128) return;

    for (int i = 0; i < actCnt; i++) {
        mach_vm_address_t vxc = Read<mach_vm_address_t>(actArr + NC_ARR_DATA + (mach_vm_address_t)i * 8u, task);
        if (vxc < 0x1000000) continue;
        uint8_t aid = Read<uint8_t>(vxc + NC_A_ID, task);
        if (!aid || aid >= 64) continue;
        int slot = -1;
        for (int k = 0; k < tmpCount; k++) {
            if (tmp[k].aid == aid) { slot = k; break; }
        }
        NSString *s = nil;
        if (!full && slot >= 0 && tmp[slot].name) {
            s = tmp[slot].name;   // already have it, do not re-read
        } else {
            s = NcNameFromActor(vxc, task);
        }
        if (!s) continue;
        if (slot < 0) {
            if (tmpCount >= 64) continue;
            slot = tmpCount++;
        }
        tmp[slot].aid = aid;
        tmp[slot].name = s;
        seen[slot] = 1;
    }

    // Entries this pass did not confirm are dropped ONLY on a full pass. A
    // short read of the actor list must not erase names: that is what made a
    // nickname blink to ??? for a pass and then come back. Between full passes
    // the table only grows, so a player cannot lose a name he already had.
    if (full) {
        int w = 0;
        for (int i = 0; i < tmpCount; i++) {
            if (seen[i]) tmp[w++] = tmp[i];
        }
        tmpCount = w;
    }

    if (tmpCount == 0) return; // keep last good table
    for (int i = 0; i < tmpCount; i++) {
        g_ncNames[i] = tmp[i];
    }
    g_ncNameCount = tmpCount;
}
static uint64_t NcNowMs(void) {
    struct timespec ts; clock_gettime(CLOCK_MONOTONIC, &ts);
    return (uint64_t)ts.tv_sec * 1000u + (uint64_t)ts.tv_nsec / 1000000u;
}

// Microsecond clock, for timing the player-loop walk. NcNowMs is too coarse to
// measure it: at 120 Hz the budget is 8 ms and a walk that costs 4 would round
// to the same number as one that costs 0.
static uint64_t NcNowUs(void) {
    struct timespec ts; clock_gettime(CLOCK_MONOTONIC, &ts);
    return (uint64_t)ts.tv_sec * 1000000u + (uint64_t)ts.tv_nsec / 1000u;
}

// helper -> registry -> collection -> items chain with count/capacity sanity.
// Managed container -> (elements, count), accepting either List<T> or T[].
// Both are 0x18 = count; they differ in where the elements live. Ambiguity is
// resolved by checking that the candidate array's own length agrees with the
// count, so a wrong guess costs one read instead of walking garbage.
// Upper bound on one container's element count. Generous: a scene can register
// hundreds of services, and rejecting a container drops everything inside it.
#define NC_CONTAINER_MAX 8192

struct NcRange { mach_vm_address_t arr; int count; };
static NcRange NcContainer(mach_vm_address_t c, task_t task) {
    NcRange r = {0, 0};
    if (c < 0x1000000) return r;
    int n = Read<int>(c + 0x18, task);
    // A busy scene registers hundreds of tickable items and services. The old
    // cap of 256 rejected the whole container outright, which dropped the item
    // holding the camera and made the overlay blink out mid-match.
    if (n <= 0 || n > NC_CONTAINER_MAX) return r;

    // A managed array of references holds its first element at +0x20; a List<T>
    // holds _version there, a small counter. That separates the two without
    // reading a class name, and it has to be checked first: on an array
    // +0x10 is the bounds pointer, and whatever sits past it can pass as a
    // backing array by accident.
    mach_vm_address_t first = Read<mach_vm_address_t>(c + 0x20, task);
    if (first >= 0x1000000 && (first & 7) == 0) {
        r.arr = c + 0x20;                                               // T[] inline
        r.count = n;
        return r;
    }

    // List<T>: elements live in the backing array behind +0x10, and its
    // capacity is >= the size. Comparing capacity == size rejected every list
    // with spare capacity, and the array reading above then handed back
    // _version as if it were the element array - which is what killed the
    // whole player-loop walk and sent the overlay back to scanning.
    mach_vm_address_t inner = Read<mach_vm_address_t>(c + 0x10, task);   // List<T>._items
    int cap = (inner > 0x1000000) ? Read<int>(inner + 0x18, task) : 0;
    if (inner > 0x1000000 && cap >= n && cap <= 8192) {
        r.arr = inner + 0x20;
        r.count = n;
        return r;
    }

    r.arr = c + 0x20;                                                   // last resort
    r.count = n;
    return r;
}

// All eleven services that carry the live world, with the offset of the field
// holding it. Offsets match dump.cs exactly, entry for entry, with the working
// reference's table.
//
// The four found first (dir, lan, iul, onb) hold it as a `ven`. The other
// seven hold an `ajg`, which the world itself implements - so the same read
// yields the world there too, and the result is class-checked either way.
// Four were not enough: those four are the molotov and bomb VFX systems and
// are not registered in every scene, so the walk reached the services and
// found nothing.

// 1.2.0: world discovery uses the working reference's 410-entry service table
// (nc_svc_table.h): service klass NAME -> offset of the world field. The result
// is class-checked (kbo or wep), so a wrong entry is harmless. This replaces the
// old byte-probe, which missed worlds whose field sat past the probed window and
// rejected the wep world class entirely.

// Offsets tried when hunting for the managed Camera on a service. loa (the
// camera service) has it at +0x20 via evu.<npiv>, confirmed in dump.cs; the
// rest cover sibling camera controllers so a rename in the game does not cost
// the overlay. Each hit is accepted only if the result's class really is

// Service klass NAME -> offset of the field holding the live world. This is
// the working reference's 410-entry table (nc_svc_table.h), regenerated for
// 1.2.0. The name is a plain char* at Il2CppClass+0x10; every entry is <= 3
// chars, so one 8-byte read covers it and the match is done in memory.
static uint32_t NcSvcWorldOff(mach_vm_address_t klass, task_t task) {
    if (klass < 0x1000000) return 0;
    mach_vm_address_t np = Read<mach_vm_address_t>(klass + 0x10, task);
    if (np < 0x1000000) return 0;
    char name[8];
    if (!ReadBuf(np, name, sizeof(name), task)) return 0;
    name[7] = '\0';
    size_t len = strnlen(name, 4);
    if (len == 0 || len > 3 || name[len] != '\0') return 0;
    for (int i = 0; i < NC_SVC_TABLE_COUNT; i++) {
        if (kNcSvcTable[i].name[0] == name[0] &&
            strcmp(kNcSvcTable[i].name, name) == 0) {
            return kNcSvcTable[i].off;
        }
    }
    return 0;
}

// One pass over Unity's player loop yields both the world and the camera.
// Returns false if the walk itself failed (no player loop, unreadable static
// fields); individual services may simply not hold either, in which case the
// caller falls back to the scan.
static bool NcStaticScene(mach_vm_address_t base, task_t task,
                          mach_vm_address_t *worldOut,
                          mach_vm_address_t *camOut) {
    *worldOut = 0;
    *camOut = 0;
    // 1.2.0 camera pick: prefer the `idi` whose [idi+0x10] holder is class `qjz`
    // (Axiom sub_1000D2F48); the first plain `idi` stays as the fallback.
    bool camQjzOk = false;
    mach_vm_address_t altWorld = 0;   // wep fallback if no kbo is found
    g_walkRunners = g_walkItems = g_walkSvcs = 0;
    if (g_ncYdeKlass < 0x1000000 && g_ncBwtKlass < 0x1000000) { g_walkStage = 1; return false; }

    mach_vm_address_t klass = Read<mach_vm_address_t>(base + NC_PLH_RVA, task);
    if (klass < 0x1000000) { g_walkStage = 2; return false; }
    mach_vm_address_t statics = Read<mach_vm_address_t>(klass + 0xB8, task);
    if (statics < 0x1000000) { g_walkStage = 3; return false; }

    NcRange runners = NcContainer(Read<mach_vm_address_t>(statics, task), task);
    if (!runners.arr) { g_walkStage = 4; return false; }
    g_walkRunners = runners.count;

    for (int i = 0; i < runners.count; i++) {
        mach_vm_address_t runner = Read<mach_vm_address_t>(runners.arr + i * 8u, task);
        if (runner < 0x1000000) continue;
        mach_vm_address_t rKlass = Read<mach_vm_address_t>(runner + 0x10, task);
        if (rKlass < 0x1000000) continue;
        NcRange items = NcContainer(Read<mach_vm_address_t>(rKlass + 0x18, task), task);
        if (!items.arr) continue;
        g_walkItems += items.count;

        for (int j = 0; j < items.count; j++) {
            mach_vm_address_t item = Read<mach_vm_address_t>(items.arr + j * 8u, task);
            if (item < 0x1000000) continue;
            if (Read<uint8_t>(item + 0x20, task) != 0) continue;   // item disabled
            NcRange svcs = NcContainer(Read<mach_vm_address_t>(item + 0x10, task), task);
            if (!svcs.arr) continue;
            g_walkSvcs += svcs.count;

            for (int k = 0; k < svcs.count; k++) {
                mach_vm_address_t svc = Read<mach_vm_address_t>(svcs.arr + k * 8u, task);
                if (svc < 0x1000000) continue;
                mach_vm_address_t sk = Read<mach_vm_address_t>(svc, task);

                // 1.2.0: the working reference's service table maps each
                // service's klass NAME to the offset of its world field. One
                // name read + one field read per service. kbo wins outright; a
                // wep hit is kept only as a fallback if no kbo is found.
                if (*worldOut == 0 && sk > 0x1000000) {
                    uint32_t woff = NcSvcWorldOff(sk, task);
                    if (woff) {
                        mach_vm_address_t w = Read<mach_vm_address_t>(svc + woff, task);
                        if (w > 0x1000000) {
                            mach_vm_address_t wk = Read<mach_vm_address_t>(w, task);
                            if (g_ncYdeKlass > 0x1000000 && wk == g_ncYdeKlass) {
                                *worldOut = w;
                                g_ncWorldLobby = false;
                            } else if (g_ncBwtKlass > 0x1000000 && wk == g_ncBwtKlass && !altWorld) {
                                altWorld = w;
                            }
                        }
                    }
                }

                // Camera. 1.2.0: `idi` is <mainCameraController>, `gfd` is
                // <armsCameraController> (dump.cs: gfd/idi local names in
                // vmf.<LoadResourcesAsync>d__24, gxc fields kytc/askr). Both
                // are `rqa`, both carry a Camera at rqa+0x20, so layout alone
                // cannot tell them apart; only the class NAME can. The arms
                // camera is parented to the viewmodel, so projecting with it
                // gives a box that tracks the weapon sway instead of the
                // world: it drifts as you move or turn. Axiom 1.2.0 uses
                // `idi` (sub_1000F8704 -> a1[6] -> [a1[6]+0x20] Camera,
                // validated "Camera" in sub_1000D2F48) and never reads a
                // camera from `gfd`.
                //
                // Axiom additionally requires [a1[6]+0x10] to have class name
                // `qjz` (local player NetObjectId holder); cheap to mirror.
                //
                // Both are picked by class NAME, never by TypeInfo pointer.
                // The two RVAs this used to compare against (NC_LOA_RVA,
                // NC_QST_RVA) were stale in the same build, and that is
                // exactly how the arms camera won. Reading the name off the
                // class is what the working reference does and it cannot go
                // stale.
                bool isMain = false, isArms = false;
                {
                    mach_vm_address_t c0 = Read<mach_vm_address_t>(svc + 0x20, task);
                    if (c0 < 0x1000000) continue;
                    if (Read<mach_vm_address_t>(c0, task) != g_ncCamKlass) continue;
                    if (NcKlassNameIs(sk, "idi", task))      isMain = true;
                    else if (NcKlassNameIs(sk, "gfd", task)) isArms = true;
                    if (isArms) continue;                     // arms camera, never
                    if (!isMain) {
                        // Some sibling camera controller. Keep the first as a
                        // fallback so a rename does not blank the overlay, but
                        // never prefer it over the real main camera controller.
                        if (!*camOut && !g_ncCamAlt) g_ncCamAlt = c0;
                        continue;
                    }
                    // Mirror Axiom's holder check: [idi+0x10] is `qjz` (local
                    // player holder). Prefer an idi that passes it; keep the
                    // first plain idi so a layout shift cannot blank the ESP.
                    mach_vm_address_t qjz = Read<mach_vm_address_t>(svc + 0x10, task);
                    bool qok = qjz > 0x1000000 &&
                               NcKlassNameIs(NcKlassOf(qjz, task), "qjz", task);
                    if (!*camOut || (qok && !camQjzOk)) {
                        *camOut = c0;
                        g_ncCamCtrl = svc;   // mainCameraController, for the aimbot
                        camQjzOk = qok;
                    }
                }
            }
        }
    }
    if (!*worldOut && altWorld) { *worldOut = altWorld; g_ncWorldLobby = true; }
    if (!*camOut) { *camOut = g_ncCamAlt; g_ncCamGfd = 0; }   // fallback sibling
    else { g_ncCamGfd = 1; }                                  // idi won by name
    g_ncCamAlt = 0;
    if (!*worldOut && !*camOut) g_walkStage = 6;
    else if (!*worldOut) g_walkStage = 7;
    else if (!*camOut) g_walkStage = 8;
    else g_walkStage = 9;
    return true;
}

static bool NcValidChain(mach_vm_address_t world, task_t task) {
    if (world < 0x1000000) return false;
    // 1.2.0 (working reference valid_world_a): world+0x40 (kbo) / +0x50 (wep)
    // -> ycu; ycu+0x30 -> nxy; nxy+0x18 -> fqf<dwh>. The list's count (@+0x18)
    // and its backing array's capacity (@arr+0x18) must both be in [1,0x2000]
    // with count <= capacity. That rejects a stale/wrong world cheaply.
    mach_vm_address_t reg = Read<mach_vm_address_t>(world + NcWorldWsaOff(), task);
    if (reg < 0x1000000) return false;
    mach_vm_address_t store = Read<mach_vm_address_t>(reg + NC_WSA_LNQ, task);
    if (store < 0x1000000) return false;
    mach_vm_address_t list = Read<mach_vm_address_t>(store + NC_NXY_LIST, task);
    if (list < 0x1000000) return false;
    mach_vm_address_t arr = Read<mach_vm_address_t>(list + NC_LIST_ARR, task);
    if (arr < 0x1000000) return false;
    uint32_t cnt = Read<uint32_t>(list + NC_LIST_CNT, task);
    uint32_t cap = Read<uint32_t>(arr + NC_ARR_LEN, task);
    if (cnt < 1 || cnt > 0x2000 || cap < 1 || cap > 0x2000) return false;
    return cnt <= cap;
}

static mach_vm_address_t g_entList[NC_MAX_ENT];
static int g_entCount = 0;
static uint64_t g_entListFrame = 0;

// One full entity enumeration per frame: item pointers come in a single
// ReadBuf, klass check is one read per item, only jug matches go further.
static int NcEntities(mach_vm_address_t world, mach_vm_address_t jugKlass, task_t task) {
    if (g_entListFrame == g_entFrame) return g_entCount;
    g_entListFrame = g_entFrame;
    g_entCount = 0;
    mach_vm_address_t helper = Read<mach_vm_address_t>(world + NcWorldWsaOff(), task);
    mach_vm_address_t store = (helper > 0x1000000) ? Read<mach_vm_address_t>(helper + NC_WSA_LNQ, task) : 0;
    mach_vm_address_t list = (store > 0x1000000) ? Read<mach_vm_address_t>(store + NC_NXY_LIST, task) : 0;
    if (list < 0x1000000) return 0;
    mach_vm_address_t arr = Read<mach_vm_address_t>(list + 0x10, task);
    int cnt = Read<int>(list + 0x18, task);
    if (arr < 0x1000000 || cnt <= 0 || cnt > 2048) return 0;
    static mach_vm_address_t buf[2048];
    if (!ReadBuf(arr + 0x20, buf, (size_t)cnt * 8u, task)) return 0;
    // Klass is the first word of every object. Objects allocated together sit
    // next to each other in the managed heap, so headers are pulled in runs
    // that span those neighbours instead of one syscall per object. The run is
    // bounded in both length and span: objects that are far apart fall back to
    // a single read rather than dragging in the gap between them.
    static mach_vm_address_t klass[2048];
    static uint8_t scratch[64 * 1024];
    for (int i = 0; i < cnt && i < 2048; i++) klass[i] = 0;
    int i = 0;
    while (i < cnt && i < 2048) {
        mach_vm_address_t base = buf[i];
        if (base < 0x1000000) { i++; continue; }
        mach_vm_address_t end = base + 8;
        int j = i + 1;
        while (j < cnt && j < 2048 && j - i < 32 &&
               buf[j] >= end && buf[j] + 8 - end <= 2048) {
            end = buf[j] + 8;
            j++;
        }
        size_t span = (size_t)(end - base);
        if (span <= sizeof(scratch) && ReadBuf(base, scratch, span, task)) {
            for (int k = i; k < j; k++) {
                mach_vm_address_t at = buf[k] - base;
                if (at + 8 <= span) memcpy(&klass[k], scratch + at, 8);
            }
        } else {
            for (int k = i; k < j; k++) klass[k] = Read<mach_vm_address_t>(buf[k], task);
        }
        i = j;
    }
    for (int k = 0; k < cnt && g_entCount < NC_MAX_ENT; k++) {
        mach_vm_address_t p = buf[k];
        if (p < 0x1000000) continue;
        if (jugKlass > 0x1000000) {
            if (klass[k] != jugKlass) continue;
        } else {
            uint8_t side = Read<uint8_t>(p + NC_E_SIDE, task);
            if (side == 0 || side > 32) continue;
        }
        bool dup = false;
        for (int j = 0; j < g_entCount; j++) if (g_entList[j] == p) { dup = true; break; }
        if (!dup) g_entList[g_entCount++] = p;
    }
    return g_entCount;
}

static const mach_vm_address_t *NcEntList(void) { return g_entList; }

static inline uint8_t NcOwner(mach_vm_address_t e, task_t task) {
    return Read<uint8_t>(e + NC_E_OWNER, task);
}

static inline uint8_t NcSide(mach_vm_address_t e, task_t task) {
    return Read<uint8_t>(e + NC_E_SIDE, task);
}

static int NcHp(mach_vm_address_t e, task_t task) {
    mach_vm_address_t st = Read<mach_vm_address_t>(e + NC_E_STATS, task);
    if (st < 0x1000000) return 0;
    return (int)Read<uint16_t>(st + NC_GDA_HP, task);
}

// Nickname from the live snapshot actor list, keyed by the entity owner
// byte. WorldBrowserData reader stays as fallback.
static NSString *NcName(mach_vm_address_t e, task_t task) {
    uint8_t owner = NcOwner(e, task);
    for (int i = 0; i < g_ncNameCount; i++) {
        if (g_ncNames[i].aid == owner && g_ncNames[i].name.length)
            return g_ncNames[i].name;
    }
    mach_vm_address_t nnv = Read<mach_vm_address_t>(e + 0x78, task);
    if (nnv < 0x1000000) return nil;
    NSString *fallback = nil;
    for (int k = 0; k < 2; k++) {
        mach_vm_address_t bxd = Read<mach_vm_address_t>(nnv + (k ? 0x18 : 0x10), task);
        if (bxd < 0x1000000) continue;
        mach_vm_address_t ns = Read<mach_vm_address_t>(bxd + 0x40, task);
        if (ns < 0x1000000) continue;
        int len = Read<int>(ns + 0x10, task);
        if (len <= 0 || len >= 32) continue;
        struct NcName32 { uint16_t chars[32]; };
        NcName32 d = Read<NcName32>(ns + 0x14, task);
        NSString *s = [NSString stringWithCharacters:(const unichar *)d.chars length:len];
        if (!s || !s.length) continue;
        if (!fallback) fallback = s;
        if (Read<uint8_t>(bxd + 0x2C, task) == owner) return s;
    }
    return fallback;
}

static bool NcFinitePos(const Vector3 &p) {
    if (p.x == 0 && p.y == 0 && p.z == 0) return false;
    if (!isfinite(p.x) || !isfinite(p.y) || !isfinite(p.z)) return false;
    if (fabsf(p.x) > 20000.0f || fabsf(p.y) > 20000.0f || fabsf(p.z) > 20000.0f) return false;
    return true;
}

// Any part holding a readable Transform works; dwy keeps two (0x28, 0x30).
static Vector3 NcTryPart(mach_vm_address_t part, task_t task) {
    mach_vm_address_t t1 = Read<mach_vm_address_t>(part + 0x28, task);
    if (t1 > 0x1000000) {
        Vector3 p = get_position_by_transform(t1, task);
        if (NcFinitePos(p)) return p;
    }
    mach_vm_address_t t2 = Read<mach_vm_address_t>(part + 0x30, task);
    if (t2 > 0x1000000) {
        Vector3 p = get_position_by_transform(t2, task);
        if (NcFinitePos(p)) return p;
    }
    return {0, 0, 0};
}

struct NcPartSlot { mach_vm_address_t ent; int idx; };
static NcPartSlot g_partCache[NC_PART_SLOTS];

static bool NcReadParts(mach_vm_address_t e, task_t task,
                        mach_vm_address_t *arrOut, int *cntOut) {
    mach_vm_address_t vaa = Read<mach_vm_address_t>(e + NC_E_PARTS, task);
    if (vaa < 0x1000000) return false;
    mach_vm_address_t list = Read<mach_vm_address_t>(vaa + 0x10, task);
    if (list < 0x1000000) return false;
    mach_vm_address_t arr = Read<mach_vm_address_t>(list + 0x10, task);
    int cnt = Read<int>(list + 0x18, task); // List<T>.size (+0x14 is capacity)
    if (arr < 0x1000000 || cnt <= 0 || cnt > 64) return false;
    *arrOut = arr;
    *cntOut = cnt;
    return true;
}

// Eases the head height toward its target.
//
// The height behind it is re-read on a timer, so drawn raw it moves in steps -
// the top edge of every box ticking ten times a second. A frame-rate
// independent exponential filter turns that into a continuous change: the
// fraction is scaled by elapsed time, so the result is the same whether the
// overlay runs at 60 or 120 Hz. The smoothing time is a third of the cache, so
// it settles well before the next update and adds no visible lag.
static float NcSmoothHeadUp(mach_vm_address_t e, float target) {
    static struct { mach_vm_address_t ent; float cur; uint64_t ms; } sm[NC_PART_SLOTS];
    int slot = (int)((e >> 4) % NC_PART_SLOTS);
    uint64_t now = NcNowMs();
    if (sm[slot].ent != e || sm[slot].cur <= 0.0f) {
        sm[slot].ent = e;
        sm[slot].cur = target;
        sm[slot].ms = now;
        return target;
    }
    uint64_t dt = now - sm[slot].ms;
    sm[slot].ms = now;
    if (dt == 0) return sm[slot].cur;
    if (dt > 100u) dt = 100u;                 // a long stall should just snap
    const float tau = 34.0f;                  // ms, ~1/3 of the 100 ms cache
    float k = 1.0f - expf(-(float)dt / tau);
    float out = sm[slot].cur + (target - sm[slot].cur) * k;
    if (!isfinite(out)) out = target;
    sm[slot].cur = out;
    return out;
}

// Axiom 1.2.0 entity world-position reader (sub_10022A208), ported verbatim.
// Three fallback paths, in Axiom's order:
//   1. entity+0x48 -> +0x10 -> +0x10 -> native+0x44   (synced Vector3)
//   2. entity+0x98 -> +0xB0 -> +0x44                  (synced Vector3)
//   3. entity+0x100 -> transform hierarchy walk       (get_position_by_transform)
// The dwy-part transform we used before is a CHILD reference point offset from
// this root by a fixed world vector; that delta is what made the boxes rotate
// off the model when the camera turned. Axiom centers on this root, so we do too.
static bool NcPosAxiom(mach_vm_address_t e, task_t task, Vector3 *out) {
    // Path 1: entity+0x48 -> A; A+0x10 -> B; B+0x10 -> native; native+0x44.
    mach_vm_address_t a = Read<mach_vm_address_t>(e + 0x48, task);
    if (a > 0x1000000) {
        mach_vm_address_t b = Read<mach_vm_address_t>(a + 0x10, task);
        if (b > 0x1000000) {
            mach_vm_address_t nat = Read<mach_vm_address_t>(b + 0x10, task);
            if (nat > 0x1000000) {
                Vector3 p = Read<Vector3>(nat + 0x44, task);
                if (NcFinitePos(p)) { *out = p; return true; }
            }
        }
    }
    // Path 2: entity+0x98 -> C; C+0xB0 -> D; D+0x44.
    mach_vm_address_t c = Read<mach_vm_address_t>(e + 0x98, task);
    if (c > 0x1000000) {
        mach_vm_address_t d = Read<mach_vm_address_t>(c + 0xB0, task);
        if (d > 0x1000000) {
            Vector3 p = Read<Vector3>(d + 0x44, task);
            if (NcFinitePos(p)) { *out = p; return true; }
        }
    }
    // Path 3: entity+0x100 -> E; transform hierarchy walk.
    mach_vm_address_t t = Read<mach_vm_address_t>(e + 0x100, task);
    if (t > 0x1000000) {
        Vector3 p = get_position_by_transform(t, task);
        if (NcFinitePos(p)) { *out = p; return true; }
    }
    return false;
}

static Vector3 NcPos(mach_vm_address_t e, task_t task) {
    // Axiom's entity-root world position first. The dwy-part walk below is a
    // child reference and stays only as a fallback if all three paths fail.
    Vector3 ax;
    if (NcPosAxiom(e, task, &ax)) return ax;

    NcPartSlot *slot = &g_partCache[(e >> 4) % NC_PART_SLOTS];

    // Which part carries the body root does not change while a player is
    // alive - only the transform's position does. Caching the pointer skips
    // the parts-list walk, four reads, on every frame of every player. The
    // class check stays: an address can be recycled by a different object.
    static struct { mach_vm_address_t ent; mach_vm_address_t part; } pcache[NC_PART_SLOTS];
    mach_vm_address_t part = 0;
    for (int i = 0; i < NC_PART_SLOTS; i++) {
        if (pcache[i].ent != e || pcache[i].part < 0x1000000) continue;
        if (Read<mach_vm_address_t>(pcache[i].part, task) != g_ncDwyKlass) continue;
        part = pcache[i].part;
        break;
    }
    if (part > 0x1000000) {
        Vector3 p = NcTryPart(part, task);
        if (NcFinitePos(p)) return p;
    }

    mach_vm_address_t arr = 0;
    int cnt = 0;
    if (!NcReadParts(e, task, &arr, &cnt)) return {0, 0, 0};
    if (slot->ent == e && slot->idx >= 0 && slot->idx < cnt) {
        mach_vm_address_t cp = Read<mach_vm_address_t>(arr + 0x20 + (mach_vm_address_t)slot->idx * 8u, task);
        if (cp > 0x1000000) {
            Vector3 p = NcTryPart(cp, task);
            if (NcFinitePos(p)) return p;
        }
    }
    static mach_vm_address_t parts[64];
    if (!ReadBuf(arr + 0x20, parts, (size_t)cnt * 8u, task)) return {0, 0, 0};
    // body root by klass first (dwy, +0x28 only) — mirrors the reference;
    // any readable transform only as fallback.
    if (g_ncDwyKlass > 0x1000000) {
        for (int i = 0; i < cnt; i++) {
            if (parts[i] < 0x1000000) continue;
            if (Read<mach_vm_address_t>(parts[i], task) != g_ncDwyKlass) continue;
            mach_vm_address_t t = Read<mach_vm_address_t>(parts[i] + 0x28, task);
            if (t < 0x1000000) continue;
            Vector3 p = get_position_by_transform(t, task);
            if (NcFinitePos(p)) {
                slot->ent = e; slot->idx = i;
                pcache[(e >> 4) % NC_PART_SLOTS].ent = e;
                pcache[(e >> 4) % NC_PART_SLOTS].part = parts[i];
                return p;
            }
        }
    }
    for (int i = 0; i < cnt; i++) {
        if (parts[i] < 0x1000000) continue;
        Vector3 p = NcTryPart(parts[i], task);
        if (NcFinitePos(p)) { slot->ent = e; slot->idx = i; return p; }
    }
    return {0, 0, 0};
}

// ---- Per-frame entity cache: boxes + aim read once ----
// The box loop and the aim scan ask the same four things about every player
// (owner, side, hp, position). Reading them twice doubles that slice of the
// frame for nothing - the values cannot change mid-frame. One fill per
// player per draw tick, shared by both loops; the epoch rolls in
// update_data_pass next to g_entFrame.
struct NcEC { mach_vm_address_t ent; uint64_t frame; uint8_t owner; uint8_t side; int hp; Vector3 pos; };
static NcEC g_ec[NC_MAX_ENT];
static uint64_t g_ecFrame = 0;
static inline void NcEntCacheBegin(void) { g_ecFrame++; }
static const NcEC *NcEntCached(mach_vm_address_t e, task_t task) {
    if (e < 0x1000000) return NULL;
    NcEC *s = &g_ec[(e >> 4) % NC_MAX_ENT];
    if (s->ent != e || s->frame != g_ecFrame) {
        s->ent = e;
        s->frame = g_ecFrame;
        s->owner = NcOwner(e, task);
        s->side = NcSide(e, task);
        s->hp = NcHp(e, task);
        s->pos = NcPos(e, task);
    }
    return s;
}

// ---- Weapon (1.0.0) --------------------------------------------------------
// WeaponId is an opaque byte struct; the readable names live in enum mnw
// (dump.cs TypeDefIndex 33791). The table below is that enum verbatim, so an
// unknown id is a chain failure, never a missing name.
static const struct { uint8_t id; const unsigned char *bytes; size_t len; } kWpnIcons[] = {
    { 11, __g22, sizeof(__g22) },
    { 12, __usp, sizeof(__usp) },
    { 13, __p350, sizeof(__p350) },
    { 15, __desert_eagle, sizeof(__desert_eagle) },
    { 18, __berettas, sizeof(__berettas) },
    { 32, __ump45, sizeof(__ump45) },
    { 33, __uzi, sizeof(__uzi) },
    { 34, __mp7, sizeof(__mp7) },
    { 35, __p90, sizeof(__p90) },
    { 36, __mp5, sizeof(__mp5) },
    { 42, __val, sizeof(__val) },
    { 43, __m4, sizeof(__m4) },
    { 45, __akr12, sizeof(__akr12) },
    { 46, __m4, sizeof(__m4) },
    { 47, __m16, sizeof(__m16) },
    { 48, __famas, sizeof(__famas) },
    { 49, __fnfal, sizeof(__fnfal) },
    { 51, __awm, sizeof(__awm) },
    { 52, __m40, sizeof(__m40) },
    { 53, __m110, sizeof(__m110) },
    { 54, __mallard, sizeof(__mallard) },
    { 62, __sm1014, sizeof(__sm1014) },
    { 63, __fabm, sizeof(__fabm) },
    { 64, __m60, sizeof(__m60) },
    { 65, __spas, sizeof(__spas) },
    { 70, __kabar, sizeof(__kabar) },
    { 71, __m9bayonet, sizeof(__m9bayonet) },
    { 72, __karambit, sizeof(__karambit) },
    { 73, __jkommando, sizeof(__jkommando) },
    { 75, __butterfly, sizeof(__butterfly) },
    { 77, __flipknife, sizeof(__flipknife) },
    { 78, __kunai, sizeof(__kunai) },
    { 79, __scorpion, sizeof(__scorpion) },
    { 80, __tanto, sizeof(__tanto) },
    { 81, __kukri, sizeof(__kukri) },
    { 82, __stiletto, sizeof(__stiletto) },
    { 85, __mantis, sizeof(__mantis) },
    { 86, __fang, sizeof(__fang) },
    { 88, __sting, sizeof(__sting) },
    { 91, __he, sizeof(__he) },
    { 92, __smoke, sizeof(__smoke) },
    { 93, __flash, sizeof(__flash) },
    { 94, __molotov, sizeof(__molotov) },
    { 95, __thermite, sizeof(__thermite) },
    { 100, __bomb, sizeof(__bomb) },
    { 76, __dual_daggers, sizeof(__dual_daggers) },
};

// Weapon icon for a WeaponId, or nil when the id has no artwork.
//
// Decoded once per id and kept: the PNG bytes are already in the binary, and
// decoding the same icon for every player every frame would be the most
// expensive thing in the draw pass. The cache is a plain static dictionary -
// it is only ever touched from the main thread.
static UIImage *NcWeaponIcon(uint8_t id) {
    static NSMutableDictionary *cache = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = [NSMutableDictionary new]; });

    NSNumber *key = @(id);
    UIImage *img = cache[key];
    if (img) return img;

    const unsigned char *bytes = NULL;
    size_t len = 0;
    for (size_t i = 0; i < sizeof(kWpnIcons) / sizeof(kWpnIcons[0]); i++) {
        if (kWpnIcons[i].id != id) continue;
        bytes = kWpnIcons[i].bytes;
        len = kWpnIcons[i].len;
        break;
    }
    if (!bytes || len == 0) return nil;   // not cached: asked again next frame

    NSData *data = [NSData dataWithBytes:bytes length:len];
    img = data ? [UIImage imageWithData:data] : nil;
    if (img) cache[key] = img;
    return img;
}

static NSString *NcWeaponName(uint8_t id) {
    switch (id) {
        case 11: return @"G22";
        case 12: return @"USP";
        case 13: return @"P350";
        case 15: return @"Deagle";
        case 16: return @"TEC-9";
        case 17: return @"Five-SeveN";
        case 18: return @"Dual Berettas";
        case 19: return @"Watergun";
        case 32: return @"UMP45";
        case 33: return @"Uzi";
        case 34: return @"MP7";
        case 35: return @"P90";
        case 36: return @"MP5";
        case 37: return @"MAC-10";
        case 42: return @"AS VAL";
        case 43: return @"M4A1";
        case 44: return @"AK-47";
        case 45: return @"AKR12";
        case 46: return @"M4";
        case 47: return @"M16";
        case 48: return @"Famas";
        case 49: return @"FN FAL";
        case 51: return @"AWM";
        case 52: return @"M40";
        case 53: return @"M110";
        case 54: return @"Mallard";
        case 62: return @"SM1014";
        case 63: return @"FabM";
        case 64: return @"M60";
        case 65: return @"SPAS-12";
        case 66: return @"Scifi Railgun";
        case 68: return @"Scifi Shotgun";
        case 69: return @"Scifi P90";
        case 70: return @"Knife";
        case 71: return @"Bayonet";
        case 72: return @"Karambit";
        case 73: return @"Kommando";
        case 74: return @"Rose Hands";
        case 75: return @"Butterfly";
        case 76: return @"Survivor Hands";
        case 77: return @"Flip Knife";
        case 78: return @"Kunai";
        case 79: return @"Scorpion";
        case 80: return @"Tanto";
        case 81: return @"Dagger";
        case 82: return @"Kukri";
        case 83: return @"Stiletto";
        case 84: return @"Candy Cane";
        case 85: return @"Mantis";
        case 86: return @"Fang";
        case 88: return @"Sting";
        case 89: return @"Hands";
        case 91: return @"HE Grenade";
        case 92: return @"Smoke";
        case 93: return @"Flash";
        case 94: return @"Molotov";
        case 95: return @"Incendiary";
        case 96: return @"Rose Grenade";
        case 97: return @"Event Molotov";
        case 99: return @"Snowball";
        case 100: return @"BOMB";
        case 101: return @"Defuser";
        case 102: return @"Defuse Kit";
        case 110: return @"Vest";
        case 111: return @"Vest + Helmet";
        default: return nil;
    }
}

// Only the part pointer is cached, never the weapon id: players swap weapons
// mid-round, and a sticky id would freeze the label on the first gun seen.
struct NcKpeSlot { mach_vm_address_t ent; mach_vm_address_t kpe; };
static NcKpeSlot g_ncKpe[NC_MAX_ENT];

// kpe -> WeaponContext.ActiveWeapon -> gjw.WeaponId.Raw. 0 when the part is
// missing or holds nothing usable.
static uint8_t NcWeaponFromKpe(mach_vm_address_t kpe, task_t task) {
    mach_vm_address_t active =
        Read<mach_vm_address_t>(kpe + NC_KPE_WCTX + NC_WCTX_ACTIVE, task);
    if (active < 0x1000000) return 0;
    uint8_t id = Read<uint8_t>(active + NC_GJW_WEAPONID, task);
    return NcWeaponName(id) ? id : 0;
}

// The weaponry part normally sits in the player part list next to the body
// root; the component registry is the fallback for when it is not there.
// A miss is not cached either - the part spawns a frame or two after the
// entity, so giving up would blank that player for the whole match.
static mach_vm_address_t NcResolveKpe(mach_vm_address_t e, task_t task) {
    if (g_ncKpeKlass < 0x1000000) return 0;
    NcKpeSlot *slot = &g_ncKpe[(e >> 4) % NC_MAX_ENT];
    if (slot->ent == e && slot->kpe > 0x1000000) {
        if (Read<mach_vm_address_t>(slot->kpe, task) == g_ncKpeKlass) return slot->kpe;
    }

    mach_vm_address_t found = 0;
    mach_vm_address_t arr = 0;
    int cnt = 0;
    if (NcReadParts(e, task, &arr, &cnt)) {
        for (int i = 0; i < cnt; i++) {
            mach_vm_address_t p =
                Read<mach_vm_address_t>(arr + NC_ARR_DATA + (mach_vm_address_t)i * 8u, task);
            if (p < 0x1000000) continue;
            if (Read<mach_vm_address_t>(p, task) != g_ncKpeKlass) continue;
            found = p;
            break;
        }
    }
    if (!found) {
        mach_vm_address_t sty = Read<mach_vm_address_t>(e + NC_E_STY, task);
        for (int pass = 0; pass < 2 && !found; pass++) {
            if (sty < 0x1000000) break;
            mach_vm_address_t comps =
                Read<mach_vm_address_t>(sty + (pass ? NC_STY_COMP2 : NC_STY_COMP), task);
            if (comps < 0x1000000) continue;
            int n = (int)Read<uint32_t>(comps + 0x18, task); // array length
            if (n <= 0 || n > 128) continue;
            for (int i = 0; i < n; i++) {
                mach_vm_address_t c =
                    Read<mach_vm_address_t>(comps + NC_ARR_DATA + (mach_vm_address_t)i * 8u, task);
                if (c < 0x1000000) continue;
                if (Read<mach_vm_address_t>(c, task) != g_ncKpeKlass) continue;
                found = c;
                break;
            }
        }
    }
    if (!found) return 0;
    slot->ent = e;
    slot->kpe = found;
    return found;
}

static uint8_t NcWeaponId(mach_vm_address_t e, task_t task) {
    mach_vm_address_t kpe = NcResolveKpe(e, task);
    if (kpe < 0x1000000) return 0;
    return NcWeaponFromKpe(kpe, task);
}

// ---- Skeleton (1.0.0) -----------------------------------------------------
// HumanBodyBones values we draw (dump.cs TypeDefIndex 21911). Slots 0-17 are
// Axiom's 18; shoulders (11/12) ride along as slots 18-19 for the LEOLITE
// arm chain Neck -> Shoulder -> UpperArm.
enum {
    NC_BB_HIPS = 0, NC_BB_LUPPERLEG = 1, NC_BB_RUPPERLEG = 2,
    NC_BB_LLOWERLEG = 3, NC_BB_RLOWERLEG = 4, NC_BB_LFOOT = 5,
    NC_BB_RFOOT = 6, NC_BB_SPINE = 7, NC_BB_CHEST = 8, NC_BB_NECK = 9,
    NC_BB_HEAD = 10,
    NC_BB_LSHOULDER = 11, NC_BB_RSHOULDER = 12,
    NC_BB_LUPPERARM = 13, NC_BB_RUPPERARM = 14, NC_BB_LLOWERARM = 15,
    NC_BB_RLOWERARM = 16, NC_BB_LHAND = 17, NC_BB_RHAND = 18,
    NC_BB_UPPERCHEST = 54,
    NC_BB_SLOTS = 128
};

// The bones we resolve, in dictionary-read order. Slots 0-17 are Axiom's 18
// verbatim (dword_1000B7C44); slots 18-19 are the shoulders, like LEOLITE:
// the arm chain runs Neck -> Shoulder -> UpperArm, and the shoulder joint is
// what makes the arm start at the right place instead of cutting across
// the torso from the chest.
static const int NC_BB_WANTED[] = {
    NC_BB_HEAD,        // 10
    NC_BB_NECK,        //  9
    NC_BB_SPINE,       //  7
    NC_BB_CHEST,       //  8
    NC_BB_UPPERCHEST,  // 54
    NC_BB_LUPPERARM,   // 13
    NC_BB_LLOWERARM,   // 15
    NC_BB_LHAND,       // 17
    NC_BB_RUPPERARM,   // 14
    NC_BB_RLOWERARM,   // 16
    NC_BB_RHAND,       // 18
    NC_BB_HIPS,        //  0
    NC_BB_LUPPERLEG,   //  1
    NC_BB_LLOWERLEG,   //  3
    NC_BB_LFOOT,       //  5
    NC_BB_RUPPERLEG,   //  2
    NC_BB_RLOWERLEG,   //  4
    NC_BB_RFOOT,       //  6
    NC_BB_LSHOULDER,   // 11
    NC_BB_RSHOULDER    // 12
};
#define NC_BB_NWANTED (int)(sizeof(NC_BB_WANTED) / sizeof(NC_BB_WANTED[0]))

// Axiom's pair table verbatim (dword_1000B7CAC, sub_10001F698): 17 pairs as
// SLOT indices, same order as NC_BB_WANTED / dword_1000B7C44. Used only by
// NcRepairSkeleton as the refinement list - the draw list is the LEOLITE
// chains in NcSkeletonLinks. Arms hang off the NECK (slots 1-5,
// 1-8), not the chest.
static const int NC_AX_PAIRS[][2] = {
    {0,1}, {1,4}, {4,3}, {3,2}, {2,11},
    {1,5}, {5,6}, {6,7},
    {1,8}, {8,9}, {9,10},
    {11,12}, {12,13}, {13,14},
    {11,15}, {15,16}, {16,17}
};
#define NC_AX_NPAIRS 17

struct NcSkeleton {
    mach_vm_address_t ent;      // owner entity
    mach_vm_address_t part;     // bqw render part
    uint64_t updatedMs;
    int live;                   // bones resolved on the last update
    Vector3 pos[NC_BB_SLOTS];   // world space, only for resolved bones
    uint8_t has[NC_BB_SLOTS];
    // Bone Transform pointers by the same slot index. Lets the aim re-read
    // ONE bone fresh every frame (a hier-cached transform walk, ~3 reads -
    // the old BipedMap direct read) instead of steering by a position that
    // can sit up to NC_SKEL_INTERVAL_MS stale and jumps on every refresh.
    mach_vm_address_t tf[NC_BB_SLOTS];
    // Dictionary identity the cached tf[] was walked from. Transform pointers
    // are stable while the table itself is untouched, so entries are only
    // re-walked on change (same cache Axiom keeps).
    mach_vm_address_t boneM, boneEntries;
    int boneCount;
};
static void NcPublishMask(const NcSkeleton *sk) {
    uint32_t mask = 0;
    for (int b = 0; b < 32; b++) {
        if (sk->has[b]) mask |= (1u << b);
    }
    g_skelMask = mask;
}

static NcSkeleton g_ncSkel[NC_MAX_ENT];
// Отдельный кэш от g_ncKpe: иначе решатели оружия и костей затирают слот
// друг другу и оба ходят по дереву каждый кадр.
static NcKpeSlot g_ncBqw[NC_MAX_ENT];

static mach_vm_address_t NcResolveBqw(mach_vm_address_t e, task_t task) {
    if (g_ncBqwKlass < 0x1000000) return 0;
    NcKpeSlot *slot = &g_ncBqw[(e >> 4) % NC_MAX_ENT];
    if (slot->ent == e && slot->kpe > 0x1000000) {
        if (Read<mach_vm_address_t>(slot->kpe, task) == g_ncBqwKlass) return slot->kpe;
    }
    mach_vm_address_t found = 0;
    mach_vm_address_t arr = 0;
    int cnt = 0;
    if (NcReadParts(e, task, &arr, &cnt)) {
        for (int i = 0; i < cnt; i++) {
            mach_vm_address_t p =
                Read<mach_vm_address_t>(arr + NC_ARR_DATA + (mach_vm_address_t)i * 8u, task);
            if (p < 0x1000000) continue;
            if (Read<mach_vm_address_t>(p, task) != g_ncBqwKlass) continue;
            found = p;
            break;
        }
    }
    if (!found) {
        // bqw может быть не part'ом, а компонентом в реестре sty.
        mach_vm_address_t sty = Read<mach_vm_address_t>(e + NC_E_STY, task);
        for (int pass = 0; pass < 2 && !found && sty > 0x1000000; pass++) {
            mach_vm_address_t comps =
                Read<mach_vm_address_t>(sty + (pass ? NC_STY_COMP2 : NC_STY_COMP), task);
            if (comps < 0x1000000) continue;
            int n = (int)Read<uint32_t>(comps + 0x18, task);
            if (n <= 0 || n > 128) continue;
            for (int i = 0; i < n; i++) {
                mach_vm_address_t c =
                    Read<mach_vm_address_t>(comps + NC_ARR_DATA + (mach_vm_address_t)i * 8u, task);
                if (c < 0x1000000) continue;
                if (Read<mach_vm_address_t>(c, task) != g_ncBqwKlass) continue;
                found = c;
                break;
            }
        }
    }
    if (!found) return 0;
    slot->ent = e;
    slot->kpe = found;
    return found;
}

// The bones out of the dictionary, one Transform per wanted bone, indexed the
// same as NC_BB_WANTED. Layout is the working reference's: BonesDictionary+0x10
// is a Dictionary`2 and the bones live in `entries`, not in the parallel
// keys/values arrays - Mono does not keep those populated. Entries are walked
// across the whole capacity rather than just `count`; free slots carry a
// negative hashCode and are skipped, same as the reference does.
struct NcBoneEntry {
    int32_t hashCode;
    int32_t next;
    int32_t key;
    int32_t pad;
    mach_vm_address_t value;
};
static_assert(sizeof(NcBoneEntry) == NC_ENT_STRIDE, "entry stride must match");

// Head height for the box, without resolving the skeleton.
//
// The full path walks the part list, the bones dictionary and then reads every
// bone's matrix - a lot of work for a single number. A box needs only "how far
// above the body root the top of the head is", so this takes the dictionary in
// one ReadBuf, picks the head entry and resolves that one transform, which the
// per-frame hierarchy cache then makes cheap.
//
// Returns false when the bone cannot be resolved, and the caller keeps its
// standing-height fallback.
static bool NcHeadHeight(mach_vm_address_t e, task_t task, Vector3 pos, float *outUp) {
    // How far the crown sits above the body root changes slowly - crouching,
    // jumping - so it is worth reusing for a moment. Re-reading it every frame
    // for every player is ten syscalls each to produce a number that has not
    // moved.
    static struct { mach_vm_address_t ent; float up; uint64_t ms; } cache[NC_MAX_ENT];
    uint64_t now = NcNowMs();
    for (int i = 0; i < NC_MAX_ENT; i++) {
        if (cache[i].ent == e && cache[i].up > 0.0f && now - cache[i].ms < 100u) {
            *outUp = cache[i].up;
            return true;
        }
    }
    int slot = (int)((e >> 4) % NC_MAX_ENT);

    mach_vm_address_t bqw = NcResolveBqw(e, task);
    if (bqw < 0x1000000) return false;
    mach_vm_address_t bindings = Read<mach_vm_address_t>(bqw + NC_BQW_BINDINGS, task);
    if (bindings < 0x1000000) return false;
    mach_vm_address_t dict = Read<mach_vm_address_t>(bindings + NC_CB_BONES, task);
    if (dict < 0x1000000) return false;
    mach_vm_address_t m = Read<mach_vm_address_t>(dict + 0x10, task);
    if (m < 0x1000000) return false;
    mach_vm_address_t entries = Read<mach_vm_address_t>(m + NC_DICT_ENTRIES, task);
    if (entries < 0x1000000) return false;
    int count = Read<int>(m + NC_DICT_COUNT, task);
    int cap = Read<int>(entries + 0x18, task);
    if (count <= 0 || count > 128) return false;
    if (cap < count || cap > 4096) return false;

    // One ReadBuf for the whole entries array instead of one read per slot.
    static NcBoneEntry ents[128];
    int want = cap < 128 ? cap : 128;
    if (!ReadBuf(entries + 0x20, ents, (size_t)want * sizeof(NcBoneEntry), task)) return false;
    for (int i = 0; i < want; i++) {
        if (ents[i].hashCode < 0) continue;        // free slot
        if (ents[i].key != NC_BB_HEAD) continue;
        if (ents[i].value < 0x1000000) continue;
        // Same stale-entry guard as the full walk: the value must be a
        // Transform, not a recycled object.
        if (!NcKlassNameIs(NcKlassOf(ents[i].value, task), "Transform", task)) continue;
        Vector3 p = get_position_by_transform(ents[i].value, task);
        if (!NcFinitePos(p)) return false;
        float up = (p.y - pos.y) + 0.22f;          // +0.22 to the crown
        if (!isfinite(up) || up < 0.3f || up > 3.0f) return false;
        cache[slot].ent = e;
        cache[slot].up = up;
        cache[slot].ms = now;
        *outUp = up;
        return true;
    }
    return false;
}

static bool NcReadBoneTransforms(mach_vm_address_t dict, task_t task,
                                 mach_vm_address_t *tfOut, int *nOut) {
    mach_vm_address_t m = Read<mach_vm_address_t>(dict + 0x10, task);
    if (m < 0x1000000) return false;
    mach_vm_address_t entries = Read<mach_vm_address_t>(m + NC_DICT_ENTRIES, task);
    if (entries < 0x1000000) return false;
    int count = Read<int>(m + NC_DICT_COUNT, task);
    int cap = Read<int>(entries + 0x18, task);
    // Sanity is count in range and the entries array long enough to hold it -
    // the same two checks the working reference makes. Nothing else: +0x2C is
    // the dictionary's version counter, not the free-list count, and validating
    // it here rejected every dictionary whose version had moved past count.
    if (count <= 0 || count > 128) return false;
    if (cap < count || cap > 4096) return false;

    // One bulk read for the whole entries array, not one syscall per slot.
    // The old per-entry loop cost up to `cap` syscalls per skeleton resolve,
    // and a resolve runs twice a frame (boxes + aim) - that was the ESP/aim
    // stutter. Same 128 clamp NcHeadHeight already uses: real bone dicts hold
    // 18 bones in a small-capacity table. Halve on short reads like the
    // matrix bulk path does.
    int want = cap < 128 ? cap : 128;
    // 128 entries x 24 bytes - stack is fine, and this runs on one thread now.
    NcBoneEntry buf[128];
    bool got = false;
    while (want > 4) {
        if (ReadBuf(entries + 0x20, buf, (size_t)want * sizeof(NcBoneEntry), task)) {
            got = true;
            break;
        }
        want /= 2;
    }
    if (!got) return false;

    // The dictionary can change under the bulk read (an Add rehashes the
    // table). Axiom reads count before AND after and requires them equal -
    // a torn table maps keys to the wrong Transforms.
    if (Read<int>(m + NC_DICT_COUNT, task) != count) return false;

    int n = 0;
    for (int i = 0; i < want; i++) {
        if (buf[i].hashCode < 0) continue;                // free slot
        if (buf[i].next < -1) continue;
        if (buf[i].value < 0x1000000 || (buf[i].value & 7) != 0) continue;
        for (int k = 0; k < NC_BB_NWANTED; k++) {
            if (buf[i].key != NC_BB_WANTED[k]) continue;
            // A stale entry can point at a recycled object that is not a
            // Transform at all - walking it as one lands a plausible-looking
            // bone off the body. Axiom checks the value's class name.
            if (!NcKlassNameIs(NcKlassOf(buf[i].value, task), "Transform", task)) continue;
            tfOut[k] = buf[i].value;
            n++;
            break;
        }
    }
    *nOut = n;
    return true;
}

// Model-root world position from the HIPS (pelvis) bone Transform. The skeleton
// resolves bones through the bqw render part's bone dictionary; HIPS is the root
// of the visible model, so its world X/Z is exactly where the box must stand.
// The entity-part / synced-position readers (NcPosAxiom, dwy) return a reference
// point offset from this visual root by a fixed world vector - that delta is what
// made the box slide off the model when the camera turned. The Transform pointer
// is cached (stable while the bone table is untouched, same cache the skeleton
// keeps) and walked fresh every frame, so the box tracks motion without the
// skeleton's refresh throttle.
static mach_vm_address_t NcHipsTf(mach_vm_address_t e, task_t task) {
    static struct { mach_vm_address_t ent; mach_vm_address_t tf; } hc[NC_MAX_ENT];
    int slot = (int)((e >> 4) % NC_MAX_ENT);
    if (hc[slot].ent == e && hc[slot].tf > 0x1000000) {
        if (NcKlassNameIs(NcKlassOf(hc[slot].tf, task), "Transform", task))
            return hc[slot].tf;
        hc[slot].tf = 0;
    }
    mach_vm_address_t bqw = NcResolveBqw(e, task);
    if (bqw < 0x1000000) return 0;
    mach_vm_address_t bindings = Read<mach_vm_address_t>(bqw + NC_BQW_BINDINGS, task);
    if (bindings < 0x1000000) return 0;
    mach_vm_address_t dict = Read<mach_vm_address_t>(bindings + NC_CB_BONES, task);
    if (dict < 0x1000000) return 0;
    mach_vm_address_t tf = 0;
    int n = 0;
    mach_vm_address_t tfs[NC_BB_NWANTED];
    if (NcReadBoneTransforms(dict, task, tfs, &n)) {
        for (int k = 0; k < NC_BB_NWANTED; k++) {
            if (NC_BB_WANTED[k] == NC_BB_HIPS && tfs[k] > 0x1000000) { tf = tfs[k]; break; }
        }
    }
    hc[slot].ent = e;
    hc[slot].tf = tf;
    return tf;
}


// World position of node `index` in an already-read TransformAccessHierarchy.
// Same accumulation get_position_by_transform does per bone, but the matrix
// array is pulled in one ReadBuf instead of re-walking the parent chain with
// two reads per level (~15-20 syscalls per bone, ~400 per player per frame).
#define NC_MAT_NODES 256
#define NC_SKEL_INTERVAL_MS 70

// Where the chain died, for the watermark: 1 no render part, 2 no bindings,
// 3 no dictionary, 4 bone array/node index unusable, 5 no hierarchy,
// Which position path won: 1 = grouped bulk reads, 0 = per-bone walk, -1 =
// untried. Remembered for the session so the loser is never re-probed.
static volatile int g_skelPath = -1;
// Bone-pose refreshes left for this frame, reset once per frame in update_data.
static volatile int NcSkelFrameBudget = 0;

static TMatrix g_skelMats[NC_MAT_NODES];
static int     g_skelParents[NC_MAT_NODES];

static Vector3 NcSkelWorld(int index, int n, bool *okOut) {
    // Slot validation is shared (TMatrixSane in unity.h): Axiom's
    // sub_10001FEEC. A slot the game is rewriting mid-frame fails the
    // quaternion norm check, and the bone is dropped for this update
    // instead of drawn from half-old data.
    if (okOut) *okOut = false;
    if (index < 0 || index >= n) return Vector3{0, 0, 0};
    if (!TMatrixSane(g_skelMats[index])) return Vector3{0, 0, 0};
    const Vector4 &p0 = g_skelMats[index].position;
    Vector3 r = {p0.x, p0.y, p0.z};
    int i = g_skelParents[index];
    // The walk stays inside the nodes actually read (n): parent indices can
    // sit ABOVE the highest bone index (attachments, weapon), and stepping
    // there would accumulate whatever the shared buffers still hold from the
    // previous group - a plausible-looking but wrong position.
    for (int guard = 0; i >= 0 && i < n && guard < 64; guard++) {
        if (!TMatrixSane(g_skelMats[i])) return Vector3{0, 0, 0};
        const TMatrix &m = g_skelMats[i];
        Vector4 rot = m.rotation;
        Vector3 scale = {r.x * m.scale.x, r.y * m.scale.y, r.z * m.scale.z};
        Vector3 p = {m.position.x, m.position.y, m.position.z};
        r.x = p.x + scale.x + (scale.x * ((rot.y * rot.y * -2.0f) - (rot.z * rot.z * 2.0f)))
             + (scale.y * ((rot.w * rot.z * -2.0f) - (rot.y * rot.x * -2.0f)))
             + (scale.z * ((rot.z * rot.x * 2.0f) - (rot.w * rot.y * -2.0f)));
        r.y = p.y + scale.y + (scale.x * ((rot.x * rot.y * 2.0f) - (rot.w * rot.z * -2.0f)))
             + (scale.y * ((rot.z * rot.z * -2.0f) - (rot.x * rot.x * 2.0f)))
             + (scale.z * ((rot.w * rot.x * -2.0f) - (rot.z * rot.y * -2.0f)));
        r.z = p.z + scale.z + (scale.x * ((rot.w * rot.y * -2.0f) - (rot.x * rot.z * -2.0f)))
             + (scale.y * ((rot.z * rot.y * 2.0f) - (rot.x * rot.x * -2.0f)))
             + (scale.z * ((rot.x * rot.x * 2.0f) - (rot.y * rot.y * 2.0f)));
        i = g_skelParents[i];
    }
    // Only a walk that reached the world root (-1) is a true world position.
    // A chain stopped by the read range (i >= n) or the guard is offset by the
    // missing ancestors - drop it rather than draw a plausible-but-wrong bone.
    if (okOut) *okOut = (i < 0);
    return r;
}

// Bones of one character are not all in one hierarchy - the torso and the arms
// routinely live in separate ones - so the matrices are pulled once per
// distinct hierarchy rather than once per player or once per bone. That is the
// whole difference between ~2 reads per hierarchy and ~15 reads per bone.
#define NC_SKEL_GROUPS 8
static bool NcSkeletonBulk(NcSkeleton *sk, task_t task,
                           mach_vm_address_t *hier, const int *nodeIdx,
                           Vector3 root) {
    mach_vm_address_t groups[NC_SKEL_GROUPS];
    int ng = 0;
    for (int k = 0; k < NC_BB_NWANTED; k++) {
        if (nodeIdx[k] < 0 || hier[k] < 0x1000000) continue;
        bool seen = false;
        for (int gi = 0; gi < ng; gi++) {
            if (groups[gi] == hier[k]) { seen = true; break; }
        }
        if (!seen) {
            if (ng >= NC_SKEL_GROUPS) return false;
            groups[ng++] = hier[k];
        }
    }
    if (ng == 0) return false;

    memset(sk->has, 0, sizeof(sk->has));
    int live = 0;
    for (int gi = 0; gi < ng; gi++) {
        int maxIdx = -1;
        for (int k = 0; k < NC_BB_NWANTED; k++) {
            if (nodeIdx[k] > maxIdx && hier[k] == groups[gi]) maxIdx = nodeIdx[k];
        }
        if (maxIdx < 0) continue;

        mach_vm_address_t list = Read<mach_vm_address_t>(groups[gi] + 0x18, task);
        mach_vm_address_t pars = Read<mach_vm_address_t>(groups[gi] + 0x20, task);
        if (list < 0x1000000 || pars < 0x1000000) continue;

        // Unity sizes both arrays to the real transform count and ReadBuf
        // demands the whole request back, so read up to the highest index we
        // need and halve on failure rather than asking for a fixed 256 nodes
        // and reading past the end of a ~40 node array every single frame.
        // Read enough nodes to cover the FULL parent chain, not just the bones.
        // The skeleton root / player root sit ABOVE the highest bone index, so a
        // read capped at maxIdx+1 truncates the walk before the world root (-1)
        // and lands every bone offset by the missing root transform. That is a
        // UNIFORM world offset: link lengths stay intact, so NcRepairSkeleton
        // (which only refines links > 1.4 m) cannot see it, and the whole skeleton
        // slides off the model on camera rotation. Extend nRead to the highest
        // parent index the chains actually reach, then re-read, until every chain
        // terminates at -1 inside the range. Axiom reads the whole hierarchy array.
        int nRead = maxIdx + 1;
        bool got = false;
        for (int ext = 0; ext < 12; ext++) {
            // The buffers are shared across groups and players: without this, an
            // index the walk never overwrites keeps the previous group's matrix
            // and parent, and a chain stepping there silently goes wrong.
            memset(g_skelMats, 0, sizeof(g_skelMats));
            memset(g_skelParents, 0xFF, sizeof(g_skelParents));
            int nr = nRead;
            bool m = false, p = false;
            for (int attempt = 0; attempt < 6 && nr > 4; attempt++) {
                m = ReadBuf(list, g_skelMats, (size_t)nr * sizeof(TMatrix), task);
                p = ReadBuf(pars, g_skelParents, (size_t)nr * sizeof(int), task);
                if (m && p) break;
                nr /= 2;
            }
            if (!m || !p || nr <= maxIdx) { got = false; break; }
            nRead = nr;
            got = true;
            // Highest parent index any bone chain steps to beyond the read range.
            int need = -1;
            for (int k = 0; k < NC_BB_NWANTED; k++) {
                if (hier[k] != groups[gi] || nodeIdx[k] < 0) continue;
                int i = nodeIdx[k];
                for (int guard = 0; i >= 0 && guard < 64; guard++) {
                    if (i >= nRead) { if (i > need) need = i; break; }
                    i = g_skelParents[i];
                }
            }
            if (need < nRead) break;          // every chain reaches -1 in range
            nRead = need + 1;
            if (nRead > NC_MAT_NODES) nRead = NC_MAT_NODES;
        }
        if (!got || nRead <= maxIdx) continue;

        for (int k = 0; k < NC_BB_NWANTED; k++) {
            if (hier[k] != groups[gi] || nodeIdx[k] < 0 || nodeIdx[k] >= nRead) continue;
            int id = NC_BB_WANTED[k];
            if (sk->has[id]) continue;
            bool ok = false;
            Vector3 p = NcSkelWorld(nodeIdx[k], nRead, &ok);
            if (!ok) continue;
            if (!NcFinitePos(p)) continue;
            if (root.x != 0 || root.y != 0 || root.z != 0) {
                float dx = p.x - root.x, dy = p.y - root.y, dz = p.z - root.z;
                if (dx*dx + dy*dy + dz*dz > 16.0f) continue;
            }
            sk->pos[id] = p;
            sk->has[id] = 1;
            live++;
        }
    }
    sk->live = live;
    return live >= 4;
}

// Resolve and cache this player's world bone positions.
//
// Two paths, and the winner is remembered for the session (g_skelPath) so the
// loser is never re-probed: grouped bulk reads per hierarchy, or the per-bone
// walk the boxes use. The feet position comes from the caller because the ESP
// loop has already resolved it this frame - recomputing it here was a whole
// extra transform walk per player per update.
static void NcRepairSkeleton(NcSkeleton *sk, task_t task, Vector3 root);
static int NcAxiomValidate(NcSkeleton *sk, Vector3 root);
static NcSkeleton *NcSkeletonFor(mach_vm_address_t e, task_t task, uint64_t nowMs,
                                 Vector3 feet) {
    if (g_ncBqwKlass < 0x1000000) return NULL;
    NcSkeleton *sk = &g_ncSkel[(e >> 4) % NC_MAX_ENT];
    if (sk->ent != e) {
        memset(sk, 0, sizeof(*sk));
        sk->ent = e;
    }
    if (sk->live && nowMs - sk->updatedMs < NC_SKEL_INTERVAL_MS) return sk;
    // Per-frame budget. Bone poses refresh on a timer, not every frame, so
    // without a cap a full lobby lands all of its refreshes on the same frame
    // and that frame runs hundreds of reads deep. Two players per frame is
    // still far more often than the interval allows.
    if (NcSkelFrameBudget <= 0) return sk;
    NcSkelFrameBudget--;

    sk->part = NcResolveBqw(e, task);
    sk->updatedMs = nowMs;
    sk->live = 0;
    if (sk->part < 0x1000000) return sk;

    mach_vm_address_t bindings = Read<mach_vm_address_t>(sk->part + NC_BQW_BINDINGS, task);
    if (bindings < 0x1000000) return sk;
    mach_vm_address_t dict = Read<mach_vm_address_t>(bindings + NC_CB_BONES, task);
    if (dict < 0x1000000) return sk;

    static mach_vm_address_t boneTfs[NC_BB_NWANTED];
    for (int k = 0; k < NC_BB_NWANTED; k++) boneTfs[k] = 0;
    int n = 0;
    // Fast path: same dictionary table, same entries array, same count as
    // the last walk - the Transform pointers cannot have moved. Skips the
    // entries bulk read and the per-bone class checks on every refresh.
    {
        mach_vm_address_t m = Read<mach_vm_address_t>(dict + 0x10, task);
        mach_vm_address_t entries = m > 0x1000000
            ? Read<mach_vm_address_t>(m + NC_DICT_ENTRIES, task) : 0;
        int count = m > 0x1000000 ? Read<int>(m + NC_DICT_COUNT, task) : 0;
        if (m > 0x1000000 && m == sk->boneM && entries == sk->boneEntries &&
            count == sk->boneCount && sk->live > 0) {
            for (int k = 0; k < NC_BB_NWANTED; k++) {
                boneTfs[k] = sk->tf[NC_BB_WANTED[k]];
                if (boneTfs[k] > 0x1000000) n++;
            }
        } else if (NcReadBoneTransforms(dict, task, boneTfs, &n) && n > 0) {
            sk->boneM = m;
            sk->boneEntries = entries;
            sk->boneCount = count;
        } else {
            sk->boneM = sk->boneEntries = 0;
            sk->boneCount = 0;
            return sk;
        }
    }
    if (n < 4) return sk;
    // Remember the Transform pointers by bone slot: the aim re-reads the
    // locked bone through them every frame without touching the dictionary.
    for (int k = 0; k < NC_BB_NWANTED; k++) {
        int id = NC_BB_WANTED[k];
        if (id >= 0 && id < NC_BB_SLOTS) sk->tf[id] = boneTfs[k];
    }

    Vector3 root = feet;
    if (!NcFinitePos(root)) root = Vector3{0, 0, 0};

    static mach_vm_address_t hier[NC_BB_NWANTED];
    static int nodeIdx[NC_BB_NWANTED];
    for (int k = 0; k < NC_BB_NWANTED; k++) { nodeIdx[k] = -1; hier[k] = 0; }
    for (int k = 0; k < NC_BB_NWANTED; k++) {
        mach_vm_address_t tf = boneTfs[k];
        if (tf < 0x1000000) continue;
        mach_vm_address_t transObj = Read<mach_vm_address_t>(tf + 0x10, task);
        if (transObj < 0x1000000) continue;
        int index = Read<int>(transObj + 0x30, task);
        if (index < 0 || index >= NC_MAT_NODES) continue;
        mach_vm_address_t h = Read<mach_vm_address_t>(transObj + 0x28, task);
        if (h < 0x1000000) continue;
        nodeIdx[k] = index;
        hier[k] = h;
    }

    if (g_skelPath != 0 && NcSkeletonBulk(sk, task, hier, nodeIdx, root)) {
        g_skelPath = 1;
        // Bulk is fast but approximate at the edges: violators get exactly
        // recomputed, then the Axiom bounds decide what survives. If too
        // little survives, fall through to the exact per-bone walk.
        NcRepairSkeleton(sk, task, root);
        if (sk->live >= 4) {
            NcPublishMask(sk);
            return sk;
        }
    }

    // ---- slow path: per-bone, the same walk the boxes use ----
    memset(sk->has, 0, sizeof(sk->has));
    int live = 0;
    for (int k = 0; k < NC_BB_NWANTED; k++) {
        mach_vm_address_t tf = boneTfs[k];
        if (tf < 0x1000000) continue;
        Vector3 p = get_position_by_transform(tf, task);
        if (!NcFinitePos(p)) continue;
        if (root.x != 0 || root.y != 0 || root.z != 0) {
            float dx = p.x - root.x, dy = p.y - root.y, dz = p.z - root.z;
            if (dx*dx + dy*dy + dz*dz > 16.0f) continue;
        }
        int id = NC_BB_WANTED[k];
        if (sk->has[id]) continue;
        sk->pos[id] = p;
        sk->has[id] = 1;
        live++;
    }
    sk->live = live;
    NcAxiomValidate(sk, root);
    g_skelPath = 0;
    NcPublishMask(sk);
    return sk;
}

// Forward declarations: the aimbot pass is written next to the snapshot walk,
// but the helpers it uses are defined further down.
struct NcSkeleton;
static const mach_vm_address_t *NcEntList(void);
static uint8_t NcOwner(mach_vm_address_t e, task_t task);
static uint8_t NcSide(mach_vm_address_t e, task_t task);
static int      NcHp(mach_vm_address_t e, task_t task);
static Vector3  NcPos(mach_vm_address_t e, task_t task);
static bool     NcHeadHeight(mach_vm_address_t e, task_t task, Vector3 pos, float *outUp);
static NcSkeleton *NcSkeletonFor(mach_vm_address_t e, task_t task, uint64_t nowMs,
                                 Vector3 feet);
static bool NcVisCheck(Vector3 eye, Vector3 bone);

// The locked bone, re-read FRESH every frame through its cached Transform
// (a hier-cached walk, ~3 reads - the old BipedMap direct read). Steering by
// the skeleton-cache position instead means steering by a point up to
// NC_SKEL_INTERVAL_MS old that jumps on every refresh: with instant
// smoothing that jump lands whole and reads as aim stutter. Falls back to
// the cached point when the Transform is not usable.
static Vector3 NcFreshBone(mach_vm_address_t e, int boneId, Vector3 feet,
                           task_t task, Vector3 fallback) {
    if (boneId < 0 || boneId >= NC_BB_SLOTS) return fallback;
    NcSkeleton *sk = &g_ncSkel[(e >> 4) % NC_MAX_ENT];
    if (sk->ent != e || !sk->live) return fallback;
    mach_vm_address_t tf = sk->tf[boneId];
    if (tf < 0x1000000) return fallback;
    Vector3 p = get_position_by_transform(tf, task);
    if (!NcFinitePos(p)) return fallback;
    float dx = p.x - feet.x, dy = p.y - feet.y, dz = p.z - feet.z;
    if (dx*dx + dy*dy + dz*dz > 16.0f) return fallback;   // not this player
    return p;
}

// The locked target's aim bone, for the ring drawn on it. Purely a readout -
// it says which point the aimbot picked, and works whether or not the write
// itself takes effect.
static Vector3  g_ncAimRing = {0, 0, 0};
static bool     g_ncAimRingValid = false;
static uint64_t g_ncAimRingMs = 0;   // when the ring was last published (ms)
// Published by the aim pass, read by the ring draw right below it (same
// thread). The lock + the 250 ms hold are what keep it from blinking on a
// transient miss.
// g_ncAimRingMs lets a transient miss hold the last ring instead of hiding it.
static pthread_mutex_t g_ncAimRingLock = PTHREAD_MUTEX_INITIALIZER;

// ---- 1.0.0 aim rig --------------------------------------------------------
//
// The remaster moved the aim out of the AimController the old chain wrote to
// and into two components hanging off the player's own component registry.
// This is the chain the working reference walks every frame (Axiom
// sub_100021984 builds it, sub_10002607C resolves the transforms), and every
// name in it is a real class in dump.cs 1.0.0 - which is why each step is
// matched by class NAME and not by a guessed offset:
//
//   jug  +0x20              -> sty    component registry (dump.cs:1354458)
//   sty  +0x10 / +0x38      -> dtq[]  the registered components
//   component +0x18         -> ofl    the net object it belongs to. It has to
//                                    be this same jug: two players in one round
//                                    carry components of the same two classes,
//                                    and picking the other one's would aim us
//                                    at a stranger's weapon pivot.
//   class "ppk" (1321467)   -> the aim component
//   class "whq" (1321671)   -> the weapon-aim component
//   ppk  +0x30              -> iep, the AimConfiguration (1321603)
//   ppk  +0x38              -> lht, two Quaternions (1311350)
//   whq  +0x48 / +0x50      -> Transform, the pitch and yaw pivots
//
// WHAT IS WRITTEN, AND WHY THIS ADDRESS: a Quaternion - 16 bytes - into the
// rotation slot of those two pivots' own TMatrix, which is the same slot the
// current angle is read back from. Nothing is guessed here; it is the native
// transform walk the file already does for the bones, one level up:
//
//   m_CachedPtr = *(transform + 0x10)
//   hierarchy   = *(native + 0x28)
//   index       =  *(int  *)(native + 0x30)
//   matrices    = *(hierarchy + 0x18)
//   quaternion  =  matrices + 48 * index + 0x10      <- read and written
//
// whq+0x50 (native index 0, the parent of the pair) takes the YAW quaternion
// and whq+0x48 (index 1, its child) takes the PITCH one: a plain yaw/pitch
// gimbal, split the same way the reference splits it.
//
// The previous version of this file had no such chain. It scanned the camera
// controller for any four floats that happened to be a unit quaternion and
// wrote over the first match, which is why the aim did nothing: the field it
// found was not what the game reads the view direction from, so the write was
// accepted and ignored.
#define NC_AIM_COMP_OWNER 0x18   // component -> ofl, the net object it belongs to
#define NC_AIM_PPK_CFG    0x30   // ppk -> iep (AimConfiguration)
#define NC_AIM_PPK_LHT    0x38   // ppk -> lht
#define NC_AIM_WHQ_PITCH  0x48   // whq -> Transform, takes the pitch quaternion
#define NC_AIM_WHQ_YAW    0x50   // whq -> Transform, takes the yaw quaternion
#define NC_AIM_CFG_MINX   0x18   // AimConfiguration.MinimumX
#define NC_AIM_CFG_MAXX   0x1C   // AimConfiguration.MaximumX
#define NC_TM_STRIDE      48
#define NC_TM_QUAT        0x10   // rotation slot inside a 48-byte TMatrix

struct NcAimRig {
    mach_vm_address_t jug;
    mach_vm_address_t ppk;        // kept so the chain can be re-validated, not
    mach_vm_address_t whq;        // just re-resolved on a timer
    mach_vm_address_t ppkKlass;   // klass pointers are stable for the session:
    mach_vm_address_t whqKlass;   // a re-validation is a pointer compare,
    mach_vm_address_t lht;        // identity token: the rig is re-resolved when
    mach_vm_address_t pitchAddr;  // this changes, so a respawn or a round switch
    mach_vm_address_t yawAddr;    // cannot leave us writing into a dead object
    mach_vm_address_t pitchTf;    // managed pivots; the world pos of the pitch
    mach_vm_address_t yawTf;      // child is the true eye (rotation centre),
                                  // so the aim origin needs no height guess
    float minX, maxX;
    bool ok;
};

static NcAimRig g_ncAim;
static uint64_t  g_ncAimMs = 0;
#define NC_AIM_RIG_MS 250u
// How much worse than the best candidate the previous target may be and still
// be kept. 1.0 would be a hard lock and 1.3 is enough slack that a player who
// is plainly closer wins on the same frame.
#define NC_AIM_KEEP_RATIO 1.3f

static mach_vm_address_t NcNatQuatAddr(mach_vm_address_t tf, task_t task) {
    if (tf < 0x1000000) return 0;
    mach_vm_address_t nat = Read<mach_vm_address_t>(tf + 0x10, task);   // m_CachedPtr
    if (nat < 0x1000000) return 0;
    mach_vm_address_t hier = Read<mach_vm_address_t>(nat + 0x28, task);
    if (hier < 0x1000000) return 0;
    int index = Read<int>(nat + 0x30, task);
    if (index < 0 || index >= NC_MAT_NODES) return 0;
    mach_vm_address_t mats = Read<mach_vm_address_t>(hier + 0x18, task);
    if (mats < 0x1000000) return 0;
    return mats + (mach_vm_address_t)NC_TM_STRIDE * (mach_vm_address_t)index + NC_TM_QUAT;
}

// Both components in one walk of each array, with an early-out the moment
// both are found. A resolve is the most expensive thing the aim does (every
// element costs an owner read, a klass read and a name compare), so it must
// never scan further than it has to - and the old `if (*ppkOut) continue`
// skipped the whq check once ppk was found, so a ppk sitting before whq in
// the array meant whq was never found at all.
static void NcFindBothComponents(mach_vm_address_t sty, mach_vm_address_t owner,
                                 task_t task, mach_vm_address_t *ppkOut,
                                 mach_vm_address_t *whqOut) {
    *ppkOut = 0;
    *whqOut = 0;
    if (sty < 0x1000000) return;
    for (int pass = 0; pass < 2; pass++) {
        mach_vm_address_t comps =
            Read<mach_vm_address_t>(sty + (pass ? NC_STY_COMP2 : NC_STY_COMP), task);
        if (comps < 0x1000000) continue;
        int n = (int)Read<uint32_t>(comps + NC_ARR_LEN, task);
        if (n <= 0 || n > 256) continue;
        for (int i = 0; i < n; i++) {
            if (*ppkOut && *whqOut) return;
            mach_vm_address_t c = Read<mach_vm_address_t>(
                comps + NC_ARR_DATA + (mach_vm_address_t)i * 8u, task);
            if (c < 0x1000000) continue;
            if (Read<mach_vm_address_t>(c + NC_AIM_COMP_OWNER, task) != owner) continue;
            mach_vm_address_t k = NcKlassOf(c, task);
            if (!*whqOut && NcKlassNameIs(k, "whq", task)) {
                *whqOut = c;
                continue;
            }
            if (!*ppkOut && NcKlassNameIs(k, "ppk", task)) *ppkOut = c;
        }
        if (*ppkOut && *whqOut) return;
    }
}

// Quaternion -> pitch and yaw in degrees, the same conversion the reference
// applies to the value it reads back out of the same slots. Returns false when
// the 16 bytes are not a rotation at all - reading a TMatrix that the game has
// just rebuilt gives a quaternion mid-write, and turning that into an angle
// would step the aim to a random direction.
//
// One of the two outputs is always ~0 for the axis Quaternions these slots
// hold: the pitch pivot stores (sin(p/2), 0, 0, cos(p/2)), whose yaw comes out
// as atan2(0, cos p). Nothing here treats that as an error - only the axis it
// carries is asked for.
static bool NcQuatAngles(mach_vm_address_t addr, task_t task, float *pitch, float *yaw) {
    float q[4];
    if (addr < 0x1000000) return false;
    if (!ReadBuf(addr, q, sizeof(q), task)) return false;
    for (int i = 0; i < 4; i++) if (!isfinite(q[i]) || fabsf(q[i]) > 1.001f) return false;

    float n = q[0]*q[0] + q[1]*q[1] + q[2]*q[2] + q[3]*q[3];
    if (n < 0.95f || n > 1.05f) return false;

    float sp = 2.0f * ((q[3]*q[0]) - (q[1]*q[2])) / n;
    if (sp >  1.0f) sp =  1.0f;
    if (sp < -1.0f) sp = -1.0f;
    float cy = 2.0f * ((q[0]*q[2]) + (q[3]*q[1])) / n;
    float cx = 1.0f - 2.0f * ((q[0]*q[0]) + (q[1]*q[1])) / n;

    *pitch = asinf(sp) * 57.2957795f;
    *yaw   = atan2f(cy, cx) * 57.2957795f;
    if (!isfinite(*pitch) || !isfinite(*yaw)) return false;
    if (fabsf(*pitch) > 180.0f || fabsf(*yaw) > 180.0f) return false;
    return true;
}

static bool NcResolveAimRig(mach_vm_address_t jug, task_t task) {
    g_ncAim = NcAimRig{};
    g_ncAimMs = NcNowMs();
    if (jug < 0x1000000) return false;

    mach_vm_address_t sty = Read<mach_vm_address_t>(jug + NC_E_STY, task);
    if (!NcKlassNameIs(NcKlassOf(sty, task), "sty", task)) {
        g_ncAimStage = NC_AIM_NOSTY;
        return false;
    }

    mach_vm_address_t ppk = 0, whq = 0;
    NcFindBothComponents(sty, jug, task, &ppk, &whq);
    if (!ppk) { g_ncAimStage = NC_AIM_NOPPK; return false; }
    if (!whq) { g_ncAimStage = NC_AIM_NOWHQ; return false; }

    mach_vm_address_t lht = Read<mach_vm_address_t>(ppk + NC_AIM_PPK_LHT, task);
    if (!NcKlassNameIs(NcKlassOf(lht, task), "lht", task)) {
        g_ncAimStage = NC_AIM_NOLHT;
        return false;
    }

    mach_vm_address_t pitchTf =
        Read<mach_vm_address_t>(whq + NC_AIM_WHQ_PITCH, task);
    mach_vm_address_t yawTf =
        Read<mach_vm_address_t>(whq + NC_AIM_WHQ_YAW, task);
    mach_vm_address_t pitchAddr = NcNatQuatAddr(pitchTf, task);
    mach_vm_address_t yawAddr = NcNatQuatAddr(yawTf, task);
    // The two pivots must resolve to different quaternion slots. The reference
    // asserts this before it will write at all; if they ever landed on one
    // slot the two writes would fight and the pitch would simply be lost.
    if (!pitchAddr || !yawAddr || pitchAddr == yawAddr) {
        g_ncAimStage = NC_AIM_NOTF;
        g_ncAimAddrPitch = (uint64_t)pitchAddr;
        g_ncAimAddrYaw   = (uint64_t)yawAddr;
        return false;
    }

    // MinimumX/MaximumX are the pitch clamp the game itself applies. They are
    // used rather than a hardcoded +-89 so the aim cannot be pushed through the
    // wall the same way the player's own view would be. Anything unreadable
    // leaves the +-89 the reference falls back to.
    float minX = -89.0f, maxX = 89.0f;
    mach_vm_address_t cfg = Read<mach_vm_address_t>(ppk + NC_AIM_PPK_CFG, task);
    if (NcKlassNameIs(NcKlassOf(cfg, task), "AimConfiguration", task)) {
        float lo = Read<float>(cfg + NC_AIM_CFG_MINX, task);
        float hi = Read<float>(cfg + NC_AIM_CFG_MAXX, task);
        if (isfinite(lo) && isfinite(hi) && lo >= -89.0f && hi <= 89.0f && lo < hi) {
            minX = lo;
            maxX = hi;
        }
    }

    g_ncAim.jug       = jug;
    g_ncAim.ppk       = ppk;
    g_ncAim.whq       = whq;
    g_ncAim.ppkKlass  = NcKlassOf(ppk, task);
    g_ncAim.whqKlass  = NcKlassOf(whq, task);
    g_ncAim.lht       = lht;
    // See aimbot_swap_pivot: which Transform takes which axis is not decidable
    // from the dump, and the two are only distinguishable on a device.
    // The pivot Transforms travel with the same swap: pitchTf stays the one
    // whose slot takes pitch, so the eye below reads the right origin.
    g_ncAim.pitchAddr = aimbot_swap_pivot ? yawAddr : pitchAddr;
    g_ncAim.yawAddr   = aimbot_swap_pivot ? pitchAddr : yawAddr;
    g_ncAim.pitchTf   = aimbot_swap_pivot ? yawTf : pitchTf;
    g_ncAim.yawTf     = aimbot_swap_pivot ? pitchTf : yawTf;
    g_ncAim.minX      = minX;
    g_ncAim.maxX      = maxX;
    g_ncAim.ok        = true;
    g_ncAimStage = NC_AIM_OK;
    g_ncAimAddrPitch = (uint64_t)pitchAddr;
    g_ncAimAddrYaw   = (uint64_t)yawAddr;
    return true;
}

// Re-walks the chain from the cached components and checks the two addresses
// still come out where they did. The cached pair is at most one resolve-tick
// old, and Unity rebuilds a Transform's native handle when the object is
// re-parented - so a slot that moved would otherwise be written blind. The
// reference re-derives the whole walk immediately before every write, twice,
// and drops the write if any link moved; this is the same check, folded into
// the one pass that runs before the write.
static bool NcAimStillValid(task_t task) {
    if (!g_ncAim.ok) return false;
    // Klass pointers first: two reads, no strings. A component the game
    // replaced fails here, before the address walk below spends nine reads
    // deriving slots from a dead object.
    if (NcKlassOf(g_ncAim.ppk, task) != g_ncAim.ppkKlass ||
        NcKlassOf(g_ncAim.whq, task) != g_ncAim.whqKlass) {
        g_ncAim.ok = false;
        return false;
    }
    if (Read<mach_vm_address_t>(g_ncAim.ppk + NC_AIM_PPK_LHT, task) != g_ncAim.lht) {
        g_ncAim.ok = false;
        return false;
    }
    mach_vm_address_t pitchTf =
        Read<mach_vm_address_t>(g_ncAim.whq + NC_AIM_WHQ_PITCH, task);
    mach_vm_address_t yawTf =
        Read<mach_vm_address_t>(g_ncAim.whq + NC_AIM_WHQ_YAW, task);
    if (aimbot_swap_pivot) { mach_vm_address_t t = pitchTf; pitchTf = yawTf; yawTf = t; }
    if (!pitchTf || !yawTf || pitchTf != g_ncAim.pitchTf || yawTf != g_ncAim.yawTf) {
        g_ncAim.ok = false;
        return false;
    }
    mach_vm_address_t pitchAddr = NcNatQuatAddr(pitchTf, task);
    mach_vm_address_t yawAddr = NcNatQuatAddr(yawTf, task);
    if (pitchAddr != g_ncAim.pitchAddr || yawAddr != g_ncAim.yawAddr ||
        pitchAddr == yawAddr) {
        g_ncAim.ok = false;
        return false;
    }
    return true;
}

// Read a slot straight back and compare it to what was just written, sign
// included. This is the only thing that separates "the address is wrong" from
// "the game overwrote it": both look identical from the outside, because the
// camera simply does not turn in either case.
static bool NcQuatWrote(mach_vm_address_t addr, const float *want, task_t task) {
    float got[4];
    if (!ReadBuf(addr, got, sizeof(got), task)) return false;
    for (int i = 0; i < 4; i++) {
        if (fabsf(got[i] - want[i]) > 0.001f) return false;
    }
    return true;
}

// One pass, per drawn frame, written the way the working reference does it
// (Axiom sub_10002082C -> sub_100028EC0 -> sub_100025768):
//
//   * resolves the rig once and caches it - the reference caches it too, and
//     re-walking two component arrays every frame costs more than the aim saves
//   * picks the aim bone out of the ones the menu has switched on, nearest to
//     the crosshair rather than by a fixed priority, so ticking Neck stops
//     dragging the view down onto the chest
//   * gates on the FOV CIRCLE, in the same pixels the circle is drawn in
//   * converts the chosen point to the pitch/yaw pair those two pivots hold,
//     eases towards it, and writes back two Quaternions
//
// The write target, the chain that reaches it and why it is not a guess are all
// in NcResolveAimRig above. Two things are worth stating plainly:
//
//   * the angles are read back out of the very slots they are written to, so a
//     rig that the game has torn down and rebuilt cannot be written into
//     blindly - NcQuatAngles rejects anything that is not a rotation.
//   * writes one Quaternion per pivot, and re-reads each slot before its own
//     write so a pivot the game moved under us is left alone.
static void NcAimbotPass(task_t task, const mach_vm_address_t *ents, int cnt,
                         uint8_t localOwner, SO2_Matrix viewMatrix,
                         CGFloat w, CGFloat h) {
    if (!aimbot_enabled) return;
    if (!localOwner) { g_ncAimStage = NC_AIM_NOOWNER; return; }
    if (!ents || cnt <= 0) return;

    // Our own entity: the one whose net object owns the aim components.
    // Only the feet are captured here. The eye comes after the rig resolve:
    // it is the pivots' own world position (the exact centre the written
    // angles rotate around), not a guessed height above the feet.
    mach_vm_address_t jug = 0;
    uint8_t myTeam = 0;
    bool haveMyTeam = false;
    Vector3 feetPos = {0, 0, 0};

    for (int i = 0; i < cnt; i++) {
        mach_vm_address_t e = ents[i];
        if (e < 0x1000000) continue;
        if (NcOwner(e, task) != localOwner) continue;
        jug = e;
        // Shared per-frame fill (the box loop already read this player).
        const NcEC *ec0 = NcEntCached(e, task);
        feetPos = ec0 ? ec0->pos : Vector3{0, 0, 0};
        haveMyTeam = true;
        myTeam = ec0 ? ec0->side : 0;
        // First match, like localSide and the own-weapon lookup. Taking the
        // last would let a duplicate OwnerId hand the aim a different jug than
        // the one the boxes and the team check are using.
        break;
    }
    if (!jug) { g_ncAimStage = NC_AIM_NOEYE; return; }

    uint64_t now = NcNowMs();
    // No timer re-resolve on the happy path. Re-walking two component arrays
    // (up to 256 owner+klass+name reads each) every 250 ms is what stuttered
    // the overlay with the aim on - the old overlay re-resolved its two
    // pointers every frame for two reads total. NcAimStillValid re-derives
    // the slot addresses before every write, so a moved rig fails there and
    // lands back here through !ok on the very next frame.
    //
    // Failures are still retried every frame for two seconds (spawn: whq only
    // registers once the player has a weapon), then on the normal timer.
    // lastFailMs is stamped on each failure, which is what makes those two
    // seconds per round rather than two seconds per process.
    static uint64_t lastFailMs = 0;
    if (g_ncAimReset) {          // the pivot swap changed under us
        g_ncAimReset = false;
        g_ncAim.ok = false;
        g_ncAimMs = 0;
        lastFailMs = 0;
    }
    bool fresh = (lastFailMs && (now - lastFailMs) < 2000u);
    bool stale = (!g_ncAim.ok && (now - g_ncAimMs) > NC_AIM_RIG_MS) ||
                 (g_ncAim.ok && g_ncAim.jug && g_ncAim.jug != jug);
    if ((!g_ncAim.ok && fresh) || stale) {
        if (!NcResolveAimRig(jug, task)) {
            lastFailMs = now;
            return;
        }
        lastFailMs = 0;
    }
    if (!g_ncAim.ok) return;

    // The eye is the pivots' own world position: the pitch child is the end
    // of the yaw->pitch gimbal, i.e. the exact centre the written angles
    // rotate around. The old crown guess (head bone + 0.22) sat above every
    // head-height target, so dy was always negative and the camera settled
    // low - atan(0.22 / dist), ~6 deg at 2 m. Fallbacks step down in
    // accuracy, never back to the crown: head bone at eye height (+0.10,
    // eyes sit ~0.12 below the crown), then feet + 1.60 m.
    Vector3 eye = get_position_by_transform(g_ncAim.pitchTf, task);
    if (!NcFinitePos(eye))
        eye = get_position_by_transform(g_ncAim.yawTf, task);
    if (!NcFinitePos(eye)) {
        float headUp = 0.0f;
        if (NcHeadHeight(jug, task, feetPos, &headUp)) {
            eye.x = feetPos.x; eye.y = feetPos.y + headUp - 0.12f; eye.z = feetPos.z;
        } else if (NcFinitePos(feetPos)) {
            eye.x = feetPos.x; eye.y = feetPos.y + 1.60f; eye.z = feetPos.z;
        }
    }
    if (!NcFinitePos(eye)) { g_ncAimStage = NC_AIM_NOEYE; return; }

    // Bones the menu has switched on, in the menu's own order. The mask is the
    // Head / Neck / Body grid; a mask with nothing in it is repaired to Head
    // here too, so the aim always has somewhere to go.
    //
    // "Body" is the menu's Body, which the menu notes is the old "Chest" -
    // Spine2, i.e. UpperChest. A model with no spine2 has no UpperChest bone
    // at all, and it is Chest that the skeleton walk re-attaches the neck and
    // the arms to on those, so Chest is the fallback rather than the primary.
    int boneMask = aimbot_bone_mask & AIM_BONE_ALL;
    if (!boneMask) boneMask = 1;
    static const int kMenuBones[AIM_BONE_MENU_COUNT] =
        {NC_BB_HEAD, NC_BB_NECK, NC_BB_UPPERCHEST};
    static const int kMenuBonesAlt[AIM_BONE_MENU_COUNT] = {0, 0, NC_BB_CHEST};

    const CGFloat cx = w * 0.5f, cy = h * 0.5f;
    // The gate follows the CIRCLE, not just the slider: unticking "Fov circle"
    // takes the restriction off as well as the drawing off. Keying off the
    // radius alone left the aim silently constrained by a circle that was no
    // longer on screen. NcFovRadius is the same value the circle is drawn with,
    // so the two can never disagree.
    const bool  useFov = aimbot_fov_visible;
    const float fovR = (float)NcFovRadius();
    const float fovR2 = fovR * fovR;



    // No sticky target. Holding one for 400 ms after it was picked meant the
    // aim kept tracking someone who had already walked out of the circle or
    // been overtaken by a closer player - the crosshair sat still on empty air
    // while the player was plainly asking to be aimed at the man in front of
    // them. Nearest-to-crosshair wins every frame instead; the smoothing is
    // what keeps that from twitching.

// The current angles are deliberately NOT read here. Reading them before the
    // target scan and writing after it left a window as long as the scan takes
    // - one skeleton resolve per player - and the drift gate in front of the
    // write compared the slot against that stale base, so a player moving the
    // mouse could push it past 8 degrees and the write would be dropped
    // entirely. That is the "aims every other frame" behaviour. They are read
    // further down, with nothing in between but arithmetic.
    g_ncAimWrote = -1;

    float bestScore = 1e30f;
    Vector3 target = {0, 0, 0};
    int targetId = -1;
    bool found = false;
    mach_vm_address_t bestEnt = 0;
    static mach_vm_address_t lastEnt = 0;
    float keepScore = -1.0f;
    Vector3 keepBone = {0, 0, 0};
    int keepId = -1;

    for (int i = 0; i < cnt; i++) {
        mach_vm_address_t e = ents[i];
        if (e < 0x1000000) continue;
        // Shared per-frame fill: the box loop already read this player, so
        // the aim scan reuses it instead of paying the syscalls twice.
        const NcEC *ec2 = NcEntCached(e, task);
        if (!ec2) continue;
        if (ec2->owner == localOwner) continue;
        if (aimbot_team_check && haveMyTeam && ec2->side == myTeam) continue;
        if (ec2->hp <= 0) continue;                        // dead

        Vector3 feet = ec2->pos;
        if (!NcFinitePos(feet) || (feet.x == 0 && feet.y == 0 && feet.z == 0)) continue;

        // Max distance: nearest to the crosshair still wins, but a roof
        // camper across the map never steals the aim through the circle.
        // 0 = off, the old FOV-only behaviour.
        float maxD = aimbot_max_dist;
        if (maxD > 0.5f) {
            float ex = feet.x - eye.x, ey = feet.y - eye.y, ez = feet.z - eye.z;
            if (ex*ex + ey*ey + ez*ez > maxD * maxD) continue;
        }

        NcSkeleton *sk = NcSkeletonFor(e, task, now, feet);
        if (!sk || sk->live < 4) continue;

        for (int b = 0; b < AIM_BONE_MENU_COUNT; b++) {
            if (!(boneMask & (1 << b))) continue;
            int id = kMenuBones[b];
            if (!sk->has[id] && kMenuBonesAlt[b]) id = kMenuBonesAlt[b];
            if (!sk->has[id]) continue;
            Vector3 bone = sk->pos[id];
            if (!NcFinitePos(bone)) continue;

            // The FOV circle is drawn in screen pixels around the middle of the
            // screen, so the gate has to be the same distance in the same
            // pixels. The old pass compared this radius - a pixel count - to an
            // angle in degrees, which no setting could ever satisfy: at the
            // default 180 px it demanded 180 degrees of arc.
            float score;
            if (useFov) {
                Vector3 scr = WorldToScreen(bone, viewMatrix, w, h);
                if (scr.z <= 0.01f) continue;          // behind the camera
                float ddx = scr.x - cx, ddy = scr.y - cy;
                float d2 = ddx * ddx + ddy * ddy;
                if (d2 > fovR2) continue;
                score = d2;
            } else {
                // No circle, so no circle gate: fall back to whoever is
                // closest, which is what the reference picks on by default.
                // Picking the first player in the list instead would aim at
                // whoever happened to spawn first.
                float bx = bone.x - eye.x, by = bone.y - eye.y, bz = bone.z - eye.z;
                score = bx * bx + by * by + bz * bz;
            }
            // Per-bone visibility, like the reference (ax_24F98): the head
            // can peek over a crate while the chest is hidden. Fail open
            // with no collider set, so an unproven scan never kills the aim.
            if (aimbot_visible_check && !NcVisCheck(eye, bone)) continue;
            if (score < bestScore) {
                bestScore = score;
                target = bone;
                targetId = id;
                bestEnt = e;
                found = true;
            }
            // The previous target is scored too, and taken afterwards if it is
            // still close to the best. Without this the aim flips between two
            // players standing near each other - whichever happens to be a
            // pixel nearer on a given frame - and the view swings to one side
            // and back every frame or two. A fixed time lock was worse: it kept
            // tracking someone who had already walked away. This compares the
            // two instead of the clock, so a genuinely closer player still wins
            // immediately while a tie does not twitch.
            if (e == lastEnt && (keepScore < 0.0f || score < keepScore)) {
                keepScore = score;
                keepBone  = bone;
                keepId    = id;
            }
            if (found && bestEnt == e) break;
        }
    }

    if (keepScore >= 0.0f && keepScore < bestScore * NC_AIM_KEEP_RATIO) {
        bestScore = keepScore;
        target = keepBone;
        targetId = keepId;
        bestEnt = lastEnt;
        found = true;
    }
    if (!found) {
        g_ncAimStage = NC_AIM_NOTARGET;
        lastEnt = 0;
        if (now - g_ncAimRingMs > 250u) {
            pthread_mutex_lock(&g_ncAimRingLock);
            g_ncAimRingValid = false;
            pthread_mutex_unlock(&g_ncAimRingLock);
        }
        return;
    }
    lastEnt = bestEnt;
    // Fresh bone, not the cache: re-read the locked bone through its cached
    // Transform every frame (a hier-cached walk, ~3 reads - the old overlay
    // read the bone fresh for the same reason). The skeleton-cache point can
    // sit up to NC_SKEL_INTERVAL_MS stale and jumps on every refresh, and no
    // amount of angle smoothing hides a point that teleports: easing the
    // point itself (the old 0.5/frame damping here) just turns the jump into
    // lag and kills the smooth-0 snap. Fall back to the cached point when
    // the Transform is not usable.
    {
        const NcEC *ecB = NcEntCached(bestEnt, task);
        Vector3 ff = ecB ? ecB->pos : Vector3{0, 0, 0};
        if (NcFinitePos(ff)) {
            target = NcFreshBone(bestEnt, targetId, ff, task, target);
        }
    }
    pthread_mutex_lock(&g_ncAimRingLock);
    g_ncAimRing = target;
    g_ncAimRingMs = now;
    g_ncAimRingValid = true;
    pthread_mutex_unlock(&g_ncAimRingLock);

    float dx = target.x - eye.x;
    float dy = target.y - eye.y;
    float dz = target.z - eye.z;
    float flat = sqrtf(dx * dx + dz * dz);
    // 0.1 m, the floor the reference uses. Below it the elevation is
    // meaningless - a target directly overhead gives atan2f(dy, ~0) = +-90 and
    // slams into the pitch clamp.
    if (!isfinite(flat) || flat < 0.1f) { return; }

    // Absolute world angles, which is what the two pivots are written with and
    // what they are read back as.
    //
    // This was briefly replaced with a correction that cancelled the rig
    // parent's world rotation out first, on the theory that a local slot read
    // in a rotated parent frame is what makes the aim sit off to one side.
    // It made things worse and was rolled back: cancelling the parent injects
    // whatever ROLL the parent carries, and the pair this rig is written as -
    // qYaw * qPitch, one axis each, no roll - cannot express it. The split then
    // leaves a permanent residual, which is the same sideward bias it was meant
    // to remove, plus a swing while the loop settles. Cancelling a parent
    // rotation needs the roll handled too, and that is not a change to make
    // blind against a device.
    //
    // Signs are the reference's (sub_100028EC0): the PITCH term is the negated
    // one, atan2f(dy, flat) * -57.296 - it is the term clamped against
    // MinimumX/MaximumX - and the YAW term is positive, atan2f(dx, dz) * 57.296.
    float wantPitch = atan2f(dy, flat) * -57.2957795f;
    float wantYaw   = atan2f(dx, dz) *   57.2957795f;
    // Device trim, 0 by default. Wired so a leftover bias of either sign can
    // be cancelled from the menu without a rebuild; the eye fix above should
    // leave it at 0.
    wantPitch += aimbot_pitch_offset;
    if (wantPitch < g_ncAim.minX) wantPitch = g_ncAim.minX;
    if (wantPitch > g_ncAim.maxX) wantPitch = g_ncAim.maxX;

    // Where the pivots are now, read with nothing between this and the write
    // except the arithmetic below. A pivot that will not read as a rotation
    // leaves the base unknown; the step is then zero and the pair above is
    // written outright, which is what instant smoothing does anyway. Assuming
    // zero instead would make the delta up to 180 degrees, which is what threw
    // the camera round.
    float curPitch = wantPitch, curYaw = wantYaw;
    // Each pivot holds ONE axis: the pitch slot is (x,0,0,w) so only its
    // pitch output is real, the yaw slot is (0,y,0,w) so only its yaw output
    // is. Mixing them up (yaw slot -> &curYaw as the pitch arg) pins curYaw
    // near 0 and every horizontal step becomes wantYaw-0: a permanent miss.
    float pitchWaste = 0.0f, yawWaste = 0.0f;
    bool okP = NcQuatAngles(g_ncAim.pitchAddr, task, &curPitch, &pitchWaste);
    bool okY = NcQuatAngles(g_ncAim.yawAddr, task, &yawWaste, &curYaw);
    if (!okP || !okY) {
        curPitch = wantPitch;
        curYaw   = wantYaw;
        g_ncAimStage = NC_AIM_BADREAD;
    }

    float dPitch = wantPitch - curPitch;
    float dYaw   = remainderf(wantYaw - curYaw, 360.0f);
    if (!isfinite(dPitch)) dPitch = 0.0f;
    if (!isfinite(dYaw))   dYaw = 0.0f;
    // The reference refuses anything past 100 degrees of pitch or 90 of yaw. It
    // returns, and returning is a frame where the aim does nothing at all - so
    // the step is clamped instead. Still far too big to be a real correction,
    // still small enough that a garbage read cannot sweep the camera.
    if (dPitch >  100.0f) dPitch =  100.0f;
    if (dPitch < -100.0f) dPitch = -100.0f;
    if (dYaw   >   90.0f) dYaw   =   90.0f;
    if (dYaw   <  -90.0f) dYaw   =  -90.0f;

    float angle = sqrtf(dPitch * dPitch + dYaw * dYaw);
    if (!isfinite(angle)) return;
    // Already on the point: the reference returns before writing when the
    // residual is this small, and the two Quaternions we would write are the
    // ones already in the slots. Nothing to do.
    if (angle <= 0.025f) return;

    {
        static uint64_t lastMs = 0;
        float dt = lastMs ? (float)(now - lastMs) / 1000.0f : 1.0f / 60.0f;
        lastMs = now;
        if (dt > 1.0f / 30.0f) dt = 1.0f / 30.0f;
        if (dt < 1.0f / 240.0f) dt = 1.0f / 240.0f;

        // Hard ceiling on how far the view may turn in one frame, applied
        // AFTER the smoothing and whatever the slider says. This is not the
        // smoothing: it is a limit that stands on its own, and it is what stops
        // a target appearing at the far side of the map from whipping the
        // camera round in a single frame. It also bounds what a stale or
        // wrong angle read can do - the delta off a bad base is up to 180
        // degrees, and capped it walks there instead of teleporting.
        const float kMaxDegPerSec = 720.0f;
        float maxStep = kMaxDegPerSec * dt;
        if (maxStep < 4.0f) maxStep = 4.0f;      // never a dead stop at 240 fps
        // Instant mode (smooth 0..1) snaps like the old overlay: no ceiling.
        if (aimbot_smooth > 1.0f && angle > maxStep) {
            float s = maxStep / angle;
            dPitch *= s;
            dYaw   *= s;
        }

        // The old overlay's smoothing, verbatim: a flat per-frame share.
        // 0..1 is instant, above that the bigger the slider the slower.
        // smooth=5 -> 0.28 of the way per frame, the feel the old build had.
        float sm = aimbot_smooth;
        if (sm < 0.0f)  sm = 0.0f;
        if (sm > 20.0f) sm = 20.0f;
        if (sm > 1.0f) {
            float k = 1.0f / (1.0f + sm * 0.5f);
            if (k < 0.03f) k = 0.03f;
            if (k > 1.0f)  k = 1.0f;
            dPitch *= k;
            dYaw   *= k;
        }
    }

    float newPitch = curPitch + dPitch;
    float newYaw   = remainderf(curYaw + dYaw, 360.0f);
    if (newPitch < g_ncAim.minX) newPitch = g_ncAim.minX;
    if (newPitch > g_ncAim.maxX) newPitch = g_ncAim.maxX;
    if (!isfinite(newPitch) || !isfinite(newYaw)) return;

    // The two pivots hold one axis each: the yaw parent takes a rotation about
    // Y, the pitch child one about X.
    //
    // Two separate 16-byte writes, NOT one 32-byte block. The slots sit at
    // matrices + 48*i + 0x10 for the pivots' own native indices, and nothing
    // says those indices are consecutive - if they are not, a 32-byte write
    // from the yaw slot runs straight through the next transform's matrix. The
    // reference writes them one at a time for the same reason.
    //
    // Each slot is re-read immediately before its own write and the write is
    // dropped if the game moved it: a TMatrix the game is rebuilding reads back
    // as something that is not a rotation, and that is the signal to stand
    // down rather than to write over it.
    float half = 0.008726646f;   // pi / 360, degrees -> half-angle radians
    float qsin = sinf(newPitch * half), qcos = cosf(newPitch * half);
    float ysin = sinf(newYaw   * half), ycos = cosf(newYaw   * half);
    float yawQ[4]   = { 0.0f, ysin, 0.0f, ycos };
    float pitchQ[4] = { qsin, 0.0f, 0.0f, qcos };
    for (int i = 0; i < 4; i++) {
        if (!isfinite(yawQ[i]) || !isfinite(pitchQ[i])) return;
    }

    // Keep each quaternion on the same side of the 4-sphere it already sits
    // on. q and -q are the same rotation, so this changes nothing about where
    // the pivot points - but a q -> -q flip between two frames is the one case
    // where "the angle barely moved" and "the representation turned inside
    // out" disagree, and the reference takes the short way round for that
    // reason.
    float live[4];
    if (ReadBuf(g_ncAim.pitchAddr, live, sizeof(live), task)) {
        float d = live[0]*pitchQ[0] + live[1]*pitchQ[1] +
                  live[2]*pitchQ[2] + live[3]*pitchQ[3];
        if (d < 0.0f) for (int i = 0; i < 4; i++) pitchQ[i] = -pitchQ[i];
    }
    if (ReadBuf(g_ncAim.yawAddr, live, sizeof(live), task)) {
        float d = live[0]*yawQ[0] + live[1]*yawQ[1] +
                  live[2]*yawQ[2] + live[3]*yawQ[3];
        if (d < 0.0f) for (int i = 0; i < 4; i++) yawQ[i] = -yawQ[i];
    }

    // Re-read each slot right before its own write and drop the write if the
    // game moved it: a TMatrix being rebuilt reads back as something that is
    // not a rotation, and that is the signal to stand down rather than to
    // write over it.
    // Re-read each slot right before its own write and drop the write if the
    // game moved it: a TMatrix being rebuilt reads back as something that is
    // not a rotation, and that is the signal to stand down rather than to
    // write over it.
    if (!NcAimStillValid(task)) {
        // The chain moved between the resolve and the write. Re-resolve and aim
        // wherever it went; if that fails too, the addresses we already hold
        // are only a frame or two old and are still worth writing to. Bailing
        // out here is another frame where the aim silently does nothing, and
        // this guard was making it do exactly that.
        mach_vm_address_t pAddr = g_ncAim.pitchAddr, yAddr = g_ncAim.yawAddr;
        mach_vm_address_t pTf = g_ncAim.pitchTf, yTf = g_ncAim.yawTf;
        float pMin = g_ncAim.minX, pMax = g_ncAim.maxX;
        if (!NcResolveAimRig(jug, task)) {
            g_ncAim.pitchAddr = pAddr;
            g_ncAim.yawAddr   = yAddr;
            g_ncAim.pitchTf   = pTf;
            g_ncAim.yawTf     = yTf;
            g_ncAim.minX      = pMin;
            g_ncAim.maxX      = pMax;
            g_ncAim.ok        = true;
        }
    }
    if (!g_ncAim.pitchAddr || !g_ncAim.yawAddr) return;
    // Three outcomes, and they are the three things that can be wrong:
    //   w=1  the write returned KERN_SUCCESS and our quaternion is in the
    //        slot afterwards -> it landed, the game moved it on. The address
    //        is right and the TARGET is wrong.
    //   w=0  the write succeeded but the slot reads back as something else ->
    //        the game rewrote it within the same frame. Same conclusion.
    //   w=2  the write itself failed -> the task port has no write right, or
    //        the page is not writable.
    g_ncAimWrote = 0;
    if (!WriteBuf(g_ncAim.pitchAddr, pitchQ, sizeof(pitchQ), task)) {
        g_ncAimWrote = 2;
    } else if (NcQuatWrote(g_ncAim.pitchAddr, pitchQ, task)) {
        g_ncAimWrote = 1;
    }
    if (!WriteBuf(g_ncAim.yawAddr, yawQ, sizeof(yawQ), task)) {
        if (g_ncAimWrote != 1) g_ncAimWrote = 2;
    } else if (NcQuatWrote(g_ncAim.yawAddr, yawQ, task)) {
        g_ncAimWrote = 1;
    }
    if (g_ncAimWrote == 1) g_ncAimStage = NC_AIM_WROTE;
}

// Draw segments, LEOLITE-style (dllmain.cpp DrawSkeleton): one chain per
// limb, consecutive AVAILABLE bones linked. A missing bone only breaks its
// own two links - the rest of the chain still draws around the gap, and the
// arm never draws twice (Neck -> UpperArm direct is only the fallback for a
// model without shoulder bones, never on top of Neck -> Shoulder -> UpperArm).
static int NcSkeletonLinks(const NcSkeleton *sk, int *from, int *to, int cap) {
    int n = 0;
    // Links consecutive present bones of one chain, skipping gaps.
    auto chain = [&](const int *ids, int m) {
        int prev = -1;
        for (int i = 0; i < m; i++) {
            int id = ids[i];
            if (id < 0 || id >= NC_BB_SLOTS || !sk->has[id]) continue;
            if (prev >= 0 && n < cap) {
                from[n] = prev;
                to[n] = id;
                n++;
            }
            prev = id;
        }
    };
    // Spine: Head - Neck - UpperChest - Chest - Spine - Hips. Models without
    // an UpperChest (or Chest) degrade to Neck - Chest - Hips, same as LEOLITE
    // drawing Spine1/Spine2 around whatever is present.
    static const int kSpine[] = {
        NC_BB_HEAD, NC_BB_NECK, NC_BB_UPPERCHEST,
        NC_BB_CHEST, NC_BB_SPINE, NC_BB_HIPS,
    };
    chain(kSpine, (int)(sizeof(kSpine) / sizeof(kSpine[0])));
    // Arms hang off the NECK, through the shoulder when the model has one.
    static const int kArmL[] = {
        NC_BB_NECK, NC_BB_LSHOULDER, NC_BB_LUPPERARM,
        NC_BB_LLOWERARM, NC_BB_LHAND,
    };
    chain(kArmL, (int)(sizeof(kArmL) / sizeof(kArmL[0])));
    static const int kArmR[] = {
        NC_BB_NECK, NC_BB_RSHOULDER, NC_BB_RUPPERARM,
        NC_BB_RLOWERARM, NC_BB_RHAND,
    };
    chain(kArmR, (int)(sizeof(kArmR) / sizeof(kArmR[0])));
    static const int kLegL[] = {
        NC_BB_HIPS, NC_BB_LUPPERLEG, NC_BB_LLOWERLEG, NC_BB_LFOOT,
    };
    chain(kLegL, (int)(sizeof(kLegL) / sizeof(kLegL[0])));
    static const int kLegR[] = {
        NC_BB_HIPS, NC_BB_RUPPERLEG, NC_BB_RLOWERLEG, NC_BB_RFOOT,
    };
    chain(kLegR, (int)(sizeof(kLegR) / sizeof(kLegR[0])));
    return n;
}

// Per-bone root bounds only, LEOLITE-style: a bone lives within 3 m of the
// root with rel.y in [-0.75, 3.0], otherwise that ONE bone is dropped. There
// is deliberately no pair-width kill and no whole-pose drop - a bad bone
// only ever removes its own two links from NcSkeletonLinks, never the rest
// of the skeleton (that all-or-nothing drop is what blinked whole poses).
static int NcAxiomValidate(NcSkeleton *sk, Vector3 root) {
    bool haveRoot = NcFinitePos(root);
    if (haveRoot) {
        for (int k = 0; k < NC_BB_NWANTED; k++) {
            int id = NC_BB_WANTED[k];
            if (!sk->has[id]) continue;
            float dx = sk->pos[id].x - root.x;
            float dy = sk->pos[id].y - root.y;
            float dz = sk->pos[id].z - root.z;
            if (!isfinite(dx + dy + dz) || dy > 3.0f || dy < -0.75f ||
                dx*dx + dy*dy + dz*dz > 9.0f) sk->has[id] = 0;
        }
    }
    int live = 0;
    for (int id = 0; id < NC_BB_SLOTS; id++) if (sk->has[id]) live++;
    sk->live = live;
    return live;
}

// Bulk positions are only as good as the parent walk behind them: node
// indices above the highest bone index in the group were never read, so a
// chain that reaches past them (deep chains first - hands and feet)
// accumulates into the wrong frame and lands plausible but wrong. Both ends
// of an over-wide pair are recomputed with the exact per-bone walk (which
// only reads nodes along its own chain and cannot run stale), then the
// Axiom bounds decide what survives. A hidden bone beats a wrong line.
static void NcRepairSkeleton(NcSkeleton *sk, task_t task, Vector3 root) {
    static const int kShLinks[][2] = {
        {NC_BB_NECK, NC_BB_LSHOULDER}, {NC_BB_LSHOULDER, NC_BB_LUPPERARM},
        {NC_BB_NECK, NC_BB_RSHOULDER}, {NC_BB_RSHOULDER, NC_BB_RUPPERARM},
    };
    auto refineOne = [&](int a, int b) {
        int ids[2] = {a, b};
        for (int k = 0; k < 2; k++) {
            mach_vm_address_t tf = sk->tf[ids[k]];
            if (tf < 0x1000000) continue;
            Vector3 p = get_position_by_transform(tf, task);
            if (!NcFinitePos(p)) continue;
            if (root.x != 0 || root.y != 0 || root.z != 0) {
                float ex = p.x - root.x, ey = p.y - root.y, ez = p.z - root.z;
                if (ex*ex + ey*ey + ez*ez > 16.0f) continue;
            }
            sk->pos[ids[k]] = p;
        }
    };
    auto linkBad = [&](int a, int b) {
        float dx = sk->pos[a].x - sk->pos[b].x;
        float dy = sk->pos[a].y - sk->pos[b].y;
        float dz = sk->pos[a].z - sk->pos[b].z;
        return dx*dx + dy*dy + dz*dz > 1.4f * 1.4f;
    };
    for (int round = 0; round < 2; round++) {
        bool anyBad = false;
        for (int i = 0; i < NC_AX_NPAIRS; i++) {
            int a = NC_BB_WANTED[NC_AX_PAIRS[i][0]];
            int b = NC_BB_WANTED[NC_AX_PAIRS[i][1]];
            if (!sk->has[a] || !sk->has[b] || !linkBad(a, b)) continue;
            anyBad = true;
            refineOne(a, b);
        }
        for (int i = 0; i < 4; i++) {
            int a = kShLinks[i][0], b = kShLinks[i][1];
            if (!sk->has[a] || !sk->has[b] || !linkBad(a, b)) continue;
            anyBad = true;
            refineOne(a, b);
            if (linkBad(a, b)) sk->has[b] = 0;   // shoulders are outside
            // Axiom's pairs, so a still-bad shoulder is dropped here.
        }
        if (!anyBad) break;
    }
    NcAxiomValidate(sk, root);
}

// Native Camera: view (64B) + projection (64B) at +0x70.
static bool NcSaneCam(const float v[16], const float p[16]) {
    for (int i = 0; i < 32; i++) {
        float f = (i < 16) ? v[i] : p[i - 16];
        if (!isfinite(f) || fabsf(f) > 1e5f) return false;
    }
    if (v[15] < 0.9f || v[15] > 1.1f) return false;
    if (p[0] < 0.1f || p[0] > 10.0f) return false;
    float r0 = v[0]*v[0] + v[4]*v[4] + v[8]*v[8];
    float r1 = v[1]*v[1] + v[5]*v[5] + v[9]*v[9];
    float r2 = v[2]*v[2] + v[6]*v[6] + v[10]*v[10];
    if (r0 < 0.25f || r0 > 4.0f || r1 < 0.25f || r1 > 4.0f || r2 < 0.25f || r2 > 4.0f) return false;
    return true;
}

// Rejects a matrix that cannot project: all finite, a non-trivial X row and a
// W row that carries something other than the trivial (0,0,0,1). A bare
// world-to-camera matrix has exactly that trivial W row, passes everything
// else, and projects every entity at a wildly wrong scale - which on screen
// is indistinguishable from a bad camera.
static bool NcMatSane(const SO2_Matrix &m) {
    const float *f = &m.m11;
    for (int i = 0; i < 16; i++) {
        if (!isfinite(f[i]) || fabsf(f[i]) > 1e5f) return false;
    }
    float xsum = fabsf(m.m11) + fabsf(m.m21) + fabsf(m.m31) + fabsf(m.m41);
    float wsum = fabsf(m.m14) + fabsf(m.m24) + fabsf(m.m34) + fabsf(m.m44);
    if (xsum <= 1e-4f || wsum <= 1e-4f) return false;
    return fabsf(m.m14) + fabsf(m.m24) + fabsf(m.m34) > 0.05f;
}

static bool NcReadCam(mach_vm_address_t cam, float v[16], float p[16], task_t task) {
    float buf[32];
    if (!ReadBuf(cam + 0x70, buf, sizeof(buf), task)) return false;
    memcpy(v, buf, 64);
    memcpy(p, buf + 16, 64);
    return NcSaneCam(v, p);
}

// C = P*V stored COLUMN-major, i.e. element (row r, col c) at flat c*4+r -
// exactly how Unity keeps a Matrix4x4 in memory and how Axiom 1.2.0 builds its
// viewMatrix (sub_100312878 -> the NEOR combine at 0x100312bc4).
//
// V and P arrive as the raw Unity buffers from native+0x70 / +0xB0, which are
// themselves column-major: arr[c*4+r] = M_math[r][c]. Axiom's combine is
//     C[i*4+j] = sum_k P[k*4+j] * V[i*4+k]
// which evaluates to C[i*4+j] = (P*V)_math[j][i] - column-major (P*V).
//
// WorldToScreen reads m11,m21,m31,m41 (flat 0,4,8,12) for clip row 0. With
// column-major storage those four ARE (P*V)[0][0..3], so the projection lands
// on the player. The previous formula C[r+4c]=sum P[r+4k]*V[k+4c] produced
// ROW-major (P*V); feeding that to the same WorldToScreen transposes the clip
// rows and displaces every box (the "left/up, phantom on walls" symptom).
static SO2_Matrix NcCombine(const float V[16], const float P[16]) {
    float C[16];
    for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++) {
        float s = 0.0f;
        for (int k = 0; k < 4; k++) s += P[k * 4 + j] * V[i * 4 + k];
        C[i * 4 + j] = s;
    }
    SO2_Matrix m;
    m.m11 = C[0];  m.m12 = C[1];  m.m13 = C[2];  m.m14 = C[3];
    m.m21 = C[4];  m.m22 = C[5];  m.m23 = C[6];  m.m24 = C[7];
    m.m31 = C[8];  m.m32 = C[9];  m.m33 = C[10]; m.m34 = C[11];
    m.m41 = C[12]; m.m42 = C[13]; m.m43 = C[14]; m.m44 = C[15];
    return m;
}

// Clip matrix for a native Camera, built the way Axiom 1.2.0 does it
// (sub_100312878): read the view matrix at native+0x70 and the projection at
// native+0xB0 (one 128-byte read covers both), validate them, and combine to
// column-major P*V on the CPU. Axiom never reads a precombined +0xF0 matrix;
// that slot is not a reliable worldToClip on 1.2.0, and trusting it is what
// left the boxes displaced. The CPU combine with the correct column-major
// layout projects onto the player at every pitch/yaw.
static bool NcCamMat(mach_vm_address_t cam, SO2_Matrix *out, task_t task) {
    // Axiom's stability guard (sub_1000D02E4): read the 128-byte V|P block
    // twice and accept it only when both reads are identical. A single read can
    // land mid-update while the game rewrites the view matrix during a turn,
    // yielding a torn V/P that projects every box off the model. Two identical
    // reads mean the matrix was stable across the sample.
    // The pair is retried (Axiom's ReadConsistentBlock does the same, up to 3
    // attempts): a torn sample during a fast turn must not cost the frame its
    // matrix and leave the previous one on screen - that shows up as boxes
    // lagging behind the model while the camera rotates.
    float b1[32], b2[32];
    bool stable = false;
    for (int attempt = 0; attempt < 3 && !stable; attempt++) {
        if (!ReadBuf(cam + 0x70, b1, sizeof(b1), task)) return false;
        if (!ReadBuf(cam + 0x70, b2, sizeof(b2), task)) return false;
        stable = (memcmp(b1, b2, sizeof(b1)) == 0);
    }
    if (!stable) return false;
    float V[16], P[16];
    memcpy(V, b1, 64);
    memcpy(P, b1 + 16, 64);
    if (!NcSaneCam(V, P)) return false;
    SO2_Matrix comb = NcCombine(V, P);
    if (!NcMatSane(comb)) return false;
    memcpy(g_ncCamV, V, 64);
    memcpy(g_ncCamP, P, 64);
    *out = comb;
    return true;
}



// Locked camera: cheap re-read + sanity every frame, full re-score rarely.
// Unlocked: walk-order cursor like the reference (first sane camera wins),
// at most 2 scored per frame, first at 0.3+ locks. A full pass with no lock
// cools down so a missing camera does not eat the frame budget.
// Managed Camera -> m_CachedPtr (+0x10) -> native Camera, with its matrices
// validated. Lives outside the scan fence because the static camera path is
// what still uses it.
static bool NcCamFromManaged(mach_vm_address_t managed, task_t task,
                            mach_vm_address_t *outNative) {
    mach_vm_address_t native = Read<mach_vm_address_t>(managed + 0x10, task);
    if (native < 0x1000000) return false;
    // Discovery accepts any native camera: the matrix is validated later by
    // NcCamMat/NcMatSane, and rejecting here (on version-dependent native
    // offsets) would leave the overlay without a camera at all.
    *outNative = native;
    return true;
}

static void NcCamTick(task_t task, CGFloat w, CGFloat h) {
    // Camera straight from the player loop, no candidate list involved. This is
    // what makes the overlay survive a map change: the list only ever filled up
    // and both acquisition paths then refused to look again, so a camera lost
    // mid-session was never recovered until the app was relaunched.
    if (!g_ncCamLocked && g_ncStaticCam > 0x1000000) {
        mach_vm_address_t native = Read<mach_vm_address_t>(g_ncStaticCam + 0x10, task);
        if (native > 0x1000000) {
            SO2_Matrix m;
            if (NcCamMat(native, &m, task)) {
                g_ncCamNative = native;
                g_ncVP = m;
                g_ncCamLocked = true;
                g_ncCamFail = 0;
            }
        }
    }
    if (g_ncCamLocked) {
        // Re-read every frame. The camera moves; the matrix that describes where
        // it moved to has to move with it. Follow the managed wrapper's native
        // pointer so a recreated native Camera under the same idi.iggv is tracked
        // instead of reading a freed slot.
        mach_vm_address_t native = g_ncCamNative;
        if (g_ncStaticCam > 0x1000000) {
            mach_vm_address_t cur = Read<mach_vm_address_t>(g_ncStaticCam + 0x10, task);
            if (cur > 0x1000000) native = cur;
        }
        SO2_Matrix m;
        if (NcCamMat(native, &m, task)) {
            g_ncCamNative = native;
            g_ncVP = m;
            g_ncCamFail = 0;
            return;
        }
        // Transient failure (torn read while the camera turns): keep the last
        // good matrix so the projection neither blanks nor freezes mid-turn.
        // Only a sustained run of failures means the camera is truly gone - the
        // old code dropped the lock on the FIRST miss, which blanked the overlay
        // for a frame every time a read landed during the game's matrix update.
        if (++g_ncCamFail > 30) {
            g_ncCamLocked = false;
            g_ncCamNative = 0;
            g_ncCamFail = 0;
        }
    }
}

// ---- Axiom 1.2.0 external 2D-box bridge -------------------------------------
// Memory-read callback for external_box::Reader (mach_vm_read_overwrite).
static bool NcAxiomReadMem(void *ctx, uint64_t address, void *dst, size_t size) {
    const task_t task = *reinterpret_cast<const task_t *>(ctx);
    mach_vm_size_t got = 0;
    kern_return_t kr = mach_vm_read_overwrite(task, (mach_vm_address_t)address,
                                              (mach_vm_size_t)size,
                                              (mach_vm_address_t)dst, &got);
    return kr == KERN_SUCCESS && got == size;
}
// Camera callback: the verified combined P*V (column-major) from the locked
// native camera, re-read fresh each call so ReadFrame can compare start/end and
// reject a frame whose camera moved while the anchors were being read.
static bool NcAxiomCamera(void *arg, external_box::Matrix4 &out) {
    const task_t task = *reinterpret_cast<const task_t *>(arg);
    if (!g_ncCamLocked || g_ncCamNative < 0x1000000) return false;
    SO2_Matrix m;
    if (!NcCamMat(g_ncCamNative, &m, task)) return false;
    memcpy(out.data(), &m.m11, 64);
    return true;
}

#define NC_CAM_GETMAIN_RVA 136460560u // UnityEngine.Camera$$get_main_Injected (1.2.0)

#if 1 // 1.2.0: memory scan re-enabled as a fallback (static walk cannot be mapped on this build)
struct NcScanArgs {
    task_t task;
    mach_vm_address_t base;
    mach_vm_address_t ydeKlass;
    mach_vm_address_t jugKlass;
    mach_vm_address_t camKlass;
    mach_vm_address_t vxcKlass;
};

static mach_vm_address_t g_ncRegistry = 0;

static uint32_t NcW(const uint8_t *b) { uint32_t v = 0; memcpy(&v, b, 4); return v; }

// ADRP targets in `n` code bytes at `pc`, resolved through a following
// ADD-imm / LDR-u64 using the same register. Data-range gated to the image.
static int NcCollectAdrp(const uint8_t *code, size_t n, mach_vm_address_t pc,
                         mach_vm_address_t base, mach_vm_address_t *out, int cap) {
    int found = 0;
    size_t words = n / 4;
    for (size_t i = 0; i < words && found < cap; i++) {
        uint32_t w = NcW(code + i * 4);
        if ((w & 0x9F000000u) != 0x90000000u) continue; // ADRP
        int64_t imm = (int64_t)(((w >> 5) & 0x7FFFFu) << 2) | ((w >> 29) & 3u);
        if (imm & ((int64_t)1 << 20)) imm -= ((int64_t)1 << 21);
        uint32_t rd = w & 31u;
        mach_vm_address_t page =
            ((pc + (mach_vm_address_t)i * 4u) & ~(mach_vm_address_t)0xFFFu) +
            (mach_vm_address_t)(imm << 12);
        for (size_t j = i + 1; j < words && j < i + 17 && found < cap; j++) {
            uint32_t w2 = NcW(code + j * 4);
            if ((w2 & 0xFF000000u) == 0x91000000u && ((w2 >> 5) & 31u) == rd) {
                uint32_t imm12 = (w2 >> 10) & 0xFFFu;
                uint32_t sh = (((w2 >> 22) & 3u) == 1u) ? 12 : 0;
                mach_vm_address_t va = page + ((mach_vm_address_t)imm12 << sh);
                if (va > base && va < base + 0x40000000u) out[found++] = va;
                break;
            }
            if ((w2 & 0xFFC00000u) == 0xF9400000u && ((w2 >> 5) & 31u) == rd) {
                uint32_t imm12 = (w2 >> 10) & 0xFFFu;
                mach_vm_address_t va = page + (mach_vm_address_t)imm12 * 8u;
                if (va > base && va < base + 0x40000000u) out[found++] = va;
                break;
            }
            if ((w2 & 0xFC000000u) == 0x94000000u) break; // BL: other flow
        }
    }
    return found;
}

// Cheap registry test: entries + mask sane, one type==5 slot with sentinel.
static bool NcTestRegistry(mach_vm_address_t cand, task_t task) {
    mach_vm_address_t entries = Read<mach_vm_address_t>(cand, task);
    if (entries < 0x1000000) return false;
    uint32_t mask = Read<uint32_t>(cand + 8, task);
    if (mask == 0 || mask > 65536) return false;
    uint64_t slots = (uint64_t)mask / 8u + 1u;
    if (slots > 256) slots = 256;
    for (uint64_t s = 0; s < slots; s++) {
        mach_vm_address_t entry = entries + 24ULL * s;
        if (Read<uint32_t>(entry + 8, task) != 5) continue;
        if (Read<uint32_t>(entry, task) == 0xFFFFFFFFu) continue;
        if (Read<mach_vm_address_t>(entry + 16, task) < 0x1000000) continue;
        return true;
    }
    return false;
}

// Locate the native object registry by decoding get_main_Injected (+1 BL
// level, same trick as the working Android reference which follows
// Camera::get_main_Injected in IDA). Cached per UnityFramework base.
static mach_vm_address_t NcFindRegistry(task_t task, mach_vm_address_t base) {
    if (g_ncRegistry) return g_ncRegistry;
    uint8_t fn[512];
    if (!ReadBuf(base + NC_CAM_GETMAIN_RVA, fn, sizeof(fn), task)) return 0;
    mach_vm_address_t cands[32];
    int n = NcCollectAdrp(fn, sizeof(fn), base + NC_CAM_GETMAIN_RVA, base, cands, 32);
    // one BL level deep: get_main_Injected is often a wrapper
    for (size_t i = 0; i + 4 <= sizeof(fn) && n < 32; i += 4) {
        uint32_t w = NcW(fn + i);
        if ((w & 0xFC000000u) != 0x94000000u) continue;
        int64_t off = (int64_t)(w & 0x3FFFFFFu);
        if (off & ((int64_t)1 << 25)) off -= ((int64_t)1 << 26);
        mach_vm_address_t tgt = base + NC_CAM_GETMAIN_RVA + (mach_vm_address_t)i +
                                (mach_vm_address_t)(off << 2);
        if (tgt < base || tgt >= base + 0x40000000u) continue;
        uint8_t sub[512];
        if (!ReadBuf(tgt, sub, sizeof(sub), task)) continue;
        n += NcCollectAdrp(sub, sizeof(sub), tgt, base, cands + n, 32 - n);
    }
    for (int i = 0; i < n; i++) {
        bool dup = false;
        for (int j = 0; j < i; j++) if (cands[j] == cands[i]) { dup = true; break; }
        if (dup) continue;
        if (NcTestRegistry(cands[i], task)) { g_ncRegistry = cands[i]; return g_ncRegistry; }
    }
    return 0;
}

// Registry walk mirrored from the working Android reference: slot headers
// come in bulk, chains only for type==5 slots, every component is probed
// for camera matrices (+0x70 sanity) instead of an iOS type-index table.
static void NcWalkRegistry(mach_vm_address_t reg, task_t task) {
    mach_vm_address_t entries = Read<mach_vm_address_t>(reg, task);
    uint32_t mask = Read<uint32_t>(reg + 8, task);
    if (entries < 0x1000000 || mask == 0 || mask > 65536) return;
    uint64_t slots = (uint64_t)mask / 8u + 1u;
    uint8_t hdr[4096];
    uint64_t type5done = 0;
    for (uint64_t s = 0; s < slots; s++) {
        if (g_ncCamCandCount >= NC_CAM_CAND_MAX || type5done > 512) return;
        if ((s % (sizeof(hdr) / 24)) == 0) {
            size_t want = (size_t)((slots - s) * 24ULL);
            if (want > sizeof(hdr)) want = sizeof(hdr);
            if (!ReadBuf(entries + 24ULL * s, hdr, want, task)) return;
        }
        size_t ho = (size_t)(s % (sizeof(hdr) / 24)) * 24;
        uint32_t type = 0, head = 0;
        mach_vm_address_t sentinel = 0;
        memcpy(&head, hdr + ho, 4);
        memcpy(&type, hdr + ho + 8, 4);
        memcpy(&sentinel, hdr + ho + 16, 8);
        if (type != 5 || head == 0xFFFFFFFFu || sentinel < 0x1000000) continue;
        type5done++;
        mach_vm_address_t node = Read<mach_vm_address_t>(sentinel + 8, task);
        for (unsigned n = 0; node && node != sentinel && n < 64; n++) {
            mach_vm_address_t object = Read<mach_vm_address_t>(node + 16, task);
            mach_vm_address_t components = object > 0x1000000 ?
                Read<mach_vm_address_t>(object + 32, task) : 0;
            uint64_t count = components > 0x1000000 ?
                Read<uint64_t>(object + 48, task) : 0;
            if (components && count <= 64) {
                for (uint64_t i = 0; i < count; i++) {
                    if (g_ncCamCandCount >= NC_CAM_CAND_MAX) return;
                    mach_vm_address_t comp =
                        Read<mach_vm_address_t>(components + 16ULL * i + 8, task);
                    if (comp < 0x1000000) continue;
                    float V[16], P[16];
                    if (!NcReadCam(comp, V, P, task)) continue;
                    bool dup = false;
                    for (int k = 0; k < g_ncCamCandCount; k++) {
                        if (g_ncCamCand[k] == comp) { dup = true; break; }
                    }
                    if (!dup) g_ncCamCand[g_ncCamCandCount++] = comp;
                }
            }
            node = Read<mach_vm_address_t>(node + 8, task);
        }
    }
}

// NcCamFromManaged lives above, next to the static camera path.

// Background pass: instant registry walk for cameras first, then one
// klass-scan pass (256KB blocks) for the world, jug entities (world read
// straight off entity+0x18) and managed Camera fallback. Throttled caller.
static void *NcScanMain(void *a) {
    NcScanArgs *args = (NcScanArgs *)a;
    task_t task = args->task;
    mach_vm_address_t base = args->base;
    mach_vm_address_t ydeKlass = args->ydeKlass;
    mach_vm_address_t jugKlass = args->jugKlass;
    mach_vm_address_t camKlass = args->camKlass;
    mach_vm_address_t vxcKlass = args->vxcKlass;
    free(a);
    if (g_ncCamCandCount < NC_CAM_CAND_MAX) {
        mach_vm_address_t reg = NcFindRegistry(task, base);
        if (reg) NcWalkRegistry(reg, task);
    }
    bool wantWorld = (g_ncWorldFound.load() == 0);
    bool wantCam = (g_ncCamCandCount < NC_CAM_CAND_MAX);
    if (wantWorld || wantCam) {
        // 64 KB, not 256: a single unreadable page fails a whole block read and
        // 256 KB of scan work is lost with it, so sparse regions were being
        // skipped wholesale. The scan is bandwidth bound, not syscall bound.
        const size_t kBlock = 64 * 1024;
        uint8_t *block = (uint8_t *)malloc(kBlock);
        if (block) {
            // Resume where the last pass stopped. Restarting from zero every
            // time meant a map change paid for the entire image again, and the
            // new world is almost always allocated near the old one.
            static mach_vm_address_t scanCursor = 0;
            mach_vm_address_t addr = scanCursor;
            uint64_t scanned = 0;
            const uint64_t kCap = 2ULL * 1024u * 1024u * 1024u;
            while (scanned < kCap) {
                mach_vm_address_t a0 = addr;
                mach_vm_size_t sz = 0;
                struct vm_region_basic_info_64 info;
                mach_msg_type_number_t cnt = VM_REGION_BASIC_INFO_COUNT_64;
                mach_port_t obj = MACH_PORT_NULL;
                kern_return_t kr = mach_vm_region(task, &a0, &sz, VM_REGION_BASIC_INFO_64,
                                                  (vm_region_info_t)&info, &cnt, &obj);
                if (kr != KERN_SUCCESS) break;
                if (obj != MACH_PORT_NULL) mach_port_deallocate(mach_task_self(), obj);
                if (sz == 0) break;
                addr = a0 + sz;
                if (addr < a0) break;
                if (!(info.protection & VM_PROT_READ) || !(info.protection & VM_PROT_WRITE) || info.shared) continue;
                for (mach_vm_address_t b = a0; b < a0 + sz && scanned < kCap; b += kBlock) {
                    size_t n = (size_t)((a0 + sz - b) > kBlock ? kBlock : (a0 + sz - b));
                    scanned += n;
                    if (!ReadBuf(b, block, n, task)) continue;
                    for (size_t o = 0; o + 16 <= n; o += 8) {
                        mach_vm_address_t v = 0;
                        memcpy(&v, block + o, 8);
                        if (ydeKlass > 0x1000000 && v == ydeKlass && wantWorld) {
                            g_ncScanWorldHits.fetch_add(1);
                            if (NcValidChain(b + o, task)) {
                                g_ncWorldFound.store(b + o);
                                wantWorld = false;
                            } else {
                                g_ncScanWorldRej.fetch_add(1);
                            }
                            continue;
                        }
                        if (jugKlass > 0x1000000 && v == jugKlass && wantWorld) {
                            mach_vm_address_t w = Read<mach_vm_address_t>(b + o + 0x18, task);
                            if (w > 0x1000000 && NcValidChain(w, task)) {
                                g_ncWorldFound.store(w);
                                wantWorld = false;
                            }
                            continue;
                        }
                        if (camKlass > 0x1000000 && v == camKlass && wantCam) {
                            mach_vm_address_t native = 0;
                            if (!NcCamFromManaged(b + o, task, &native)) continue;
                            bool dup = false;
                            for (int i = 0; i < g_ncCamCandCount; i++) {
                                if (g_ncCamCand[i] == native) { dup = true; break; }
                            }
                            if (!dup) {
                                g_ncCamCand[g_ncCamCandCount++] = native;
                                if (g_ncCamCandCount >= NC_CAM_CAND_MAX) { wantCam = false; break; }
                            }
                        }
                    }
                    scanCursor = b + n;
                    // Only stop when BOTH are satisfied. Bailing as soon as the
                    // world turns up leaves the camera search half done for the
                    // rest of the pass, which is what the boxes depend on.
                    if (!wantWorld && !wantCam) break;
                }
                if (!wantWorld && !wantCam) break;
            }
            // Wrapped past the cap without finding it: start over next time
            // rather than sitting on a cursor at the top of the address space.
            if (wantWorld || wantCam) scanCursor = 0;
            free(block);
        }
    }
    g_ncScanRunning.store(false);
    return NULL;
}

static void NcKickScan(task_t task, mach_vm_address_t base, mach_vm_address_t ydeKlass, mach_vm_address_t jugKlass, mach_vm_address_t camKlass, mach_vm_address_t vxcKlass) {
    if (g_ncScanRunning.load()) return;
    uint64_t now = NcNowMs();
    uint64_t last = g_ncScanStartedMs.load();
    // Retry quickly: the world usually lands on the first pass but the camera
    // often needs a second one, and a 15 s throttle meant the overlay sat
    // empty for most of a round after a single unlucky pass.
    if (last && now - last < 1500u) return;
    bool expected = false;
    if (!g_ncScanRunning.compare_exchange_strong(expected, true)) return;
    g_ncScanStartedMs.store(now);
    NcScanArgs *a = (NcScanArgs *)malloc(sizeof(NcScanArgs));
    if (!a) { g_ncScanRunning.store(false); return; }
    a->task = task;
    a->base = base;
    a->ydeKlass = ydeKlass;
    a->jugKlass = jugKlass;
    a->camKlass = camKlass;
    a->vxcKlass = vxcKlass;
    pthread_t th;
    if (pthread_create(&th, NULL, NcScanMain, a) != 0) {
        free(a);
        g_ncScanRunning.store(false);
        return;
    }
    pthread_detach(th);
}

#endif // 1.0.0: memory scan removed

// Дефолты тумблеров меню — всё выключено. Так просили с девайса (18.09.2026):
// меню поднимается пустым, чтобы ни одна функция не работала без явного
// включения. Раньше было наоборот — всё включённым, см. историю в PROMPT.md.
// Единственное, что остаётся выставленным, — кость аима (в esp-блоке ниже).
volatile bool esp_name_enabled = false;
volatile bool esp_skeleton_enabled = false;
volatile bool esp_name_outline = false;
volatile bool esp_health_enabled = false;
volatile bool esp_health_bar_enabled = false;
volatile bool esp_health_bar_outline = false;
// Полоса всегда зелёная, как в старом исходнике. Градиент убран.
volatile bool esp_weapon_enabled     = false;
volatile bool esp_weapon_icon_enabled = false;

volatile bool  viewmodel_enabled  = false;
volatile float viewmodel_x        = 0.0f;
volatile float viewmodel_y        = 0.0f;
volatile float viewmodel_z        = 0.0f;

volatile bool esp_auto_load = false;
NSString *esp_selected_config = nil;

@interface UIWindow (Private)
- (void)_setSecure:(BOOL)secure;
- (unsigned int)_contextId;
@end

@interface LSApplicationWorkspace : NSObject
+ (instancetype)defaultWorkspace;
- (BOOL)openApplicationWithBundleID:(NSString *)bundleID;
@end

@interface SBSAccessibilityWindowHostingController : NSObject
- (void)registerWindowWithContextID:(unsigned int)contextID atLevel:(double)level;
@end

struct ESPBoxData {
    CGRect rect;
};

@interface ESP_View ()
@property (nonatomic, strong) CADisplayLink     *displayLinkData;
@property (nonatomic, strong) UILabel           *playerCountLabel;
@property (nonatomic, strong) UILabel           *noPlayersLabel;
@property (nonatomic, strong) AVPlayer          *backgroundPlayer;
@property (nonatomic, assign) BOOL              hasAttemptedLaunch;
@property (nonatomic, strong) CAShapeLayer      *espBoxLayer;
@property (nonatomic, strong) CAShapeLayer      *espBoxFillLayer;
@property (nonatomic, strong) NSMutableArray<UILabel *> *nameLabelPool;
@property (nonatomic, strong) NSMutableArray<UILabel *> *healthLabelPool;
@property (nonatomic, strong) NSMutableArray<UILabel *> *weaponLabelPool;
@property (nonatomic, strong) NSMutableArray<UIImageView *> *weaponIconPool;
// Local player's own weapon. They are skipped by the ESP loop - no box, no
// name, nothing - so their sidearm has no home without this. One label and one
// icon, reused; there is only ever one local player.
@property (nonatomic, strong) UILabel      *ownWeaponLabel;
@property (nonatomic, strong) UIImageView  *ownWeaponIcon;
@property (nonatomic, strong) CAShapeLayer      *espLineLayer;
@property (nonatomic, strong) CAShapeLayer      *espBoxOutlineLayer;
@property (nonatomic, strong) CAShapeLayer      *espHealthBarLayer;
@property (nonatomic, strong) NSMutableArray<CAShapeLayer *> *hpBarLayerPool;
@property (nonatomic, strong) CAShapeLayer      *espHealthBarOutlineLayer;
@property (nonatomic, strong) CAShapeLayer      *espLineOutlineLayer;
@property (nonatomic, strong) CAShapeLayer      *espSkelLayer;
@property (nonatomic, strong) CAShapeLayer      *espSnapLayer;
@property (nonatomic, strong) UILabel           *watermarkLabel;
@property (nonatomic, strong) CAShapeLayer      *fovCircleLayer;
// Ring on the bone the aimbot is aiming at, and the line to it.
@property (nonatomic, strong) CAShapeLayer      *aimRingLayer;
@property (nonatomic, assign) uint64_t          aimbotCurrentTarget;
@property (nonatomic, assign) double            aimbotLastWriteTime;
@property (nonatomic, assign) BOOL              triggerbotShooting;
@property (nonatomic, assign) double            triggerbotLastShotTime;
@property (nonatomic, assign) BOOL              isESPCountEnabled;
@end

@implementation ESP_View

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;

    self.backgroundColor        = [UIColor clearColor];
    self.hasAttemptedLaunch     = NO;
    self.isESPCountEnabled      = NO;
    self.userInteractionEnabled = YES;

    self.espBoxFillLayer = [CAShapeLayer layer];
    self.espBoxFillLayer.fillColor = [UIColor colorWithWhite:1 alpha:0.3].CGColor;
    self.espBoxFillLayer.strokeColor = [UIColor clearColor].CGColor;
    [self.layer addSublayer:self.espBoxFillLayer];

    self.espBoxOutlineLayer = [CAShapeLayer layer];
    self.espBoxOutlineLayer.strokeColor = [UIColor blackColor].CGColor;
    self.espBoxOutlineLayer.fillColor   = [UIColor clearColor].CGColor;
    self.espBoxOutlineLayer.lineWidth   = 3.0;
    [self.layer addSublayer:self.espBoxOutlineLayer];

    self.espBoxLayer = [CAShapeLayer layer];
    self.espBoxLayer.strokeColor = [UIColor whiteColor].CGColor;
    self.espBoxLayer.fillColor   = [UIColor clearColor].CGColor;
    self.espBoxLayer.lineWidth   = 1.5;
    [self.layer addSublayer:self.espBoxLayer];

    self.espHealthBarOutlineLayer = [CAShapeLayer layer];
    self.espHealthBarOutlineLayer.strokeColor = [UIColor blackColor].CGColor;
    self.espHealthBarOutlineLayer.fillColor   = [UIColor clearColor].CGColor;
    self.espHealthBarOutlineLayer.lineWidth   = 3.0;
    [self.layer addSublayer:self.espHealthBarOutlineLayer];

    self.espHealthBarLayer = [CAShapeLayer layer];
    self.espHealthBarLayer.strokeColor = [UIColor colorWithRed:0.0 green:1.0 blue:0.0 alpha:0.8].CGColor;
    self.espHealthBarLayer.fillColor   = [UIColor clearColor].CGColor;
    self.espHealthBarLayer.lineWidth   = 2.0;
    // Полосу показывает градиентный слой, а форма задаётся маской из
    // shapeLayer: у CAShapeLayer нет своего градиента обводки. Слой-маска в
    // иерархию не добавляется — она нужна только как форма.
    self.hpBarLayerPool = [NSMutableArray new];

    self.espLineOutlineLayer = [CAShapeLayer layer];
    self.espLineOutlineLayer.strokeColor = [UIColor blackColor].CGColor;
    self.espLineOutlineLayer.fillColor   = [UIColor clearColor].CGColor;
    self.espLineOutlineLayer.lineWidth   = 3.0;
    [self.layer addSublayer:self.espLineOutlineLayer];

    self.espLineLayer = [CAShapeLayer layer];
    self.espLineLayer.strokeColor = [UIColor whiteColor].CGColor;
    self.espLineLayer.fillColor   = [UIColor clearColor].CGColor;
    self.espLineLayer.lineWidth   = 1.0;
    [self.layer addSublayer:self.espLineLayer];

    self.espSkelLayer = [CAShapeLayer layer];
    self.espSkelLayer.strokeColor = [UIColor whiteColor].CGColor;
    self.espSkelLayer.fillColor   = [UIColor clearColor].CGColor;
    self.espSkelLayer.lineWidth   = 1.2;
    [self.layer addSublayer:self.espSkelLayer];

    self.espSnapLayer = [CAShapeLayer layer];
    self.espSnapLayer.strokeColor = [UIColor whiteColor].CGColor;
    self.espSnapLayer.fillColor   = [UIColor clearColor].CGColor;
    self.espSnapLayer.lineWidth   = 1.0;
    [self.layer addSublayer:self.espSnapLayer];

    self.aimRingLayer = [CAShapeLayer layer];
    self.aimRingLayer.fillColor   = [UIColor clearColor].CGColor;
    self.aimRingLayer.strokeColor = [UIColor colorWithRed:1.0 green:0.25 blue:0.25 alpha:1.0].CGColor;
    self.aimRingLayer.lineWidth   = 1.5;
    self.aimRingLayer.hidden      = YES;
    [self.layer addSublayer:self.aimRingLayer];

    self.fovCircleLayer = [CAShapeLayer layer];
    self.fovCircleLayer.fillColor   = [UIColor clearColor].CGColor;
    self.fovCircleLayer.strokeColor = [UIColor whiteColor].CGColor;
    self.fovCircleLayer.lineWidth   = 1.5;
    self.fovCircleLayer.hidden      = YES;
    [self.layer addSublayer:self.fovCircleLayer];

    UILabel *wm = [[UILabel alloc] init];
    wm.text = nil;          // текст ставит PastaWatermark, когда сканеру есть что сказать
    wm.hidden = YES;        // пустой метке в углу экрана делать нечего
    wm.textColor = [UIColor whiteColor];
    wm.font = [UIFont boldSystemFontOfSize:12.0f];
    wm.numberOfLines = 0;   // CAM diagnostic is two lines; keep both visible
    wm.shadowColor = [UIColor blackColor];
    wm.shadowOffset = CGSizeMake(0, 1);
    wm.userInteractionEnabled = NO;
    [self addSubview:wm];
    self.watermarkLabel = wm;

    UILabel *playerCountLabel = [UILabel new];
    playerCountLabel.hidden = YES;
    self.playerCountLabel = playerCountLabel;

    UILabel *noPlayersLabel = [UILabel new];
    noPlayersLabel.hidden = YES;
    self.noPlayersLabel = noPlayersLabel;

    self.nameLabelPool = [NSMutableArray new];
    self.healthLabelPool = [NSMutableArray new];
    self.weaponLabelPool = [NSMutableArray new];
    self.weaponIconPool = [NSMutableArray new];

    self.ownWeaponLabel = [[UILabel alloc] init];
    self.ownWeaponLabel.hidden = YES;
    self.ownWeaponLabel.userInteractionEnabled = NO;
    self.ownWeaponLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
    self.ownWeaponLabel.textColor = [UIColor whiteColor];
    [self addSubview:self.ownWeaponLabel];

    self.ownWeaponIcon = [[UIImageView alloc] init];
    self.ownWeaponIcon.hidden = YES;
    self.ownWeaponIcon.userInteractionEnabled = NO;
    self.ownWeaponIcon.contentMode = UIViewContentModeScaleAspectFit;
    [self addSubview:self.ownWeaponIcon];
    self.aimbotCurrentTarget = 0;
    self.aimbotLastWriteTime = 0;
    self.triggerbotShooting = NO;
    self.triggerbotLastShotTime = 0;

    // Размер — макетный (uikit-menu-container 480x320); tt.mm сам умножает
    // его на свой kMenuScale, поэтому здесь всегда числа из Figma.
    self.menuView = [[MenuView alloc] initWithFrame:CGRectMake(0, 0, 480, 320)];
    self.menuView.center = CGPointMake(frame.size.width / 2, frame.size.height / 2);
    [self addSubview:self.menuView];

    [[NSNotificationCenter defaultCenter]
        addObserver:self
           selector:@selector(clearAllBoxes)
               name:@"ESPClearBoxes"
             object:nil];

    [self startBackgroundKeeper];

    self.displayLinkData = [CADisplayLink displayLinkWithTarget:self selector:@selector(update_data)];
    // 120 по просьбе: на ProMotion-панелях это вдвое больше обновлений
    // оверлея. Само чтение памяти ушло вbulk-режим (две пачки ReadBuf на
    // иерархию вместо обхода цепочки родителей на кость), плюс бюджет в
    // два обновления поз на кадр — кадр данных укладывается в 8.3 мс.
    self.displayLinkData.preferredFramesPerSecond = 120;
    [self.displayLinkData addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    // Старт с дефолтом Misc>Overlay: слой сразу скрыт от захвата экрана.
    [self hideViewFromCapture:(BOOL)esp_screenshot_safe];

    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.superview) self.frame = self.superview.bounds;
    // Переприменить secure-маску: подвьюхи/слои могли добавиться после init.
    [self hideViewFromCapture:(BOOL)esp_screenshot_safe];
    // Градиентный слой рисует по своим границам, а не по пути маски, поэтому
    // при повороте экрана его надо растянуть заново — иначе полоса исчезает.
    CGSize s = [self.watermarkLabel sizeThatFits:CGSizeMake(360, 100)];
    self.watermarkLabel.frame = CGRectMake(10, 8, s.width + 4, s.height + 2);
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.menuView) {
        CGPoint pointInMenu = [self convertPoint:point toView:self.menuView];
        if ([self.menuView pointInside:pointInMenu withEvent:event]) {
            return [self.menuView hitTest:pointInMenu withEvent:event];
        }
    }
    return nil;
}

- (void)dealloc {
    [self.displayLinkData invalidate];
    self.displayLinkData = nil;
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)clearAllBoxes {
    self.espBoxLayer.path        = nil;
    self.espBoxFillLayer.path    = nil;
    self.espLineLayer.path       = nil;
    self.espBoxOutlineLayer.path = nil;
    self.espLineOutlineLayer.path = nil;
    self.espSkelLayer.path         = nil;
    self.espHealthBarLayer.path  = nil;
    self.espHealthBarOutlineLayer.path = nil;
    self.fovCircleLayer.hidden        = YES;
    self.aimRingLayer.hidden          = YES;
    for (UILabel *lbl in self.nameLabelPool) lbl.hidden = YES;
    for (UILabel *lbl in self.healthLabelPool) lbl.hidden = YES;
    for (UILabel *lbl in self.weaponLabelPool) lbl.hidden = YES;
    for (UIImageView *img in self.weaponIconPool) img.hidden = YES;
}

// Меню — поверх оверлея, всегда. Порядок добавления подвью этого не держит:
// метки игроков ESP заводит по ходу боя, пул растёт, и каждая новая метка
// встаёт в конец списка подвью — то есть выше меню. Держит верх единственная
// точка, через которую проходит каждый кадр. Обёртка, а не правка внутри
// прохода: у прохода несколько выходов (нет игры, нет игроков, CLEAR_BOXES), и
// из любого меню должно вернуться наверх.
// точка, через которую проходит каждый кадр. Обёртка, а не правка внутри
// прохода: у прохода несколько выходов (нет игры, нет игроков, CLEAR_BOXES), и
// из любого меню должно вернуться наверх.
//
// Reading target memory is the expensive half and it does not benefit from the
// render rate - a full lobby costs on the order of a thousand syscalls per
// pass, so tying that to a 120 Hz display link doubled the load for nothing and
// starved the main thread that the menu is drawn on. Reads run on their own
// fixed cadence; the layers are re-committed every frame from the last
// snapshot, so the overlay still animates at the display's full rate.
// Exactly 60 Hz against a 120 Hz display link is a clean 2:1 - every rendered
// frame either has fresh data or repeats the previous one, with no judder from
// the two rates drifting. Any non-divisor value makes adjacent display frames
// alternate between fresh and stale reads.
#define NC_READ_INTERVAL_US 16000
// Wall-clock stamp of the last completed background probe. The draw pass skips
// work while this is fresh, and does the work itself when it is not - so if the
// probe ever stops, the overlay degrades to the old behaviour instead of going
// blank.
static std::atomic<uint64_t> g_ncProbeStamp{0};
static dispatch_queue_t g_ncProbeQueue = NULL;
// Owned by the main thread, read by the probe queue. Both are plain
// pointers: a torn read is not possible on arm64 for aligned 64-bit values,
// and the worst a stale one can do is send the probe back to the top.
static task_t cached_so2_task = 0;
static mach_vm_address_t cached_unity_base = 0;
// The probe's own copy of the entity list. Both sides touch it, so it is
// guarded: the probe writes under the lock and the draw pass copies out under
// it. The copy is 64 pointers, so the lock is held for microseconds - far
// cheaper than the alternative, which is a draw pass reading a list the probe
// is halfway through overwriting.
static pthread_mutex_t g_ncBgEntsLock = PTHREAD_MUTEX_INITIALIZER;
static mach_vm_address_t g_ncBgEnts[NC_MAX_ENT];
static int g_ncBgEntCount = 0;
static bool g_ncBgEntsValid = false;
// Main-thread scratch the snapshot is copied into. Written only under the lock
// above and read only by the draw pass that took the snapshot, so it needs
// nothing of its own.
static mach_vm_address_t g_ncEntDraw[NC_MAX_ENT];

// Snapshot of the list for the draw pass. Returns false when the probe has
// never produced one, which is the only case where the caller falls back to
// enumerating on the main thread.
static bool NcBgEntSnapshot(const mach_vm_address_t **out, int *count) {
    pthread_mutex_lock(&g_ncBgEntsLock);
    bool ok = g_ncBgEntsValid;
    if (ok) {
        memcpy(g_ncEntDraw, g_ncBgEnts, (size_t)g_ncBgEntCount * sizeof(mach_vm_address_t));
        *out = g_ncEntDraw;
        *count = g_ncBgEntCount;
    }
    pthread_mutex_unlock(&g_ncBgEntsLock);
    return ok;
}

// ---- Scene colliders (visible check) ---------------------------------------
// World-space AABBs converted from the scene's obstruction boxes: 124-byte
// records (Axiom sub_1000248F4 finds them, sub_10002442C/27C08 tests them),
// centre +64, half extents +76, row-major basis rows +88/+100/+112.
//
// The endpoint comes from the player-loop services, matched by class NAME the
// same way the camera is: service +0x28 -> class "wnn" -> +0x10 -> class
// "vut" -> +0x10 = {array, count}. Every hop is validated (exact names,
// sane array/count, bulk read lands, boxes finite) and the service klass is
// remembered after the first hit, so the steady state is ~6 reads per walk.
// Anything unproven means no colliders, and no colliders means visible
// (fail open, like the old occlusion-state check did with no component).
struct NcAABB { float mn[3]; float mx[3]; };
#define NC_COL_MAX 512
#define NC_COL_REC 124
static NcAABB g_ncColBoxes[NC_COL_MAX];
static uint64_t g_ncColMs = 0;
static mach_vm_address_t g_ncColSvcKlass = 0;
static mach_vm_address_t g_ncWnnKlass = 0;
static mach_vm_address_t g_ncVutKlass = 0;
static mach_vm_address_t g_wnnObj = 0;   // cached endpoint: validated by klass
static mach_vm_address_t g_vutObj = 0;   // pointer compare, not re-walked
static uint8_t g_ncColRaw[NC_COL_MAX * NC_COL_REC];

// {array,count} at vut+0x10 -> bulk read -> AABB convert. Shared by the fast
// path (cached objects) and discovery (fresh walk).
static void NcColReadVut(mach_vm_address_t v, task_t task, uint64_t now) {
    uint64_t words[2] = {0, 0};
    if (!ReadBuf(v + 0x10, words, sizeof(words), task)) return;
    mach_vm_address_t arr = (mach_vm_address_t)words[0];
    int cnt = (int)(uint32_t)words[1];
    if (arr < 0x1000000 || (arr & 7) != 0) return;
    if (cnt <= 0 || cnt > 16384) return;
    int n = cnt < NC_COL_MAX ? cnt : NC_COL_MAX;
    if (!ReadBuf(arr, g_ncColRaw, (size_t)n * NC_COL_REC, task)) return;
    int kept = 0;
    for (int r = 0; r < n && kept < NC_COL_MAX; r++) {
        const uint8_t *rec = g_ncColRaw + (size_t)r * NC_COL_REC;
        float c[3], h[3], m[9];
        memcpy(c, rec + 64, sizeof(c));
        memcpy(h, rec + 76, sizeof(h));
        memcpy(m, rec + 88, sizeof(m));   // rows +88/+100/+112
        bool sane = true;
        for (int f = 0; f < 3; f++) {
            if (!isfinite(c[f]) || !isfinite(h[f])) { sane = false; break; }
            if (h[f] < 0.01f || h[f] > 2000.0f) { sane = false; break; }
        }
        for (int f = 0; f < 9 && sane; f++) if (!isfinite(m[f])) sane = false;
        if (!sane) continue;
        for (int a = 0; a < 3; a++) {
            float e = h[0] * fabsf(m[a]) + h[1] * fabsf(m[3 + a]) +
                      h[2] * fabsf(m[6 + a]);
            g_ncColBoxes[kept].mn[a] = c[a] - e;
            g_ncColBoxes[kept].mx[a] = c[a] + e;
        }
        kept++;
    }
    g_ncColCount = kept;
    g_ncColMs = now;
}

// One refresh per second, like the reference (~1 s cache there). Runs on the
// probe queue after the walk; skipped entirely while Visible Check is off.
static void NcColliderScan(mach_vm_address_t base, task_t task) {
    if (!aimbot_visible_check) return;
    uint64_t now = NcNowMs();
    if (g_ncColCount > 0 && now - g_ncColMs < 1000u) return;
    if (g_ncJugKlass < 0x1000000) return;
    // Fast path: same scene, same objects - two klass reads validate, then
    // straight to the bulk read. This is the steady state; the full service
    // walk below runs once per scene, not once per second.
    if (g_wnnObj > 0x1000000 && g_vutObj > 0x1000000 &&
        g_ncWnnKlass && g_ncVutKlass &&
        NcKlassOf(g_wnnObj, task) == g_ncWnnKlass &&
        NcKlassOf(g_vutObj, task) == g_ncVutKlass) {
        NcColReadVut(g_vutObj, task, now);
        if (g_ncColMs == now) return;
        g_wnnObj = g_vutObj = 0;   // set moved under us, rediscover below
    }
    mach_vm_address_t klass = Read<mach_vm_address_t>(base + NC_PLH_RVA, task);
    if (klass < 0x1000000) return;
    mach_vm_address_t statics = Read<mach_vm_address_t>(klass + 0xB8, task);
    if (statics < 0x1000000) return;
    NcRange runners = NcContainer(Read<mach_vm_address_t>(statics, task), task);
    if (!runners.arr) return;
    for (int i = 0; i < runners.count; i++) {
        mach_vm_address_t runner = Read<mach_vm_address_t>(runners.arr + i * 8u, task);
        if (runner < 0x1000000) continue;
        mach_vm_address_t rKlass = Read<mach_vm_address_t>(runner + 0x10, task);
        if (rKlass < 0x1000000) continue;
        NcRange items = NcContainer(Read<mach_vm_address_t>(rKlass + 0x18, task), task);
        if (!items.arr) continue;
        for (int j = 0; j < items.count; j++) {
            mach_vm_address_t item = Read<mach_vm_address_t>(items.arr + j * 8u, task);
            if (item < 0x1000000) continue;
            if (Read<uint8_t>(item + 0x20, task) != 0) continue;
            NcRange svcs = NcContainer(Read<mach_vm_address_t>(item + 0x10, task), task);
            if (!svcs.arr) continue;
            for (int k = 0; k < svcs.count; k++) {
                mach_vm_address_t svc = Read<mach_vm_address_t>(svcs.arr + k * 8u, task);
                if (svc < 0x1000000) continue;
                if (g_ncColSvcKlass) {
                    if (Read<mach_vm_address_t>(svc, task) != g_ncColSvcKlass) continue;
                }
                mach_vm_address_t w = Read<mach_vm_address_t>(svc + 0x28, task);
                if (w < 0x1000000) continue;
                mach_vm_address_t kw = NcKlassOf(w, task);
                if (kw < 0x1000000) continue;
                if (g_ncWnnKlass) {
                    if (kw != g_ncWnnKlass) continue;
                } else if (!NcKlassNameIs(kw, "wnn", task)) {
                    continue;
                }
                mach_vm_address_t v = Read<mach_vm_address_t>(w + 0x10, task);
                if (v < 0x1000000) continue;
                mach_vm_address_t kv = NcKlassOf(v, task);
                if (kv < 0x1000000) continue;
                if (g_ncVutKlass) {
                    if (kv != g_ncVutKlass) continue;
                } else if (!NcKlassNameIs(kv, "vut", task)) {
                    continue;
                }
                // Validated end to end: remember everything, read the set.
                g_ncColSvcKlass = Read<mach_vm_address_t>(svc, task);
                g_ncWnnKlass = kw;
                g_ncVutKlass = kv;
                g_wnnObj = w;
                g_vutObj = v;
                NcColReadVut(v, task, now);
                return;
            }
        }
    }
    // Walked everything and found nothing: stamp it so a missing set costs
    // one walk per second, not one per frame.
    g_ncColMs = now;
}

// Eye-to-bone segment vs the cached AABBs. Fail open on anything unproven
// (no boxes, stale boxes): a check that found nothing must read as visible,
// never as a dead aim. Both ends are shrunk 0.5 m past the shooter's and the
// target's own colliders - a raw [0,1] test reads blocked whenever the eye
// hugs a wall, which is the failure Visible Check was once removed for.
static bool NcVisCheck(Vector3 eye, Vector3 bone) {
    int n = g_ncColCount;
    if (n <= 0) return true;
    if (NcNowMs() - g_ncColMs > 3000u) return true;
    if (n > NC_COL_MAX) n = NC_COL_MAX;
    float dx = bone.x - eye.x, dy = bone.y - eye.y, dz = bone.z - eye.z;
    float len2 = dx * dx + dy * dy + dz * dz;
    if (len2 < 0.25f) return true;
    float len = sqrtf(len2);
    float t0 = 0.5f / len, t1 = 1.0f - 0.5f / len;
    if (t0 >= t1) return true;
    const float o[3] = {eye.x, eye.y, eye.z};
    const float d[3] = {dx, dy, dz};
    for (int i = 0; i < n; i++) {
        float tmin = t0, tmax = t1;
        bool hit = true;
        for (int a = 0; a < 3; a++) {
            float dd = d[a];
            if (fabsf(dd) < 1e-8f) {
                if (o[a] < g_ncColBoxes[i].mn[a] || o[a] > g_ncColBoxes[i].mx[a]) {
                    hit = false;
                    break;
                }
            } else {
                float ta = (g_ncColBoxes[i].mn[a] - o[a]) / dd;
                float tb = (g_ncColBoxes[i].mx[a] - o[a]) / dd;
                float lo = ta < tb ? ta : tb, hi = ta > tb ? ta : tb;
                if (lo > tmin) tmin = lo;
                if (hi < tmax) tmax = hi;
                if (tmin > tmax) { hit = false; break; }
            }
        }
        if (hit) return false;
    }
    return true;
}

// Everything in this pass is a mach_vm_read into another process - a syscall
// each - and it used to run from inside the CADisplayLink callback, so the
// main thread did all of it and dropped frames. On an iPhone 7 that is the
// difference between smooth and not. Axiom reads on a serial queue and only
// the finished state reaches the main thread.
//
// This is stage one: the walk, the camera and the entity list. They write to
// globals the draw path already reads, so nothing downstream changes - the
// main thread just finds the cache already warm.
static void NcBgProbe(CGFloat w, CGFloat h) {
    task_t task = cached_so2_task;
    mach_vm_address_t unity_base = cached_unity_base;
    if (!task || !unity_base) return;
    uint64_t probeT0 = NcNowUs();

    // Перечитывать классы не только при смене базы: если HUD стартовал раньше
    // игры, первое чтение попадает в загрузку игры, когда Il2Cpp ещё не
    // зарегистрировал типы, — слоты нулевые. Без повторного чтения кэш
    // навсегда мёртв, и оверлей не работает, пока игру не перезапустят.
    if (g_ncUnity != unity_base ||
        g_ncJugKlass < 0x1000000 ||
        g_ncCamKlass < 0x1000000 ||
        (g_ncYdeKlass < 0x1000000 && g_ncBwtKlass < 0x1000000)) {
        g_ncUnity = unity_base;
        g_ncJugKlass = Read<mach_vm_address_t>(unity_base + NC_JUG_RVA, task);
        g_ncBwtKlass = Read<mach_vm_address_t>(unity_base + NC_BWT_RVA, task);
        g_ncYdeKlass = Read<mach_vm_address_t>(unity_base + NC_YDE_RVA, task);
        g_ncCamKlass = Read<mach_vm_address_t>(unity_base + NC_CAM_RVA, task);
        g_ncDwyKlass = Read<mach_vm_address_t>(unity_base + NC_DWY_RVA, task);
        g_ncVxcKlass = Read<mach_vm_address_t>(unity_base + NC_VXC_RVA, task);
        g_ncMqyKlass = Read<mach_vm_address_t>(unity_base + NC_MQY_RVA, task);
        g_ncYycKlass = Read<mach_vm_address_t>(unity_base + NC_YYC_RVA, task);
        g_ncNwbKlass = Read<mach_vm_address_t>(unity_base + NC_NWB_RVA, task);
        g_ncKpeKlass = Read<mach_vm_address_t>(unity_base + NC_KPE_RVA, task);
        g_ncBqwKlass = Read<mach_vm_address_t>(unity_base + NC_BQW_RVA, task);
        g_ncHhwKlass = Read<mach_vm_address_t>(unity_base + NC_HHW_RVA, task);
        g_ncWorld = 0;
        g_ncWorldFound.store(0);
        g_ncCamLocked = false;
        g_ncCamNative = 0;
        g_ncStaticCam = 0;
    }
    if (g_ncJugKlass < 0x1000000 ||
        (g_ncYdeKlass < 0x1000000 && g_ncBwtKlass < 0x1000000) ||
        g_ncCamKlass < 0x1000000) return;

    // Walk, at a rate picked from how long it actually takes here. 3 ms of an
    // 8 ms budget is under half, which leaves room for the rest of the frame.
    static uint64_t lastWalkUs = 0;
    static uint64_t walkAccumUs = 0;
    static uint64_t walkCount = 0;
    static unsigned walkIntervalUs = 33000;
    if (lastWalkUs == 0 || NcNowUs() - lastWalkUs >= walkIntervalUs) {
        mach_vm_address_t sw = 0, sc = 0;
        uint64_t t0 = NcNowUs();
        lastWalkUs = t0;
        if (NcStaticScene(unity_base, task, &sw, &sc)) {
            if (sw > 0x1000000 && NcValidChain(sw, task)) {
                g_ncWorld = sw;
                g_ncWorldFound.store(sw);
            }
            // The camera is held across walks that come back empty: a scene can
            // drop a service for a frame or two, and clearing on the first miss
            // is what made the overlay blink out.
            static int camMisses = 0;
            if (sc > 0x1000000) {
                g_ncStaticCam = sc;
                camMisses = 0;
            } else if (++camMisses > 90) {
                g_ncStaticCam = 0;
            }
        }
        walkAccumUs += NcNowUs() - t0;
        g_ncWalkUs.store((uint32_t)(NcNowUs() - t0));
        if (++walkCount >= 30) {   // retune about once a second
            uint64_t avgUs = walkAccumUs / walkCount;
            walkIntervalUs = (avgUs <= 3000u) ? 8000u
                           : (avgUs <= 6000u) ? 16000u : 33000u;
            walkAccumUs = 0;
            walkCount = 0;
        }
    }

    // Camera matrix and entity list are frame-cached, so running them here just
    // warms the cache the draw path is about to ask for.
    if (g_ncWorld > 0x1000000) {
        // The camera matrix is deliberately NOT read here: it is re-read every
        // frame so the projection stays smooth, and it is only a couple of
        // reads. Reading it from two threads would race on the 16 floats.
        int n = NcEntities(g_ncWorld, g_ncJugKlass, task);
        if (n >= 0 && n <= NC_MAX_ENT) {
            pthread_mutex_lock(&g_ncBgEntsLock);
            memcpy(g_ncBgEnts, NcEntList(), (size_t)n * sizeof(mach_vm_address_t));
            g_ncBgEntCount = n;
            g_ncBgEntsValid = true;
            pthread_mutex_unlock(&g_ncBgEntsLock);
        }
    }
    // The aim runs in the draw pass now (old-overlay style, one thread, one
    // scan reusing the draw's caches) - see the call after the box loop.
    // The collider set for its visible check refreshes here, ~1/s.
    if (aimbot_visible_check && unity_base > 0x1000000) {
        NcColliderScan(unity_base, task);
    }

    g_ncProbeStamp.store(NcNowUs());
    g_ncProbeUs.store((uint32_t)(NcNowUs() - probeT0));
}

// True while the probe is alive, so the draw pass can skip work it has already
// done. A timestamp rather than a frame counter: the probe runs concurrently
// and stamps whatever frame counter it happened to observe, which is always one
// behind the pass that is about to check it, so a frame-numbered guard would
// never match and the main thread would keep doing the work anyway.
static bool NcProbeFresh(void) {
    uint64_t stamp = g_ncProbeStamp.load();
    if (stamp == 0) return false;
    return (NcNowUs() - stamp) < 200000u;   // 200 ms
}

// ---- Axiom-faithful 2D boxes ------------------------------------------------
// Root Transform (entity+0x100) -> external_box::ReadWorld (full parent walk to
// -1, cycle/sanity checked) -> adaptive BuildBox, all under ReadFrame's camera
// start/end consistency gate (rejects a frame whose camera drifted > 3 px while
// the anchors were read). This is the Axiom collector path: ONE world anchor,
// not the skeleton, not the network snapshot Vector3. Keyed by player entity.
static struct { mach_vm_address_t player; external_box::Box box; } g_axBox[NC_MAX_ENT];
static int g_axBoxCount = 0;
static const external_box::Box *NcAxiomBoxFor(mach_vm_address_t player) {
    for (int i = 0; i < g_axBoxCount; i++)
        if (g_axBox[i].player == player) return &g_axBox[i].box;
    return nullptr;
}
static void NcAxiomBuildBoxes(const mach_vm_address_t *players, int playerCount,
                              uint8_t localOwner, int localTeam,
                              CGFloat w, CGFloat h, task_t task) {
    g_axBoxCount = 0;
    g_axDbgCount = 0;
    g_axDbgOk = false;
    std::vector<uint64_t> roots;
    std::vector<mach_vm_address_t> owners;
    roots.reserve(playerCount); owners.reserve(playerCount);
    for (int i = 0; i < playerCount; i++) {
        mach_vm_address_t player = players[i];
        if (player < 0x1000000) continue;
        const NcEC *ec = NcEntCached(player, task);
        if (!ec) continue;
        if (localOwner && ec->owner == localOwner) continue;
        if (esp_team_check && localTeam != 0 && ec->side != 0 &&
            ec->side == (uint8_t)localTeam) continue;
        // Axiom box anchor (ESP_SOURCE_CHAIN): object+0x68 -> associated
        // component -> component+0x28 -> Transform (name-checked). This is the
        // render-model Transform, NOT the network snapshot Vector3. Fallback to
        // the entity root Transform (NcPosAxiom path 3) if the component chain
        // is absent on this object.
        mach_vm_address_t rt = 0;
        mach_vm_address_t comp = Read<mach_vm_address_t>(player + 0x68, task);
        if (comp > 0x1000000) {
            mach_vm_address_t t = Read<mach_vm_address_t>(comp + 0x28, task);
            if (t > 0x1000000 && NcKlassNameIs(NcKlassOf(t, task), "Transform", task))
                rt = t;
        }
        if (rt < 0x1000000) {
            mach_vm_address_t t = Read<mach_vm_address_t>(player + 0x100, task);
            if (t > 0x1000000 && NcKlassNameIs(NcKlassOf(t, task), "Transform", task))
                rt = t;
        }
        if (rt < 0x1000000) continue;
        roots.push_back(rt);
        owners.push_back(player);
    }
    if (roots.empty()) return;
    external_box::Reader reader{&NcAxiomReadMem, &task};
    external_box::FrameSettings settings{(float)w, (float)h, 3.f, 3};
    external_box::Frame frame;
    g_axDbgOk = external_box::ReadFrame(reader, &NcAxiomCamera, &task, roots, settings, frame);
    if (!g_axDbgOk) return;
    for (size_t i = 0; i < owners.size() && g_axBoxCount < NC_MAX_ENT; i++) {
        for (const auto &b : frame.boxes) {
            if (b.entity == roots[i]) {
                g_axBox[g_axBoxCount].player = owners[i];
                g_axBox[g_axBoxCount].box = b;
                g_axBoxCount++;
                break;
            }
        }
    }
    g_axDbgCount = g_axBoxCount;
}

- (void)update_data {
    static struct timespec lastRead;
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    bool due = (now.tv_sec != lastRead.tv_sec) ||
               ((now.tv_nsec - lastRead.tv_nsec) / 1000 >= NC_READ_INTERVAL_US);
    if (due) {
        lastRead = now;
        // Never more than one probe in flight: if the reader is still busy the
        // overlay is already behind, and queuing a second would only make it
        // later. This is the same one-in-flight rule Axiom uses.
        static std::atomic<bool> g_ncProbeBusy{false};
        bool expected = false;
        if (g_ncProbeBusy.compare_exchange_strong(expected, true)) {
            if (!g_ncProbeQueue) {
                g_ncProbeQueue = dispatch_queue_create("com.pastaware.probe",
                                                      DISPATCH_QUEUE_SERIAL);
            }
            CGFloat pw = self.bounds.size.width;
            CGFloat ph = self.bounds.size.height;
            dispatch_async(g_ncProbeQueue, ^{
                NcBgProbe(pw, ph);
                g_ncProbeBusy.store(false);
            });
        }
        [self update_data_pass];
    }
    if (self.menuView.superview == self) [self bringSubviewToFront:self.menuView];
}

- (void)update_data_pass {
    // Frame timer: runs on every return path via the destructor, so the
    // watermark's draw= number is the whole pass, not the happy path.
    struct NcDrawTimer {
        uint64_t t0;
        NcDrawTimer() : t0(NcNowUs()) {}
        ~NcDrawTimer() { g_ncDrawUs.store((uint32_t)(NcNowUs() - t0)); }
    };
    NcDrawTimer ncDrawTimer;
    // Новый кадр — кэш photon-свойств перечитает значения ровно один раз на
    // игрока, сколько бы геттеров его ни спросило (ESP-цикл + цикл аима).
    g_entFrame++; // 1.0.0: entity/part caches keyed on this counter
    NcEntCacheBegin();   // boxes + aim share one owner/side/hp/pos fill
    g_ncDbgHasLocal = false;   // diagnostic samples refreshed each frame
    g_ncDbgHasEnemy = false;
    UnityFrameBegin();     // Transform matrix cache is per frame, never across
    NcSkelFrameBudget = 2; // bone-pose refreshes allowed on this frame

    // ВАЖНО: этот return стоял ДО всех хаков (air jump, bhop, ammo и т.д.).
    // Если выключить весь ESP и оставить только Air Jump — хаки никогда не выполнялись.
    // Поэтому выходим рано только когда выключено вообще всё: и визуал, и хаки, и аим.
    bool anyVisual = esp_box_enabled || esp_box_fill || esp_box_style != 0 || esp_line_enabled || esp_name_enabled || esp_skeleton_enabled || esp_health_enabled || esp_health_bar_enabled || esp_weapon_enabled || esp_weapon_icon_enabled;
    bool anyHack = esp_invisible || esp_addscore || esp_inf_ammo || esp_no_spread || esp_air_jump || esp_fast_knife || esp_bunny_hop || esp_wallshot || esp_fire_rate || esp_rcs_enabled || viewmodel_enabled || aimbot_enabled || aimbot_triggerbot;
    if (!anyVisual && !anyHack) {
        [self clearAllBoxes];
        g_ncDiag = nil;
        PastaWatermark(self.watermarkLabel);
        return;
    }

    // AirJump finder: состояние скана нативного collisionFlags (живёт весь update_data).
#if 0 // 1.0.0 disabled: AJ scanner statics (native collisionFlags chain gone)
    static int g_ajOff = 0;            // 0 = оффсет ещё не найден, native не трогаем
    static int g_ajVotesG[16] = {0};   // сколько раз кандидат был ==4 стоя на земле
    static int g_ajVotesA[16] = {0};   // сколько раз кандидат был ==0 в воздухе
    static float g_ajLastY = 0;
    static int g_ajStable = 0;
    static bool g_ajInitY = false;
    // g_ajText объявлен на уровне файла — вотермарка собирается в PastaWatermark().
    if (!esp_air_jump) {
        g_ajOff = 0; g_ajText = nil; g_ajInitY = false; g_ajStable = 0; g_ajLastY = 0;
        memset(g_ajVotesG, 0, sizeof(g_ajVotesG));
        memset(g_ajVotesA, 0, sizeof(g_ajVotesA));
    }
#endif // 1.0.0 disabled: AJ scanner end

    // Process discovery. get_pid_by_name enumerates every process on the
    // device and reads each name (~300-450 syscalls); doing that per frame was
    // the single largest cost in this pass, and it ran with no game attached
    // too, which is what made the menu feel heavy. Once a second is far below
    // the rate a process appears or vanishes.
    static pid_t so2_pid = 0;
    static uint64_t so2_pidCheckedMs = 0;
    // cached_so2_task and cached_unity_base live at file scope above, because the
    // background probe reads them.

    uint64_t nowMs = NcNowMs();
    if (so2_pid > 0) {
        // Liveness on the port already held: one task_info call, no
        // allocations. Never get_task_by_pid here - it hands back a port for
        // every task on the device and deallocates none of them.
        if (cached_so2_task) {
            struct task_basic_info tbi;
            mach_msg_type_number_t tcnt = TASK_BASIC_INFO_COUNT;
            if (task_info(cached_so2_task, TASK_BASIC_INFO,
                          (task_info_t)&tbi, &tcnt) != KERN_SUCCESS) {
                so2_pid = 0;
                so2_pidCheckedMs = 0;
            }
        }
        // Перепроверка пида раз в 2 с: игра могла перезапуститься с новым
        // пидом, а старый порт ещё какое-то время отвечает. Нашли другой
        // живой пид — сбрасываем привязку, резолв ниже подхватит свежий.
        static uint64_t so2_pidRecheckMs = 0;
        if (nowMs - so2_pidRecheckMs >= 2000u) {
            so2_pidRecheckMs = nowMs;
            pid_t freshPid = get_pid_by_name("Standoff2");
            if (freshPid > 0 && freshPid != so2_pid) {
                so2_pid = freshPid;
                cached_so2_task = 0;
                cached_unity_base = 0;
                g_ncUnity = 0;
            }
        }
    } else if (nowMs - so2_pidCheckedMs >= 1000u) {
        so2_pid = get_pid_by_name("Standoff2");
        so2_pidCheckedMs = nowMs;
    }

    if (so2_pid <= 0) {
        cached_so2_task = 0;
        cached_unity_base = 0;

        [self clearAllBoxes];

        self.playerCountLabel.text      = @(OBF("No game"));
        self.playerCountLabel.textColor = [UIColor redColor];
        self.noPlayersLabel.hidden      = YES;
        g_ncDiag = NcWalkDiag();
        PastaWatermark(self.watermarkLabel);

        // Игра сама себя не запускает: нет игры — просто пустой оверлей.
        return;
    }

    if (!cached_so2_task) {
        // get_task_by_pid, not get_task_for_PID. task_for_pid is refused
        // without the right entitlement, so it yields MACH_PORT_NULL here and
        // the overlay never attaches to the game at all. Walking
        // processor_set_tasks works because it only enumerates ports the app
        // already holds. It leaks a port per call, which is why this stays
        // inside the "only when the pid changed" branch instead of being used
        // as a per-frame probe.
        cached_so2_task = get_task_by_pid(so2_pid);
        cached_unity_base = 0;
    }
    if (!cached_unity_base) {
        cached_unity_base = get_image_base_address(cached_so2_task, "UnityFramework");
    }

    task_t so2_task = cached_so2_task;
    g_ncProbeTask = so2_task;   // for the read-only aim probe in the watermark
    if (!so2_task) goto CLEAR_BOXES;

    {
        mach_vm_address_t unity_base = cached_unity_base;
        if (!unity_base) goto CLEAR_BOXES;

        mach_vm_address_t world = 0; // 1.0.0 NetCode world (yde)
        SO2_Matrix viewMatrix = {0};   // combined P*V from native camera scan
        uint8_t localOwner = 0;        // actor id of local player (0 = unknown)
        int localSide = 0;             // team byte of local player (0 = unknown)

        // 1.0.0: klass pointers are TypeInfo RVAs (script.json *_TypeInfo).
        // Re-resolved when UnityFramework base changes (game restart/update).
        if ((g_ncUnity != unity_base ||
             g_ncJugKlass < 0x1000000 ||
             g_ncCamKlass < 0x1000000 ||
             (g_ncYdeKlass < 0x1000000 && g_ncBwtKlass < 0x1000000)) && !NcProbeFresh()) {
            g_ncUnity = unity_base;
            g_ncJugKlass = Read<mach_vm_address_t>(unity_base + NC_JUG_RVA, so2_task);
            g_ncBwtKlass = Read<mach_vm_address_t>(unity_base + NC_BWT_RVA, so2_task);
            g_ncYdeKlass = Read<mach_vm_address_t>(unity_base + NC_YDE_RVA, so2_task);
            g_ncCamKlass = Read<mach_vm_address_t>(unity_base + NC_CAM_RVA, so2_task);
            g_ncDwyKlass = Read<mach_vm_address_t>(unity_base + NC_DWY_RVA, so2_task);
            g_ncVxcKlass = Read<mach_vm_address_t>(unity_base + NC_VXC_RVA, so2_task);
        g_ncMqyKlass = Read<mach_vm_address_t>(unity_base + NC_MQY_RVA, so2_task);
        g_ncYycKlass = Read<mach_vm_address_t>(unity_base + NC_YYC_RVA, so2_task);
        g_ncNwbKlass = Read<mach_vm_address_t>(unity_base + NC_NWB_RVA, so2_task);
        g_ncKpeKlass = Read<mach_vm_address_t>(unity_base + NC_KPE_RVA, so2_task);
        g_ncBqwKlass = Read<mach_vm_address_t>(unity_base + NC_BQW_RVA, so2_task);
        g_ncHhwKlass = Read<mach_vm_address_t>(unity_base + NC_HHW_RVA, so2_task);
            g_ncWorld = 0;
            g_ncWorldFound.store(0);
            g_ncCamLocked = false;
            g_ncCamNative = 0;
            g_ncStaticCam = 0;
        }
        if (g_ncJugKlass < 0x1000000 ||
            (g_ncYdeKlass < 0x1000000 && g_ncBwtKlass < 0x1000000) || g_ncCamKlass < 0x1000000) {
            goto CLEAR_BOXES;
        }

        // Static route: one pass over Unity's player loop yields both the world
        // and the managed Camera in a few hundred pointer reads, versus a
        // multi-gigabyte sweep. No scan and no cooldown, so a map change is
        // followed directly - the old candidate-list path only ever filled up
        // and then refused to look again, which is why the overlay could go
        // dead until it was relaunched.
        {
            mach_vm_address_t sw = 0;
            // The walk is a few hundred pointer reads across every runner, item
            // and service, and neither the world nor the camera changes faster
            // than a frame. Fixed 30 Hz left smoothness on the table on phones
            // that have the headroom, so the rate is picked from how long the
            // walk actually takes on THIS device:
            //
            //   walk <= 3 ms -> 120 Hz (8 ms)   roomy 120 Hz Pro and newer
            //   walk <= 6 ms -> 60 Hz  (16 ms)  most phones
            //   otherwise    -> 30 Hz  (33 ms)  keep the frame budget sane
            //
            // The walk must not eat the frame it runs on: 3 ms of an 8 ms
            // budget is under half, which is what leaves room for the rest of
            // the overlay. Slower walks drop to a rate where the cost is a
            // small fraction of the frame instead of competing with drawing.
            // Averaged over a second so one slow frame (a scene registering
            // hundreds of services) does not drop the rate for everyone.
            static uint64_t lastWalkUs = 0;
            static uint64_t walkAccumUs = 0;
            static uint64_t walkCount = 0;
            static unsigned walkIntervalUs = 33000;
            if (!NcProbeFresh() &&
            (lastWalkUs == 0 || NcNowUs() - lastWalkUs >= walkIntervalUs)) {
                mach_vm_address_t sc = 0;
                uint64_t t0 = NcNowUs();
                lastWalkUs = t0;
                if (NcStaticScene(unity_base, so2_task, &sw, &sc)) {
                    if (sw > 0x1000000 && NcValidChain(sw, so2_task)) {
                        world = sw;
                        g_ncWorld = sw;
                        g_ncWorldFound.store(sw);
                    }
                    // The camera is held across walks that come back empty. A
                    // scene can drop a service for a frame or two; clearing it
                    // on the first miss is what made the overlay blink out.
                    // Only a run of misses lets a stale camera go.
                    static int camMisses = 0;
                    if (sc > 0x1000000) {
                        g_ncStaticCam = sc;
                        camMisses = 0;
                    } else if (++camMisses > 90) {
                        g_ncStaticCam = 0;
                    }
                }
                walkAccumUs += NcNowUs() - t0;
                if (++walkCount >= 30) {   // retune about once a second
                    uint64_t avgUs = walkAccumUs / walkCount;
                    walkIntervalUs = (avgUs <= 3000u) ? 8000u
                                   : (avgUs <= 6000u) ? 16000u : 33000u;
                    walkAccumUs = 0;
                    walkCount = 0;
                }
            }
        }

        // 1.2.0 fallback: klass scan for the world and the native camera. The
        // static walk above depends on service TypeInfos that rotate every
        // build, so the scan is the safety net that actually finds them.
        if ((world < 0x1000000 || !g_ncStaticCam) && !NcProbeFresh()) {
            NcKickScan(so2_task, unity_base, g_ncYdeKlass, g_ncJugKlass,
                       g_ncCamKlass, g_ncVxcKlass);
        }

        // Cached world revalidation: klass still matches and chain alive.
        if (world < 0x1000000) world = g_ncWorld;
        if (world < 0x1000000 || !NcWorldIsWorld(world, so2_task) ||
            !NcValidChain(world, so2_task)) {
            world = 0;
        }
        if (world < 0x1000000) {
            uint64_t found = g_ncWorldFound.load();
            if (found > 0x1000000 && NcWorldIsWorld(found, so2_task) &&
                NcValidChain(found, so2_task)) {
                world = found;
                g_ncWorld = world;
            } else {
                g_ncWorldFound.store(0);
                // Losing the world means a map change or a round restart.
                //
                // The candidate list MUST be cleared here, not just the lock:
                // both camera-acquisition paths bail out while
                // g_ncCamCandCount is at the cap, so leaving stale candidates
                // from the previous map meant the new map's camera could never
                // be acquired - the overlay stayed dead until the app was
                // restarted. This is the "ESP does not come back after
                // re-joining a match" bug.
                g_ncCamLocked = false;
                g_ncCamNative = 0;
                // No scan. NcStaticScene retries every 33 ms and is the only
                // source; a blank overlay means the walk is not reaching the
                // world, which is one thing to fix rather than something to
                // paper over with a multi-gigabyte sweep.
            }
        }
        if (world < 0x1000000) {
            goto CLEAR_BOXES;
        }

        // A new world (map change / round restart) invalidates the locked native
        // camera. The working reference drops its camera-ready flag here so the
        // projection is re-acquired from the new scene instead of staying frozen
        // on the old camera's matrix.
        {
            static mach_vm_address_t lastWorld = 0;
            static bool lastLobby = false;
            if (world != lastWorld || g_ncWorldLobby != lastLobby) {
                lastWorld = world;
                lastLobby = g_ncWorldLobby;
                g_ncCamLocked = false;
                g_ncCamNative = 0;
            }
        }

        if (world > 0x1000000) { // 1.0.0: NetCode world (yde)
            // Rebuilding the snapshot tables costs ~260 reads. Off by default,
            // so skip it entirely rather than pay for tables nothing renders.
            //
            if (esp_name_enabled) NcReadSnapshotNames(world, so2_task);
            // Local player's actor id: world+0xC0 -> mwe transport -> +0xB0 ->
            // nfu actor, id byte at +0x13. This is the working reference's
            // localOwner chain. Match-world only: wep (the server world) has no
            // transport at +0xC0, and the reference skips the chain there, so
            // reading it would yield a bogus id and filter out the wrong player.
            if (!g_ncWorldLobby) {
                mach_vm_address_t transport = Read<mach_vm_address_t>(world + NC_W_TRANSPORT, so2_task);
                if (transport > 0x1000000) {
                    mach_vm_address_t actor = Read<mach_vm_address_t>(transport + NC_T_ACTOR, so2_task);
                    if (actor > 0x1000000) {
                        uint8_t aid = Read<uint8_t>(actor + NC_A_ID, so2_task);
                        if (aid) localOwner = aid;
                    }
                }
            }

#if 0 // 1.0.0 disabled: all memory writes off (Photon/PlayerController chains gone)
            if (esp_invisible && localPlayer > 0x1000000) {
                mach_vm_address_t weaponryController = Read<mach_vm_address_t>(localPlayer + 0x88, so2_task);
                if (weaponryController > 0x1000000)
                    Write<uint8_t>(weaponryController + 0x88, 10, so2_task);
            }

            if (esp_addscore && localPlayer > 0x1000000) {
                mach_vm_address_t photonPlayer = Read<mach_vm_address_t>(localPlayer + 0x160, so2_task);
                if (photonPlayer > 0x1000000) {
                    mach_vm_address_t props = Read<mach_vm_address_t>(photonPlayer + 0x38, so2_task);
                    if (props > 0x1000000) {
                        int size = Read<int>(props + 0x20, so2_task);
                        mach_vm_address_t entries = Read<mach_vm_address_t>(props + 0x18, so2_task);
                        if (entries > 0x1000000 && size > 0 && size <= 64) {
                            for (int i = 0; i < size; i++) {
                                mach_vm_address_t propkey = Read<mach_vm_address_t>(entries + 0x20 + 0x18 * i + 0x8, so2_task);
                                mach_vm_address_t propval = Read<mach_vm_address_t>(entries + 0x20 + 0x18 * i + 0x10, so2_task);
                                if (!propkey || !propval) continue;
                                int strLen = Read<int>(propkey + 0x10, so2_task);
                                if (strLen == 5) {
                                    uint64_t part1 = Read<uint64_t>(propkey + 0x14, so2_task);
                                    if (part1 == 0x0072006F00630073ULL) { // "scor"
                                        uint16_t part2 = Read<uint16_t>(propkey + 0x1C, so2_task);
                                        if (part2 == 0x0065) { // "e"
                                            Write<int>(propval + 0x10, 333, so2_task);
                                            break;
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            if (esp_rcs_enabled && localPlayer > 0x1000000) {
                mach_vm_address_t wc = Read<mach_vm_address_t>(localPlayer + 0x88, so2_task);
                if (wc > 0x1000000) {
                    mach_vm_address_t ctrl = Read<mach_vm_address_t>(wc + 0xA0, so2_task);
                    if (ctrl > 0x1000000) {
                        mach_vm_address_t gun = Read<mach_vm_address_t>(ctrl + 0x168, so2_task);
                        if (gun > 0x1000000) {
                            mach_vm_address_t rcp = Read<mach_vm_address_t>(gun + 0x158, so2_task);
                            if (rcp > 0x1000000) {
                                float rcs_h_val = esp_rcs_h;
                                float rcs_v_val = esp_rcs_v;

                                Write<float>(rcp + 0x10, rcs_h_val, so2_task);
                                Write<float>(rcp + 0x14, rcs_v_val, so2_task);

                                bool hasHValue = Read<bool>(rcp + 0x70, so2_task);
                                if (hasHValue) {
                                    int key_h = Read<int>(rcp + 0x74, so2_task);
                                    int valueAsInt_h = *reinterpret_cast<int*>(&rcs_h_val);
                                    int encoded_h = key_h ^ valueAsInt_h;
                                    Write<int>(rcp + 0x78, encoded_h, so2_task);
                                }
                                
                                bool hasVValue = Read<bool>(rcp + 0x64, so2_task);
                                if (hasVValue) {
                                    int key_v = Read<int>(rcp + 0x68, so2_task);
                                    int valueAsInt_v = *reinterpret_cast<int*>(&rcs_v_val);
                                    int encoded_v = key_v ^ valueAsInt_v;
                                    Write<int>(rcp + 0x6C, encoded_v, so2_task);
                                }
                            }
                        }
                    }
                }
            }

            if (esp_inf_ammo && localPlayer > 0x1000000) {
                mach_vm_address_t wc = Read<mach_vm_address_t>(localPlayer + 0x88, so2_task);
                if (wc > 0x1000000) {
                    mach_vm_address_t ctrl = Read<mach_vm_address_t>(wc + 0xA0, so2_task);
                    if (ctrl > 0x1000000) {
                        Write<int32_t>(ctrl + 0x120, 0,   so2_task);
                        Write<int32_t>(ctrl + 0x124, 999, so2_task);
                        Write<int32_t>(ctrl + 0x128, 0,   so2_task);
                        Write<int32_t>(ctrl + 0x12C, 999, so2_task);
                    }
                }
            }

            if (esp_no_spread && localPlayer > 0x1000000) {
                mach_vm_address_t wc = Read<mach_vm_address_t>(localPlayer + 0x88, so2_task);
                if (wc > 0x1000000) {
                    mach_vm_address_t ctrl = Read<mach_vm_address_t>(wc + 0xA0, so2_task);
                    if (ctrl > 0x1000000) {
                        mach_vm_address_t accData = Read<mach_vm_address_t>(ctrl + 0x228, so2_task);
                        if (accData > 0x1000000) {
                            Write<float>(accData + 0x10, 0.0f, so2_task);
                            Write<float>(accData + 0x14, 0.0f, so2_task);
                        }
                        Write<int32_t>(ctrl + 0x1F4, 0, so2_task);
                        Write<int32_t>(ctrl + 0x1F8, 0, so2_task);
                        Write<int32_t>(ctrl + 0x1FC, 0, so2_task);
                        Write<int32_t>(ctrl + 0x200, 0, so2_task);
                    }
                }
            }

            // AirJump (managed цепочка — вся из dump.cs от 16.09.2026):
            // PlayerController.DHHHCBDHDGDCAFH (CharacterController) @0x118
            // UnityEngine.Object.m_CachedPtr @0x10
            // MovementController.<FHHECAGEFDBDBDG> @0x98 -> translationParameters @0xA8
            //   -> jumpParameters @0x50 -> upwardSpeedDefualt @0x10
            // MovementController.translationData @0xB0 -> позиция @0x44
            // А climb/dump-факт: UnityEngine.CharacterController в dump.cs НЕ ИМЕЕТ полей
            // (только нативные проперти isGrounded/collisionFlags), поэтому оффсет
            // collisionFlags в нативном объекте ищем рантаймом: стоя ==4 (Below),
            // в воздухе ==0 (None). До лока ни одного native-write.
            if (esp_air_jump && localPlayer > 0x1000000) {
                // 1) Managed: высота прыжка (не зависит от версии Unity native)
                mach_vm_address_t mvAJ = Read<mach_vm_address_t>(localPlayer + 0x98, so2_task);
                float curYAJ = 0; bool haveYAJ = false;
                if (mvAJ > 0x1000000) {
                    mach_vm_address_t tpAJ = Read<mach_vm_address_t>(mvAJ + 0xA8, so2_task);
                    if (tpAJ > 0x1000000) {
                        mach_vm_address_t jpAJ = Read<mach_vm_address_t>(tpAJ + 0x50, so2_task);
                        if (jpAJ > 0x1000000) {
                            float curUp = Read<float>(jpAJ + 0x10, so2_task);
                            // только повышаем, настройку bunnyhop не режем
                            if (curUp > 0.01f && curUp < 4.0f)
                                Write<float>(jpAJ + 0x10, 4.5f, so2_task);
                        }
                    }
                    mach_vm_address_t tdAJ = Read<mach_vm_address_t>(mvAJ + 0xB0, so2_task);
                    if (tdAJ > 0x1000000) {
                        Vector3 pAJ = Read<Vector3>(tdAJ + 0x44, so2_task);
                        if (!(pAJ.x == 0 && pAJ.y == 0 && pAJ.z == 0)) { curYAJ = pAJ.y; haveYAJ = true; }
                    }
                }
                // 2) Native: поиск collisionFlags (кандидаты 0xB0..0xEC, шаг 4)
                mach_vm_address_t character = Read<mach_vm_address_t>(localPlayer + 0x118, so2_task);
                if (character > 0x1000000) {
                    mach_vm_address_t ptr = Read<mach_vm_address_t>(character + 0x10, so2_task);
                    if (ptr > 0x1000000) {
                        if (g_ajOff != 0) {
                            Write<int32_t>(ptr + g_ajOff, 4, so2_task);
                            int32_t rv = Read<int32_t>(ptr + g_ajOff, so2_task);
                            g_ajText = [NSString stringWithFormat:@"AJ LOCK 0x%X r=%d", g_ajOff, rv];
                        } else if (haveYAJ) {
                            if (!g_ajInitY) { g_ajLastY = curYAJ; g_ajInitY = true; }
                            if (fabsf(curYAJ - g_ajLastY) < 0.02f) {
                                g_ajStable++;
                                if (g_ajStable > 30) {
                                    int best = -1, bv = 0;
                                    for (int i = 0; i < 16; i++) {
                                        if (Read<int32_t>(ptr + 0xB0 + i * 4, so2_task) == 4) g_ajVotesG[i]++;
                                        if (g_ajVotesG[i] > bv && g_ajVotesA[i] > 20) { bv = g_ajVotesG[i]; best = i; }
                                    }
                                    if (best >= 0 && bv > 60) {
                                        g_ajOff = 0xB0 + best * 4;
                                        g_ajText = [NSString stringWithFormat:@"AJ LOCK 0x%X", g_ajOff];
                                    } else {
                                        g_ajText = [NSString stringWithFormat:@"AJ SCAN g:%d стой+прыгай", bv];
                                    }
                                } else {
                                    g_ajText = @"AJ SCAN: стой смирно...";
                                }
                            } else {
                                g_ajStable = 0;
                                for (int i = 0; i < 16; i++)
                                    if (Read<int32_t>(ptr + 0xB0 + i * 4, so2_task) == 0) g_ajVotesA[i]++;
                                g_ajText = @"AJ SCAN: прыгай...";
                            }
                            g_ajLastY = curYAJ;
                        } else {
                            g_ajText = @"AJ SCAN: нет позиции";
                        }
                    } else {
                        g_ajText = @"AJ ERR: no native ptr";
                    }
                } else {
                    g_ajText = @"AJ ERR: no character";
                }
            }

            if (esp_fast_knife && localPlayer > 0x1000000) {
                mach_vm_address_t wc = Read<mach_vm_address_t>(localPlayer + 0x88, so2_task);
                if (wc > 0x1000000) {
                    mach_vm_address_t ctrl = Read<mach_vm_address_t>(wc + 0xA0, so2_task);
                    if (ctrl > 0x1000000) {
                        mach_vm_address_t wp = Read<mach_vm_address_t>(ctrl + 0xA8, so2_task);
                        if (wp > 0x1000000) {
                            uint8_t weaponId = Read<uint8_t>(wp + 0x18, so2_task);
                            if (weaponId >= 70 && weaponId < 90) {
                                // KnifeParameters: _hitInterval @0x110, _hitIntervalSafe @0x14C
                                Write<float>(wp + 0x110, 0.01f, so2_task);
                                bool hasVal = Read<bool>(wp + 0x14C, so2_task);
                                if (hasVal) {
                                    int key = Read<int>(wp + 0x150, so2_task);
                                    float val = 0.01f;
                                    int valInt = *reinterpret_cast<int*>(&val);
                                    Write<int>(wp + 0x154, key ^ valInt, so2_task);
                                }
                            }
                        }
                    }
                }
            }

            if (esp_bunny_hop && localPlayer > 0x1000000) {
                mach_vm_address_t mv = Read<mach_vm_address_t>(localPlayer + 0x98, so2_task);
                if (mv > 0x1000000) {
                    mach_vm_address_t tp = Read<mach_vm_address_t>(mv + 0xA8, so2_task);
                    if (tp > 0x1000000) {
                        mach_vm_address_t jp = Read<mach_vm_address_t>(tp + 0x50, so2_task);
                        if (jp > 0x1000000) {
                            Write<float>(jp + 0x10, (float)esp_bhop_setting, so2_task);
                            Write<float>(jp + 0x60, (float)esp_bhop_setting, so2_task);
                        }
                    }
                    mach_vm_address_t td = Read<mach_vm_address_t>(mv + 0xB0, so2_task);
                    if (td > 0x1000000) {
                        Vector3 zero = {0,0,0};
                        Write<Vector3>(td + 0x68, zero, so2_task);
                    }
                }
            }

            if (esp_wallshot && localPlayer > 0x1000000) {
                mach_vm_address_t wc = Read<mach_vm_address_t>(localPlayer + 0x88, so2_task);
                if (wc > 0x1000000) {
                    mach_vm_address_t ctrl = Read<mach_vm_address_t>(wc + 0xA0, so2_task);
                    if (ctrl > 0x1000000) {
                        mach_vm_address_t gp = Read<mach_vm_address_t>(ctrl + 0xA8, so2_task);
                        if (gp > 0x1000000) {
                            // GunParameters: _hitRange @0x148, _armorPenetration @0x1A0, _penetrationPower @0x1A4
                            Write<float>(gp + 0x148, 99999.0f, so2_task);
                            Write<float>(gp + 0x1A0, 1.0f,     so2_task);
                            Write<int32_t>(gp + 0x1A4, 9999,   so2_task);
                            // Nullable<SafeFloat/Int> = {bool @X, salt @X+4, value @X+8}
                            // _armorPenetrationSafe @0x258
                            Write<uint8_t>(gp + 0x258, 1, so2_task);
                            int apSalt = Read<int>(gp + 0x25C, so2_task);
                            float apVal = 1.0f;
                            Write<int>(gp + 0x260, apSalt ^ *(int *)&apVal, so2_task);
                            // _penetrationPowerSafe @0x264
                            Write<uint8_t>(gp + 0x264, 1, so2_task);
                            int ppSalt = Read<int>(gp + 0x268, so2_task);
                            Write<int>(gp + 0x26C, ppSalt ^ 9999, so2_task);
                            // _hitRangeSafe @0x2DC
                            Write<uint8_t>(gp + 0x2DC, 1, so2_task);
                            int hrSalt = Read<int>(gp + 0x2E0, so2_task);
                            float hrVal = 99999.0f;
                            Write<int>(gp + 0x2E4, hrSalt ^ *(int *)&hrVal, so2_task);
                        }
                    }
                }
            }

            if (esp_fire_rate && localPlayer > 0x1000000) {
                mach_vm_address_t wc = Read<mach_vm_address_t>(localPlayer + 0x88, so2_task);
                if (wc > 0x1000000) {
                    mach_vm_address_t ctrl = Read<mach_vm_address_t>(wc + 0xA0, so2_task);
                    if (ctrl > 0x1000000) {
                        Write<int32_t>(ctrl + 0x108, 0, so2_task);
                        Write<int32_t>(ctrl + 0x10C, 0, so2_task);
                    }
                }
            }

            // Матрица вида — прямым чтением, как в рабочем примере на том же
            // движке: PlayerController +0xE8 (PlayerMainCamera) -> +0x20
            // (Camera) -> +0x10 (m_CachedPtr) -> +0xF0 (готовая матрица).
            // Прошлый P/V-скан эвристиками (0x10..0x800) мог лочиться не туда —
            // отсюда пустые боксы в воздухе. Прямой оффсет_scan не нужен.
            SO2_Matrix viewMatrix = {0};
            if (localPlayer > 0x1000000) {
                mach_vm_address_t v1 = Read<mach_vm_address_t>(localPlayer + 0xE8, so2_task);
                if (v1 > 0x1000000) {
                    mach_vm_address_t v2 = Read<mach_vm_address_t>(v1 + 0x20, so2_task);
                    if (v2 > 0x1000000) {
                        mach_vm_address_t v3 = Read<mach_vm_address_t>(v2 + 0x10, so2_task);
                        if (v3 > 0x1000000) {
                            viewMatrix = Read<SO2_Matrix>(v3 + 0xF0, so2_task);
                        }
                    }
                }
            }


#endif // 1.0.0 disabled: hacks + old viewmatrix + aim call end

            // Заливка включается сама по себе: бокс (обводка/стиль) не обязателен.
            BOOL drawBoxes = esp_box_enabled || esp_box_fill || esp_box_style != 0;
            // Обводка - отдельно от заливки: включённый Fill сам по себе
            // не должен тянуть за собой рамку.
            BOOL drawBoxStroke = esp_box_enabled || esp_box_style != 0;
            BOOL drawLines = esp_line_enabled;
            BOOL drawSkel  = esp_skeleton_enabled;

            if (!drawBoxes && !drawLines && !drawSkel && !esp_name_enabled && !esp_health_enabled && !esp_health_bar_enabled && !esp_weapon_enabled && !esp_weapon_icon_enabled && !aimbot_enabled) {
                [self clearAllBoxes];
                PastaWatermark(self.watermarkLabel);
                return;
            }

            // Один индекс вида на кадр: гонять четыре булева флага внутри
            // цикла по игрокам незачем, вид общий для всех.
            const int  boxStyle  = esp_box_style;
            const BOOL boxCorner = (boxStyle == 1);
            const BOOL boxTicks  = (boxStyle == 2);
            const BOOL box3d     = (boxStyle == 3);
            int validPlayers = 0;
            CGFloat w = self.bounds.size.width;
            CGFloat h = self.bounds.size.height;
            g_ncDbgW = (float)w; g_ncDbgH = (float)h;   // diagnostic: overlay size

            // 1.0.0: viewmodel write disabled (no arms-controller chain)

            for (UILabel *lbl in self.nameLabelPool) lbl.hidden = YES;
            NSUInteger nameLabelIdx = 0;
            for (UILabel *lbl in self.healthLabelPool) lbl.hidden = YES;
            NSUInteger hpLabelIdx = 0;
            for (UILabel *lbl in self.weaponLabelPool) lbl.hidden = YES;
            for (CAShapeLayer *l in self.hpBarLayerPool) l.path = nil;
            NSUInteger hpBarLayerIdx = 0;
            NSUInteger weaponLabelIdx = 0;
            NSUInteger weaponIconIdx = 0;

            UIBezierPath *boxPath         = [UIBezierPath bezierPath];
            UIBezierPath *boxFillPath     = [UIBezierPath bezierPath];
            UIBezierPath *boxOutlinePath  = [UIBezierPath bezierPath];
            UIBezierPath *linesPath       = [UIBezierPath bezierPath];
            UIBezierPath *lineOutlinePath = [UIBezierPath bezierPath];
            UIBezierPath *healthBarPath   = [UIBezierPath bezierPath];
            UIBezierPath *healthBarOutlinePath = [UIBezierPath bezierPath];
            UIBezierPath *skelPath     = [UIBezierPath bezierPath];
            UIBezierPath *snapPath     = [UIBezierPath bezierPath];

#if 0 // 1.0.0 disabled: local feet via move-controller gone
            Vector3 localFeet = {0, 0, 0};
            bool haveLocalFeet = false;
            if (drawBones) {
                mach_vm_address_t lmc = Read<mach_vm_address_t>(localPlayer + 0x98, so2_task);
                if (lmc > 0x1000000) {
                    mach_vm_address_t lmd = Read<mach_vm_address_t>(lmc + 0xB0, so2_task);
                    if (lmd > 0x1000000) {
                        Vector3 lf = Read<Vector3>(lmd + 0x44, so2_task);
                        if (!(lf.x == 0 && lf.y == 0 && lf.z == 0)) {
                            localFeet = lf;
                            haveLocalFeet = true;
                        }
                    }
                }
            }
#endif // 1.0.0 disabled: local feet end

            // Команда своего игрока — через тот же кэш свойств, что и у всех
            // остальных: один разбор словаря на кадр, дальше бесплатно.
            // 1.0.0: local side resolves after the entity list (owner match).
            int localTeam = 0;
            // Список игроков — тот же, что разобран для аима: один ReadBuf на
            // кадр вместо сисколла на каждый слот массива.
            // 1.0.0: jug entities from the world registry, one pass per frame.
            int playerCount = 0;
            const mach_vm_address_t *players = nullptr;
            if (NcBgEntSnapshot(&players, &playerCount)) {
                // The probe owns enumeration; using its copy keeps two threads
                // from walking the same list. It can be a frame old - who is
                // in the world changes far slower than that.
            } else {
                playerCount = NcEntities(world, g_ncJugKlass, so2_task);
                players = NcEntList();
            }
            if (localOwner) {
                for (int li = 0; li < playerCount; li++) {
                    if (NcOwner(players[li], so2_task) == localOwner) {
                        localSide = NcSide(players[li], so2_task);
                        break;
                    }
                }
            }
            localTeam = localSide;
            // Camera: lock a native candidate by projection, combine V*P.
            if (playerCount <= 0) {
                [self clearAllBoxes];
                PastaWatermark(self.watermarkLabel);
                return;
            }
            NcCamTick(so2_task, w, h);
            if (!g_ncCamLocked) {
                [self clearAllBoxes];
                PastaWatermark(self.watermarkLabel);
                return;
            }
            viewMatrix = g_ncVP;

            // Axiom-faithful 2D boxes for this frame (root Transform -> adaptive
            // box, under the camera start/end consistency gate). Fills g_axBox.
            NcAxiomBuildBoxes(players, playerCount, localOwner, localTeam, w, h, so2_task);

            for (int i = 0; i < playerCount; i++) {
                mach_vm_address_t player = players[i];
                if (player < 0x1000000) continue;
                // One shared fill per player per frame (boxes + aim) instead
                // of a syscall each per loop.
                const NcEC *ec = NcEntCached(player, so2_task);
                if (!ec) continue;
                if (localOwner && ec->owner == localOwner) {
                    // Diagnostic: the render camera sits at the local player's eye,
                    // so the CAM cp must be near this world position.
                    g_ncDbgLocal[0] = ec->pos.x; g_ncDbgLocal[1] = ec->pos.y; g_ncDbgLocal[2] = ec->pos.z;
                    g_ncDbgHasLocal = true;
                    continue; // self
                }

                if (esp_team_check && localTeam != 0) {
                    if (ec->side != 0 && ec->side == (uint8_t)localTeam) continue;
                }

                // Axiom root-Transform box: authoritative when present. Its
                // anchor is read live off the player's render-model Transform,
                // so it never depends on the network snapshot Vector3.
                const external_box::Box *axBox = NcAxiomBoxFor(player);
                // 1.0.0: position from entity parts (vaa -> List<jas> -> Transform)
                Vector3 pos = ec->pos;
                if (!axBox && pos.x == 0 && pos.y == 0 && pos.z == 0) continue;

                // Legacy fallback only (axBox absent): glue the box X/Z to the
                // visual model root (HIPS bone) - the same ground truth the
                // skeleton draws from. ec->pos (synced / part position) is a
                // reference point offset from the visual root by a fixed world
                // vector; that delta is what made the box slide off the model
                // when the camera turned. Only the horizontal anchor is swapped
                // - Y stays pos.y (the foot baseline the box height logic is
                // built on).
                if (!axBox) {
                    mach_vm_address_t hips = NcHipsTf(player, so2_task);
                    if (hips > 0x1000000) {
                        Vector3 hp = get_position_by_transform(hips, so2_task);
                        if (NcFinitePos(hp)) { pos.x = hp.x; pos.z = hp.z; }
                    }
                }

                // Скелет целиком нужен ТОЛЬКО когда его рисуют. Боксам нужна одна
                // высота головы, а полный разбор костей обходит список
                // частей, словарь костей и читает матрицу каждой кости -
                // ради одного числа это лишнее.
                NcSkeleton *sk = NULL;
                bool skOk = false;
                if (drawSkel) {
                    sk = NcSkeletonFor(player, so2_task, NcNowMs(), pos);
                    // Two bones already make one link - LEOLITE draws
                    // whatever projected, so a partial pose still shows
                    // instead of blinking out whole.
                    skOk = (sk && sk->live >= 2);
                }

                // The box stands on the FRESH player position (pos, read every
                // frame); only its HEIGHT comes from bones.
                //
                // X/Z and height both used to come from the skeleton, which
                // refreshes only every 70 ms. At 120 Hz that is eight frames drawn
                // on a stale pose, and the box judders. Bones now supply only
                // DELTAS, which change slowly (crouch, jump), so the lag is not
                // visible. Height accuracy is kept; motion is smooth.
                // Lite box: fixed standing height, ZERO bone reads. The skeleton
                // (dictionary walk + head transform) only runs when the
                // skeleton itself is being drawn - then the head comes from
                // it for free, since it is already resolved. Per-player box
                // cost is owner + side + one cached body-root position.
                Vector3 footPos = pos;
                Vector3 headPos = pos;
                if (skOk && sk->has[NC_BB_HEAD]) {
                    headPos.y = pos.y + (sk->pos[NC_BB_HEAD].y - pos.y) + 0.22f;
                } else {
                    headPos.y = pos.y + 1.75f;
                }
                // The head height is only re-read every 100 ms, so using it raw
                // would step the top edge of the box ten times a second. Ease
                // toward the target instead: the box then changes continuously,
                // which is what "floating" looks like. A 100 ms cache read
                // through a filter costs no extra reads.
                {
                    float target = headPos.y - pos.y;
                    float cur = NcSmoothHeadUp(player, target);
                    headPos.y = pos.y + cur;
                }
                if (skOk && sk->has[NC_BB_LFOOT] && sk->has[NC_BB_RFOOT]) {
                    // Ступни задают только высоту пола. X/Z остаются от pos.
                    float footY = (sk->pos[NC_BB_LFOOT].y <= sk->pos[NC_BB_RFOOT].y)
                                ? sk->pos[NC_BB_LFOOT].y : sk->pos[NC_BB_RFOOT].y;
                    footPos.y = pos.y + (footY - pos.y);
                }

                Vector3 screenFoot = WorldToScreen(footPos, viewMatrix, w, h);
                // The Axiom root-Transform box is authoritative when present:
                // never gate it on the legacy skeleton projection.
                if (!axBox && screenFoot.z <= 0.01f) continue;

                if (!g_ncDbgHasEnemy) {
                    // Diagnostic: first drawn enemy's anchor world pos + screen pos.
                    // Prefer the Axiom root Transform (the actual box anchor).
                    if (axBox) {
                        g_ncDbgWP[0] = axBox->rootWorld.x; g_ncDbgWP[1] = axBox->rootWorld.y; g_ncDbgWP[2] = axBox->rootWorld.z;
                        g_ncDbgSP[0] = axBox->rootScreenX; g_ncDbgSP[1] = axBox->rootScreenY; g_ncDbgSP[2] = axBox->depth;
                    } else {
                        g_ncDbgWP[0] = pos.x; g_ncDbgWP[1] = pos.y; g_ncDbgWP[2] = pos.z;
                        g_ncDbgSP[0] = screenFoot.x; g_ncDbgSP[1] = screenFoot.y; g_ncDbgSP[2] = screenFoot.z;
                    }
                    g_ncDbgHasEnemy = true;
                }

                // Отсев за краем экрана — ДЕШЁВЫЙ, по двум точкам, которые уже
                // посчитаны: ступни и голова. Раньше здесь отдельно
                // проектировалась приблизительная голова +1.67 м, то есть
                // лишний WorldToScreen на каждого игрока плюс расхождение с
                // настоящим верхом бокса. Отсев идёт только когда обе точки
                // ушли за один и тот же край с запасом 200 pt: у близкого
                // игрока ступни уходят под экран, а макушка ещё видна.
                if (!axBox) {
                    Vector3 screenHeadC = WorldToScreen(headPos, viewMatrix, w, h);
                    if (screenHeadC.z > 0.01f) {
                        const CGFloat edge = 200.0;
                        BOOL offLeft  = screenFoot.x < -edge    && screenHeadC.x < -edge;
                        BOOL offRight = screenFoot.x > w + edge && screenHeadC.x > w + edge;
                        BOOL offTop   = screenFoot.y < -edge    && screenHeadC.y < -edge;
                        if (offLeft || offRight || offTop) continue;
                    }
                }

                Vector3 screenHead = WorldToScreen(headPos, viewMatrix, w, h);
                if (axBox) {
                    // Keep snapline/names/health aligned with the Axiom box: the
                    // root projection is the foot, the box top is the head.
                    screenFoot = {axBox->rootScreenX, axBox->rootScreenY, axBox->depth};
                    screenHead = {axBox->rootScreenX, axBox->y, axBox->depth};
                }

                if (axBox || (screenHead.z > 0.01f && screenFoot.y > screenHead.y)) {
                    validPlayers++;
                    float bh = axBox ? axBox->h : (screenFoot.y - screenHead.y);

                    // Ширина статичная, ровно как была: половина высоты.
                    // Обмер по размаху костей убрали намеренно — бокс
                    // получался шире игрока и «разъезжался» в присяде.
                    float bw = axBox ? axBox->w : (bh / 2.0f);

                    if (drawBoxes) {
                        // Axiom-faithful rect when the root-Transform box is valid:
                        // adaptive height, 0.52 width, near-plane/size/viewport
                        // already checked by MakeAdaptive2DBox. Else the old path.
                        CGRect rect = axBox
                            ? CGRectMake(axBox->x, axBox->y, axBox->w, axBox->h)
                            : CGRectMake(screenHead.x - bw / 2.0f, screenHead.y, bw, bh);

                        // Snapline: from a fixed point on the screen to the top
                        // of the box. The origin is recomputed per player rather
                        // than hoisted out of the loop, so switching it in the
                        // menu takes effect on the very next frame.
                        if (esp_snapline) {
                            CGPoint from;
                            switch (esp_snapline_origin) {
                                case 1:  from = CGPointMake(w * 0.5f, 0.0f); break;
                                case 2:  from = CGPointMake(w * 0.5f, h);     break;
                                default: from = CGPointMake(w * 0.5f, h * 0.5f); break;
                            }
                            [snapPath moveToPoint:from];
                            [snapPath addLineToPoint:CGPointMake(CGRectGetMidX(rect), CGRectGetMinY(rect))];
                        }

                        if (esp_box_fill) {
                            [boxFillPath appendPath:[UIBezierPath bezierPathWithRect:rect]];
                        }

                        if (drawBoxStroke && box3d) {
                            float bw3d = 0.35f;
                            Vector3 p[8];
                            p[0] = {footPos.x - bw3d, footPos.y, footPos.z - bw3d};
                            p[1] = {footPos.x + bw3d, footPos.y, footPos.z - bw3d};
                            p[2] = {footPos.x + bw3d, footPos.y, footPos.z + bw3d};
                            p[3] = {footPos.x - bw3d, footPos.y, footPos.z + bw3d};

                            p[4] = {headPos.x - bw3d, headPos.y, headPos.z - bw3d};
                            p[5] = {headPos.x + bw3d, headPos.y, headPos.z - bw3d};
                            p[6] = {headPos.x + bw3d, headPos.y, headPos.z + bw3d};
                            p[7] = {headPos.x - bw3d, headPos.y, headPos.z + bw3d};

                            Vector3 sp[8];
                            bool allValid = true;
                            for (int i=0; i<8; i++) {
                                sp[i] = WorldToScreen(p[i], viewMatrix, w, h);
                                if (sp[i].z <= 0) allValid = false;
                            }

                            if (allValid) {
                                auto drawCube = [&](UIBezierPath *pth) {
                                    [pth moveToPoint:CGPointMake(sp[0].x, sp[0].y)]; [pth addLineToPoint:CGPointMake(sp[1].x, sp[1].y)];
                                    [pth addLineToPoint:CGPointMake(sp[2].x, sp[2].y)]; [pth addLineToPoint:CGPointMake(sp[3].x, sp[3].y)];
                                    [pth addLineToPoint:CGPointMake(sp[0].x, sp[0].y)];
                                    [pth moveToPoint:CGPointMake(sp[4].x, sp[4].y)]; [pth addLineToPoint:CGPointMake(sp[5].x, sp[5].y)];
                                    [pth addLineToPoint:CGPointMake(sp[6].x, sp[6].y)]; [pth addLineToPoint:CGPointMake(sp[7].x, sp[7].y)];
                                    [pth addLineToPoint:CGPointMake(sp[4].x, sp[4].y)];
                                    [pth moveToPoint:CGPointMake(sp[0].x, sp[0].y)]; [pth addLineToPoint:CGPointMake(sp[4].x, sp[4].y)];
                                    [pth moveToPoint:CGPointMake(sp[1].x, sp[1].y)]; [pth addLineToPoint:CGPointMake(sp[5].x, sp[5].y)];
                                    [pth moveToPoint:CGPointMake(sp[2].x, sp[2].y)]; [pth addLineToPoint:CGPointMake(sp[6].x, sp[6].y)];
                                    [pth moveToPoint:CGPointMake(sp[3].x, sp[3].y)]; [pth addLineToPoint:CGPointMake(sp[7].x, sp[7].y)];
                                };
                                drawCube(boxPath);
                                if (esp_box_outline) drawCube(boxOutlinePath);
                            } else {
                                [boxPath appendPath:[UIBezierPath bezierPathWithRect:rect]];
                                if (esp_box_outline) [boxOutlinePath appendPath:[UIBezierPath bezierPathWithRect:rect]];
                            }
                        } else {
                            // Стиль рисуется в hfs.mm — тем же кодом, каким
                            // рисуются исчезающие бокса-призраки.
                            HfsBoxStyle bst;
                            bst.ticks  = boxTicks;
                            bst.corner = boxCorner;
                            if (drawBoxStroke) {
                                HfsAppendBox2D(boxPath, rect, bst);
                                if (esp_box_outline) HfsAppendBox2D(boxOutlinePath, rect, bst);
                            }


                        }
                    }
                    
                    if (drawLines) {
                        [linesPath moveToPoint:CGPointMake(w / 2.0f, 0)];
                        [linesPath addLineToPoint:CGPointMake(screenHead.x, screenHead.y)];
                        if (esp_line_outline) {
                            [lineOutlinePath moveToPoint:CGPointMake(w / 2.0f, 0)];
                            [lineOutlinePath addLineToPoint:CGPointMake(screenHead.x, screenHead.y)];
                        }
                    }

                    if (esp_name_enabled) {
                        UILabel *nameLbl = nil;
                        if (nameLabelIdx < self.nameLabelPool.count) {
                            nameLbl = self.nameLabelPool[nameLabelIdx];
                        } else {
                            nameLbl = [[UILabel alloc] init];
                            nameLbl.userInteractionEnabled = NO;
                            [self addSubview:nameLbl];
                            [self.nameLabelPool addObject:nameLbl];
                        }
                        nameLabelIdx++;
                        

                        // 1.0.0: nickname via WorldBrowserData (bxd string).
                        NSString *nameStr = NcName(player, so2_task) ?: @"???";

                        // Имя за матч не меняется — пересобирать строку и мерить
                        // её каждый кадр незачем.
                        // 1.0.0: plain label (outline attrs live in disabled code).
                        if (LabelKeyChanged(nameLbl, nameStr)) {
                            nameLbl.font      = ESPLabelFont();
                            nameLbl.textColor = [UIColor whiteColor];
                            nameLbl.text      = nameStr;
                            [nameLbl sizeToFit];
                        }
                        nameLbl.center = CGPointMake(screenHead.x, screenHead.y - 10);
                        nameLbl.hidden = NO;
                    }

                    // 1.0.0: name branch re-enabled on bxd reader above
                    int hpVal = ec->hp;
                    if (hpVal > 100) hpVal = 100;
                    if (hpVal < 0) hpVal = 0;
                    float healthPercent = (float)hpVal / 100.0f;
                    float barTopY = screenFoot.y - (bh * healthPercent);
                    float barX = screenHead.x - bw/2.0f - 5;

                    if (esp_health_enabled) {
                        UILabel *hpLbl = nil;
                        if (hpLabelIdx < self.healthLabelPool.count) {
                            hpLbl = self.healthLabelPool[hpLabelIdx];
                        } else {
                            hpLbl = [[UILabel alloc] init];
                            hpLbl.userInteractionEnabled = NO;
                            [self addSubview:hpLbl];
                            [self.healthLabelPool addObject:hpLbl];
                        }
                        hpLabelIdx++;

                        NSString *hpStr = [NSString stringWithFormat:@"%d", hpVal];
                        if (LabelKeyChanged(hpLbl, hpStr)) {
                            hpLbl.font      = ESPLabelFont();
                            hpLbl.textColor = [UIColor whiteColor];
                            hpLbl.text      = hpStr;
                            [hpLbl sizeToFit];
                        }
                        
                        float textX = screenHead.x - bw/2.0f - hpLbl.frame.size.width/2.0f - 2;
                        if (esp_health_bar_enabled) {
                            textX -= 6; 
                            hpLbl.center = CGPointMake(textX, barTopY);
                        } else {
                            hpLbl.center = CGPointMake(textX, screenHead.y + hpLbl.frame.size.height/2.0f);
                        }
                        hpLbl.hidden = NO;
                    }

                    // Полоса — отдельный слой НА ИГРОКА: цвет зависит от HP
                    // самого игрока, а у одного CAShapeLayer цвет один на весь
                    // путь. Обводка (полный рост бокса) остаётся общей.
                    if (esp_health_bar_enabled) {
                        CGFloat bx1, by1, bx2, by2;
                        if (HfsBarGeom(screenHead.x - bw / 2.0f, screenFoot.y, bh, hpVal,
                                       &bx1, &by1, &bx2, &by2)) {
                            CAShapeLayer *barLayer = nil;
                            if (hpBarLayerIdx < self.hpBarLayerPool.count) {
                                barLayer = self.hpBarLayerPool[hpBarLayerIdx];
                            } else {
                                barLayer = [CAShapeLayer layer];
                                barLayer.fillColor = [UIColor clearColor].CGColor;
                                barLayer.lineWidth = 2.0;
                                [self.layer addSublayer:barLayer];
                                // Слой пула создан после init: сразу под secure-маску.
                                [self hideViewFromCapture:(BOOL)esp_screenshot_safe];
                                [self.hpBarLayerPool addObject:barLayer];
                            }
                            hpBarLayerIdx++;
                            barLayer.strokeColor = HfsBarStrokeColor().CGColor;
                            barLayer.path = [UIBezierPath bezierPath].CGPath;
                            UIBezierPath *one = [UIBezierPath bezierPath];
                            [one moveToPoint:CGPointMake(bx1, by1)];
                            [one addLineToPoint:CGPointMake(bx2, by2)];
                            barLayer.path = one.CGPath;
                        }
                        [healthBarOutlinePath moveToPoint:CGPointMake(barX, screenFoot.y)];
                        [healthBarOutlinePath addLineToPoint:CGPointMake(barX, screenFoot.y - bh)];
                    }

                    // Weapon text (1.0.0): name under the box. WeaponId is an
                    // opaque byte, so it is resolved through the mnw enum table.
                    // Лейбл оружия объявлен до обоих блоков: иконка садится под ним, когда
                    // текст включён, и должна видеть его положение.
                    UILabel *weaponLbl = nil;
                    if (esp_weapon_enabled) {
                        if (weaponLabelIdx < self.weaponLabelPool.count) {
                            weaponLbl = self.weaponLabelPool[weaponLabelIdx];
                        } else {
                            weaponLbl = [[UILabel alloc] init];
                            weaponLbl.userInteractionEnabled = NO;
                            [self addSubview:weaponLbl];
                            [self.weaponLabelPool addObject:weaponLbl];
                        }
                        weaponLabelIdx++;

                        NSString *weaponStr = NcWeaponName(NcWeaponId(player, so2_task));
                        if (weaponStr.length) {
                            if (LabelKeyChanged(weaponLbl, weaponStr)) {
                                weaponLbl.font      = ESPLabelFont();
                                weaponLbl.textColor = [UIColor whiteColor];
                                weaponLbl.text      = weaponStr;
                                [weaponLbl sizeToFit];
                            }
                            weaponLbl.center = CGPointMake(screenHead.x,
                                screenFoot.y + weaponLbl.frame.size.height/2.0f + 2);
                            weaponLbl.hidden = NO;
                        } else {
                            weaponLbl.hidden = YES;
                        }
                    }

                    // Weapon icon (1.0.0): the PNGs already live in the binary under
                    // assets/. Drawn under the box, to the left of the text when
                    // both are on so they do not sit on top of each other.
                    if (esp_weapon_icon_enabled) {
                        UIImage *icon = NcWeaponIcon(NcWeaponId(player, so2_task));
                        UIImageView *iconView = nil;
                        if (weaponIconIdx < self.weaponIconPool.count) {
                            iconView = self.weaponIconPool[weaponIconIdx];
                        } else {
                            iconView = [[UIImageView alloc] init];
                            iconView.userInteractionEnabled = NO;
                            iconView.contentMode = UIViewContentModeScaleAspectFit;
                            [self addSubview:iconView];
                            [self.weaponIconPool addObject:iconView];
                        }
                        weaponIconIdx++;
                        if (icon) {
                            if (iconView.image != icon) iconView.image = icon;
                            // Размер и посадка — из рабочего старого исходника
                            // (oldsrc esp.mm:1056-1062): 30x15, на 10 pt ниже
                            // стоп, а когда включён ещё и текст — под лейблом,
                            // иначе иконка ложится прямо на название.
                            iconView.frame = CGRectMake(0, 0, 30, 15);
                            CGFloat yIcon = screenFoot.y + 10;
                            if (esp_weapon_enabled && weaponLbl && !weaponLbl.hidden) {
                                yIcon = weaponLbl.center.y +
                                        weaponLbl.frame.size.height / 2.0f + 10;
                            }
                            iconView.center = CGPointMake(screenHead.x, yIcon);
                            iconView.hidden = NO;
                        } else {
                            iconView.hidden = YES;
                        }
                    }

                    // Skeleton (1.0.0): bones come from the character's bones
                    // dictionary, world positions from the shared native
                    // hierarchy. `sk` уже прочитан выше для бокса, здесь
                    // только проекция и обводка.
                    if (drawSkel) {
                        if (skOk) {
                            int from[32], to[32];
                            int nLinks = NcSkeletonLinks(sk, from, to, 32);
                            for (int bi = 0; bi < nLinks; bi++) {
                                // LEOLITE-style: any linked pair draws - length
                                // is already bounded per bone by the root check
                                // in NcAxiomValidate. Only the degenerate
                                // (collapsed to one point) link is skipped.
                                Vector3 pa = sk->pos[from[bi]], pb = sk->pos[to[bi]];
                                float sx = pa.x - pb.x, sy = pa.y - pb.y, sz = pa.z - pb.z;
                                float len2 = sx*sx + sy*sy + sz*sz;
                                if (len2 < 0.0004f) continue;
                                Vector3 a = WorldToScreen(pa, viewMatrix, w, h);
                                Vector3 b = WorldToScreen(pb, viewMatrix, w, h);
                                if (a.z <= 0.01f || b.z <= 0.01f) continue;
                                if (a.x < -w || a.x > 2*w || a.y < -h || a.y > 2*h) continue;
                                if (b.x < -w || b.x > 2*w || b.y < -h || b.y > 2*h) continue;
                                [skelPath moveToPoint:CGPointMake(a.x, a.y)];
                                [skelPath addLineToPoint:CGPointMake(b.x, b.y)];
                            }
                        }
                    }

                }
            }
            // Метка скрыта (playerCountLabel.hidden выставляется ниже), но текст
            // и замер всё равно считались каждый кадр. Считаем на изменении.
            // Local player's own weapon. The loop above `continue`s on self,
            // so nothing of theirs is ever drawn - which is right for boxes and
            // wrong for "what am I holding". Resolved from the same entity list,
            // keyed on the same actor id the rest of the ESP uses.
            if (esp_weapon_enabled && localOwner) {
                const mach_vm_address_t *ents = NcEntList();
                for (int i = 0; i < g_entCount; i++) {
                    mach_vm_address_t e = ents[i];
                    if (e < 0x1000000) continue;
                    if (NcOwner(e, so2_task) != localOwner) continue;
                    int myWpn = NcWeaponId(e, so2_task);
                    NSString *myStr = NcWeaponName(myWpn);
                    if (!myStr.length) break;

                    if (LabelKeyChanged(self.ownWeaponLabel, myStr)) {
                        self.ownWeaponLabel.text = myStr;
                        [self.ownWeaponLabel sizeToFit];
                    }
                    UIImage *ownIcon = NcWeaponIcon((uint8_t)myWpn);
                    if (ownIcon && self.ownWeaponIcon.image != ownIcon) {
                        self.ownWeaponIcon.image = ownIcon;
                    }
                    CGFloat lblW = self.ownWeaponLabel.frame.size.width;
                    CGFloat icoW = ownIcon ? 30.0f : 0.0f;
                    CGFloat gap = ownIcon ? 6.0f : 0.0f;
                    CGFloat totalW = lblW + gap + icoW;
                    CGFloat cx = w / 2.0f - totalW / 2.0f;
                    CGFloat cy = h - 44.0f;

                    self.ownWeaponLabel.center = CGPointMake(cx + lblW / 2.0f, cy);
                    self.ownWeaponLabel.hidden = NO;
                    if (ownIcon) {
                        self.ownWeaponIcon.frame = CGRectMake(0, 0, icoW, 15);
                        self.ownWeaponIcon.center = CGPointMake(cx + lblW + gap + icoW / 2.0f, cy);
                        self.ownWeaponIcon.hidden = NO;
                    }
                    break;
                }
            }

            // Aimbot, old-overlay style: one pass on this thread, right here,
            // reusing the entity list, the view matrix and the caches the box
            // loop just warmed (photon/hierarchy/skeleton caches hit, so the
            // scan costs almost no new reads). No second scan on the probe
            // queue: two threads hammering the same task port is what
            // stuttered the ESP with the aim on. The rig resolve is
            // TTL-cached and the pivots + writes are a handful of 16-byte
            // ops per frame - the same weight as the old aimingData writes.
            // Runs after the box loop so a skeleton the boxes already
            // resolved is reused rather than read twice.
            if (aimbot_enabled) {
                NcAimbotPass(so2_task, players, playerCount, localOwner,
                             viewMatrix, w, h);
            }

            // Ring on the bone being aimed at. Drawn from whatever the aim pass
            // picked this frame, same pass, so it cannot blink from a
            // cross-thread read - and a transient miss holds the last ring
            // 250 ms instead of hiding it.
            // Snapshot under the publish lock for tidiness.
            bool ringValid = false;
            Vector3 bp = {0, 0, 0};
            pthread_mutex_lock(&g_ncAimRingLock);
            ringValid = (aimbot_enabled && g_ncAimRingValid);
            if (ringValid) bp = g_ncAimRing;
            pthread_mutex_unlock(&g_ncAimRingLock);
            if (ringValid) {
                Vector3 sp = WorldToScreen(bp, viewMatrix, w, h);
                if (sp.z > 0.01f) {
                    const CGFloat rr = 6.0f;
                    CGRect rrRect = CGRectMake(sp.x - rr, sp.y - rr, rr * 2, rr * 2);
                    UIBezierPath *ringPath = [UIBezierPath bezierPathWithOvalInRect:rrRect];
                    self.aimRingLayer.path = ringPath.CGPath;
                    self.aimRingLayer.hidden = NO;
                } else {
                    self.aimRingLayer.hidden = YES;
                }
            } else {
                self.aimRingLayer.hidden = YES;
            }

            NSString *countStr = [NSString stringWithFormat:@"PastaWare | Players: %d", (int)validPlayers];
            if (LabelKeyChanged(self.playerCountLabel, countStr)) {
                self.playerCountLabel.text = countStr;
                [self.playerCountLabel sizeToFit];
            }
            self.playerCountLabel.hidden = NO;

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (false) { // 1.2.0 ESP-only: aim excluded, FOV circle never drawn (else hides it)
        // Круг перестраивается только когда реально поменялся радиус или размер
        // экрана: раньше path пересоздавался каждый кадр ради одной и той же
        // окружности, и CoreAnimation каждый раз перезаливала слой.
        static CGFloat lastRadius = -1, lastW = -1, lastH = -1;
        CGFloat radius = NcFovRadius();
        if (radius != lastRadius || w != lastW || h != lastH) {
            lastRadius = radius; lastW = w; lastH = h;
            CGPoint center = CGPointMake(w / 2.0f, h / 2.0f);
            CGRect circleRect = CGRectMake(center.x - radius, center.y - radius, radius*2, radius*2);
            UIBezierPath *circlePath = [UIBezierPath bezierPathWithOvalInRect:circleRect];
            self.fovCircleLayer.path        = circlePath.CGPath;
        }
        self.fovCircleLayer.hidden        = NO;
    } else {
        self.fovCircleLayer.hidden        = YES;
    }
    [CATransaction commit];
            [CATransaction begin];
            [CATransaction setDisableActions:YES];
            self.espBoxFillLayer.path     = (drawBoxes && esp_box_fill) ? boxFillPath.CGPath : nil;
            self.espBoxLayer.path         = drawBoxStroke ? boxPath.CGPath : nil;
            self.espBoxOutlineLayer.path  = (drawBoxStroke && esp_box_outline) ? boxOutlinePath.CGPath : nil;
            self.espLineLayer.path        = drawLines ? linesPath.CGPath : nil;
            self.espLineOutlineLayer.path = (drawLines && esp_line_outline) ? lineOutlinePath.CGPath : nil;
            self.espSkelLayer.path = drawSkel ? skelPath.CGPath : nil;
            self.espSnapLayer.path = (drawBoxes && esp_snapline) ? snapPath.CGPath : nil;

            // Полосы рисуются послойно, по одному слою на игрока.
            self.espHealthBarOutlineLayer.path = (esp_health_bar_enabled && esp_health_bar_outline) ? healthBarOutlinePath.CGPath : nil;
            // Без [CATransaction flush]: flush гонит транзакцию в render-server
            // синхронно, вне обычного коммита ранлупа, и на каждом кадре это
            // блокировка главного потока. Транзакция и так уходит в конце кадра.
            [CATransaction commit];

            // Show the CAM diagnostic on the WORKING path too. The failure paths
            // (game-not-found / CLEAR_BOXES) set g_ncDiag, but this success path
            // never did - so the watermark was invisible exactly when boxes drew,
            // and a device run could not report which camera locked. Use the
            // compact CAM line (gfd/cp/f), not the full ~200-char WALK string that
            // a single-line label truncates before the CAM part.
            g_ncDiag = NcCamDiag();
            PastaWatermark(self.watermarkLabel);
            return;
        }
    }

CLEAR_BOXES:
    [self clearAllBoxes];
    g_ncDiag = NcWalkDiag();
    PastaWatermark(self.watermarkLabel);

    self.playerCountLabel.textColor = [[UIColor greenColor] colorWithAlphaComponent:0.5];
    self.playerCountLabel.text      = @"PLAYERS: 0";
    self.playerCountLabel.hidden    = !self.isESPCountEnabled;
    self.noPlayersLabel.hidden      = YES;
}

// ─────────────────────────────────────────────────────────────────────
// Aimbot: точная поза камеры рендера + доворот на выбранную кость.
//
// Всё, что здесь используется, сверено с dump.cs (16.09.2026):
//   PlayerController +0x60  readonly CCEFHEDAGAGAGAG — сетевой state аима
//        0x10 byte GAAFDCHGAFCHDDG { TargetAngle = 0, DeltaAngle = 1 }
//        0x14 Vector3, 0x20 Vector2
//   PlayerController +0x80  AimController (TDI 1011)
//        +0x78 Transform FPSCamera     +0x80 Transform camTransform
//        +0x90 GCBFBEEACFCDEAB aimingData — это params-блок, не команда
//        +0xE0 CCEFHEDAGAGAGAG — второй инстанс того же state
//        +0x210 Quaternion, +0x1F8/+0x1FC float
//   PlayerController +0xE8  PlayerMainCamera (TDI 779)
//        +0x20 Camera (его нативный указатель = блок с P и V)
//        +0x38 Transform камеры, +0x40 MainCamera(CameraMovementController) +0xB0 Transform
//
// Углы — градусы, конвенция Unity: yaw вокруг +Y (0 — взгляд в +Z),
// pitch положительный вниз.
// ─────────────────────────────────────────────────────────────────────

#if 0 // 1.0.0 disabled: aim core + BipedMap (AimController/BipedMap chains gone)
static inline float AimWrap180(float a) {
    while (a >  180.0f) a -= 360.0f;
    while (a < -180.0f) a += 360.0f;
    return a;
}

// ═════════════════════════════════════════════════════════════════════
//  AIM CORE — доворот камеры на выбранную кость
//
//  Логика восстановлена по старой рабочей версии
//  (github.com/decetequsub67-gif/standoff-2-trollstore-external,
//  esp/drawing_view/esp.mm, runAimbot): она наводила точно, и её путь записи
//  проверен временем. Всё, что поверх неё было надстроено, убрано.
//
//  Как это работает:
//   1) Точка прицеливания — СЫРОЙ трансформ кости из BipedMap. Ни подъёма
//      пивота, ни подмены геометрией бокса: что прочиталось, в то и целимся.
//   2) Позиция камеры — трансформ камеры, AimController + 0x80. Если его нет,
//      берётся позиция из move-контроллера (игрок + 0x98 -> +0xB0 -> +0x44) —
//      тот же источник, по которому ESP рисует боксы.
//   3) Команда наведения пишется в три места сразу — по дампу угол живёт в
//      трёх разных структурах, и какая из них рабочая, видно только на
//      девайсе. Главная — CCEFHEDAGAGAGAG (AimController +0xE0, тот же
//      инстанс в PlayerController +0x60): +0x10 = TargetAngle(0), +0x14
//      Vector3 (pitch, yaw, 0). Это авторитетный сетевой state, режим
//      TargetAngle означает «абсолютный угол», поэтому отдача не копится.
//      Плюс две пары в aimingData (AimController +0x90) — как в старой версии.
//   4) Цель липкая: пока выбранный игрок в FOV и жив, аим не перепрыгивает
//      на соседа, который оказался чуть ближе к центру.
//
//  Чего здесь больше нет и почему:
//   - Кватерниона в AimController + 0x210: его писал только пробный сканер,
//     собственной роли в наведении у него нет.
//   - Фонового дозаписывателя углов по таймеру каждые 4 мс: он писал те же
//     поля, что и основной проход, и только размазывал команду по времени.
//   - Извлечения глаза камеры из view-матрицы. При расхождении с трансформом
//     камеры оно отдавало «данных нет», и аим не писал вообще ничего —
//     ни одного кадра. Отсюда и «не работает совсем».
//   - Сканера кандидатов с пробными записями: пробный шаг уходил прямо в
//     камеру и уводил прицел выше головы.
//   - Интегральной поправки на невязку: эта невязка — задержка кадра, а не
//     ошибка наведения, на движущейся цели она не обнуляется.
// ═════════════════════════════════════════════════════════════════════

// Прошлая цель. Пока она проходит все фильтры и остаётся в FOV, аим её не
// бросает: два игрока рядом с центром экрана иначе перекидывают прицел друг
// на друга каждый кадр, и он не наводится толком ни на одного.
static mach_vm_address_t g_aimStickyTarget = 0;

// Кость внутри цели — та же липкость, но по костям: пока выбранная кость ещё
// выгодна (близка к прицелу не хуже новой), аим её не меняет. Иначе голова и
// корпус на границе выбора перекидывали бы наводку каждый кадр. -1 — держать
// нечего. Разбор — в SelectAimBone.
static int g_aimStickyBone = -1;

// Во сколько раз новый кандидат должен быть ближе к центру, чтобы отобрать
// цель у текущей. 1.0 — липкости нет, прыжки как раньше.
#define AIM_STICKY_RATIO 1.6f

static void AimResetLoop(void) {
    g_aimStickyTarget = 0;
    g_aimStickyBone = -1;
}

// ── Кости BipedMap ────────────────────────────────────────────────────
//
// Таблица снята с дампа целиком: класс BipedMap (TypeDefIndex 760,
// dump.cs:28756) в Axlebolt.Standoff.Player, порядок полей — как в дампе.
// Раньше здесь лежали четыре оффсета руками (0x20/0x28/0x40/0x88), и это
// была единственная связь между кодом и игрой: одна опечатка — и аим молча
// наводится на чужую кость, по коду не видно. Теперь связь — таблица,
// её видно и её можно сверить с дампом построчно.
//
// Смещения идут подряд от 0x20 до 0x250 без дыр, поэтому весь массив
// указателей на трансформы читается ОДНИМ ReadBuf (см. DrawPlayerBones).
struct BipedBone {
    const char *name;
    uintptr_t   offset;
};

static const BipedBone kBipedBones[] = {
    { "Head",              0x20 }, { "Neck",              0x28 },
    { "Spine",             0x30 }, { "Spine1",            0x38 },
    { "Spine2",            0x40 }, { "LeftShoulder",      0x48 },
    { "LeftUpperarm",      0x50 }, { "LeftForearm",       0x58 },
    { "LeftHand",          0x60 }, { "RightShoulder",     0x68 },
    { "RightUpperarm",     0x70 }, { "RightForearm",      0x78 },
    { "RightHand",         0x80 }, { "Hip",               0x88 },
    { "LeftUpLeg",         0x90 }, { "LeftLeg",           0x98 },
    { "LeftFoot",          0xA0 }, { "LeftToeBase",       0xA8 },
    { "RightUpLeg",        0xB0 }, { "RightLeg",          0xB8 },
    { "RightFoot",         0xC0 }, { "RightToeBase",      0xC8 },
    { "LeftInHandIndex",   0xD0 }, { "LeftHandIndex1",    0xD8 },
    { "LeftHandIndex2",    0xE0 }, { "LeftHandIndex3",    0xE8 },
    { "LeftHandIndex4",    0xF0 }, { "LeftInHandMiddle",  0xF8 },
    { "LeftHandMiddle1",   0x100 }, { "LeftHandMiddle2",  0x108 },
    { "LeftHandMiddle3",   0x110 }, { "LeftHandMiddle4",  0x118 },
    { "LeftInHandPinky",   0x120 }, { "LeftHandPinky1",   0x128 },
    { "LeftHandPinky2",    0x130 }, { "LeftHandPinky3",   0x138 },
    { "LeftHandPinky4",    0x140 }, { "LeftInHandRing",   0x148 },
    { "LeftHandRing1",     0x150 }, { "LeftHandRing2",    0x158 },
    { "LeftHandRing3",     0x160 }, { "LeftHandRing4",    0x168 },
    { "LeftInHandThumb",   0x170 }, { "LeftHandThumb1",   0x178 },
    { "LeftHandThumb2",    0x180 }, { "LeftHandThumb3",   0x188 },
    { "RightInHandIndex",  0x190 }, { "RightHandIndex1",  0x198 },
    { "RightHandIndex2",   0x1A0 }, { "RightHandIndex3",  0x1A8 },
    { "RightHandIndex4",   0x1B0 }, { "RightInHandMiddle",0x1B8 },
    { "RightHandMiddle1",  0x1C0 }, { "RightHandMiddle2", 0x1C8 },
    { "RightHandMiddle3",  0x1D0 }, { "RightHandMiddle4", 0x1D8 },
    { "RightInHandPinky",  0x1E0 }, { "RightHandPinky1",  0x1E8 },
    { "RightHandPinky2",   0x1F0 }, { "RightHandPinky3",  0x1F8 },
    { "RightHandPinky4",   0x200 }, { "RightInHandRing",  0x208 },
    { "RightHandRing1",    0x210 }, { "RightHandRing2",  0x218 },
    { "RightHandRing3",    0x220 }, { "RightHandRing4",  0x228 },
    { "RightInHandThumb",  0x230 }, { "RightHandThumb1",  0x238 },
    { "RightHandThumb2",   0x240 }, { "RightHandThumb3",  0x248 },
    { "WeaponContainer",   0x250 }
};
#define BIPED_BONE_COUNT ((int)(sizeof(kBipedBones) / sizeof(kBipedBones[0])))

// Индексы в kBipedBones для всего, что дальше по коду нужно по имени.
enum {
    BB_HEAD = 0, BB_NECK, BB_SPINE, BB_SPINE1, BB_SPINE2,
    BB_LSHOULDER, BB_LUPPERARM, BB_LFOREARM, BB_LHAND,
    BB_RSHOULDER, BB_RUPPERARM, BB_RFOREARM, BB_RHAND,
    BB_HIP, BB_LUPLEG, BB_LLEG, BB_LFOOT, BB_LTOE,
    BB_RUPLEG, BB_RLEG, BB_RFOOT, BB_RTOE
};

// Пункт меню -> кость BipedMap.
//
// Порядок обязан совпадать с сеткой костей в tt.mm (buildAimPage) — индекс
// пункта там и индекс кости здесь это одно и то же число. Менять их можно
// только парой.
//
// В меню осталось три пункта: голова, шея, корпус. Первые три номера не
// сдвинуты: в конфиге сохранён именно этот номер, и перестановка сменила бы
// смысл уже сохранённой настройки. Поэтому «Body» — это по-прежнему Spine2 из
// дампа (0x40, верх груди), как раньше назывался «Chest». Разметка остальных
// костей оставлена закомментированной: она вернётся в работу, если набор
// пунктов в меню когда-нибудь вернут.
static int AimMenuToBone(int menuIdx) {
    switch (menuIdx) {
        case 0:  return BB_HEAD;       // 0x20
        case 1:  return BB_NECK;       // 0x28
        case 2:  return BB_SPINE2;     // 0x40 — верх груди, прежний «Chest»
        // case 3:  return BB_HIP;        // 0x88
        // case 4:  return BB_SPINE1;     // 0x38
        // case 5:  return BB_SPINE;      // 0x30
        // case 6:  return BB_LUPPERARM;  // 0x50
        // case 7:  return BB_RUPPERARM;  // 0x70
        // case 8:  return BB_LLEG;       // 0x98
        // case 9:  return BB_RLEG;       // 0xB8
        // case 10: return BB_LFOOT;      // 0xA0
        // case 11: return BB_RFOOT;      // 0xC0
        default: return BB_HEAD;
    }
}

// ── Как дойти до BipedMap ─────────────────────────────────────────────
//
// Путь не выбирается по бумаге, а проверяется на месте, и на то есть причина.
//
// Где BipedMap может лежать — из дампа 16.09.2026 известно:
//   Controller + 0x30 — есть у каждого контроллера игрока (dump.cs:29100);
//   PlayerCharacterView + 0x48 — backing field свойства (dump.cs:29663);
//   PlayerCharacterView лежит на PlayerController в 0x48, 0x50 и 0xD0.
//
// А вот какой из них заполнен у чужого игрока и КАКАЯ это карта — дамп не
// говорит. Controller.BipedMap заполняется и картой персонажа, и картой рук:
// заполняет его общий виртуальный метод Controller.FEDDCAFFGFGGBAD
// (dump.cs:29211), но WeaponryController переопределяет
// PrepareArmsBipedMap (dump.cs:31572), а
// карта рук строится из "Player/PlayerArms" (dump.cs:31013) — это отдельный
// скелет, а не скелет персонажа. Тела геттеров в дамп не попадают, поэтому ни
// один из семи путей нельзя назвать верным по бумаге. Три коммита подряд
// выбирали путь статически и на девайсе не заработали ни разу.
//
// Отсюда: перебираем пути и принимаем тот, из которого кость реально
// оказывается у этого игрока. Проверка — по самому скелету, а не по
// указателю: указатель на карту рук выглядит так же валидно, как на карту
// персонажа, и именно на этом сломался предыдущий вариант.
//
//   |Head - RightFoot| — рост персонажа, 1.2..2.2 м. Свойство скелета, не
//                        зависит от точки отсчёта;
//   Head рядом со ступнями игрока — их ESP берёт по
//                        player + 0x98 -> +0xB0 -> +0x44, и это единственное
//                        звено цепочки, про которое известно, что оно живое.
//
// Карта рук этот тест не проходит: ног у неё нет, голова стоит у оружия.
// Общая префаб-карта тоже не проходит: её кости висят в начале координат.
//
// Результат (в том числе отрицательный) запоминается на кадр — иначе разные
// кости одного игрока разрешились бы из разных карт и скелет получился бы
// сшитым из двух.
struct BipedSource {
    uintptr_t owner;   // поле PlayerController, в котором лежит контроллер
    uintptr_t biped;   // смещение BipedMap внутри этого контроллера
};

// Порядок — только для скорости, на корректность не влияет: принимается
// первый прошедший проверку. Впереди проверенный путём из рабочего примера
// на том же движке: PlayerController +0x48 (PlayerCharacterView
// HGFGEAHHEFGBFAE) -> +0x48 (BipedMap). Остальные — запасные.
static const BipedSource kBipedSources[] = {
    { 0x48, 0x48 },   // PlayerCharacterView HGFGEAHHEFGBFAE — путь из примера
    { 0xD0, 0x48 },   // PlayerCharacterView <FGCFECBGGFGEACE>k__BackingField
    { 0x50, 0x48 },   // PlayerCharacterView HAAGGEHCDAADCCF
    { 0x98, 0x30 },   // MovementController  -> Controller.BipedMap
    { 0x80, 0x30 },   // AimController
    { 0x90, 0x30 },   // MecanimController
    { 0x88, 0x30 },   // WeaponryController — карта рук, доходит последней
};
#define BIPED_SOURCE_COUNT ((int)(sizeof(kBipedSources) / sizeof(kBipedSources[0])))

#define BIPED_MIN_RISE     0.35f  // насколько голова должна быть выше ступни
#define BIPED_MAX_HEIGHT   2.2f   // рост скелета, м
#define BIPED_MAX_OFFSET   3.0f   // насколько голова может отстоять от ступней

static inline float Dist2(const Vector3 &a, const Vector3 &b) {
    float dx = a.x - b.x, dy = a.y - b.y, dz = a.z - b.z;
    return dx*dx + dy*dy + dz*dz;
}

static inline bool IsZeroVec(const Vector3 &v) {
    return v.x == 0.0f && v.y == 0.0f && v.z == 0.0f;
}

static Vector3 BoneWorldPos(mach_vm_address_t biped, int boneIdx, task_t task) {
    mach_vm_address_t t = Read<mach_vm_address_t>(biped + kBipedBones[boneIdx].offset, task);
    if (t < 0x1000000) return {0,0,0};
    return get_position_by_transform(t, task);
}

// Ступни игрока — та же цепочка, по которой ESP берёт позицию бокса.
static bool PlayerFeet(mach_vm_address_t player, Vector3 *out, task_t task) {
    if (player < 0x1000000) return false;

    mach_vm_address_t mc = Read<mach_vm_address_t>(player + 0x98, task);
    if (mc < 0x1000000) return false;

    mach_vm_address_t md = Read<mach_vm_address_t>(mc + 0xB0, task);
    if (md < 0x1000000) return false;

    Vector3 p = Read<Vector3>(md + 0x44, task);
    if (IsZeroVec(p)) return false;

    *out = p;
    return true;
}

// Живой ли скелет за этим указателем. Вызывается только при промахе кэша,
// поэтому две-три позиции на проверку — нормально.
//
// Было: требовались И голова, И правая ступня из скелета (BB_RFOOT). Если
// ступня не читалась (куллинг/LOD/дальность — трансформ висит нулями),
// весь скелет отвергался целиком, BipedForPlayer возвращал 0, точка наведения
// (сейчас это SelectAimBone) падала в откат на ступни — красный кружок уходил
// в низ бокса, а аим целился из земли в землю и визуально уходил выше головы,
// особенно по сидящему (там промах по вертикали заметнее всего).
//
// Стало: признак жизни — голова из скелета рядом со ступнями из
// translationData (та же цепочка, по которой ESP рисует боксы).
//   head.y выше feet.y + порог (тело в любой позе, включая глубокий присяд);
//   голова не выше 2.2 м над ступнями и не дальше 3 м (чужой/стухший скелет).
// Карта рук (Player/PlayerArms) этот тест не проходит: её «голова» висит на
// высоте оружия, а не над ступнями игрока.
// Кость ступни из скелета больше не требуется: её отсутствие теперь не
// хоронит весь скелет. Если translationData не прочитались (haveFeet == false),
// откатываемся на старую пару голова-ступня из скелета.
// outHead — позиция головы, которую эта же проверка и так считает. Отдаётся
// наружу, чтобы BipedForPlayer положил её в кэш: иначе вызывающий
// (GetBonePosition для BB_HEAD) обходил бы ту же цепочку родителей вторым
// проходом, ~25 сисколлов на игрока за кадр впустую.
static bool BipedAlive(mach_vm_address_t biped, const Vector3 &feet,
                       bool haveFeet, task_t task, Vector3 *outHead) {
    Vector3 head = BoneWorldPos(biped, BB_HEAD, task);
    if (outHead) *outHead = head;
    if (IsZeroVec(head)) return false;

    if (haveFeet) {
        // Глубокий присяд: голова ~0.9-1.1 м над землёй. Порог 0.25 м держит
        // и стоящего, и сидящего, но режет карту рук (там подъёма нет).
        if (head.y < feet.y + 0.25f) return false;
        if (head.y > feet.y + BIPED_MAX_HEIGHT) return false;
        if (Dist2(head, feet) > BIPED_MAX_OFFSET * BIPED_MAX_OFFSET) return false;
        return true;
    }

    Vector3 foot = BoneWorldPos(biped, BB_RFOOT, task);
    if (IsZeroVec(foot)) return false;

    if (head.y - foot.y < BIPED_MIN_RISE) return false;

    float h2 = Dist2(head, foot);
    if (h2 > BIPED_MAX_HEIGHT * BIPED_MAX_HEIGHT) return false;

    return true;
}

struct BipedCache {
    mach_vm_address_t player;
    mach_vm_address_t biped;   // 0 — ни один путь не дал живого скелета
    uint64_t          frame;
};
static BipedCache g_bipedCache[PHOTON_SLOTS];

// BipedMap игрока на текущий кадр. 0 — скелет не разрешился ни одним путём.
static mach_vm_address_t BipedForPlayer(mach_vm_address_t player, task_t task) {
    if (player < 0x1000000) return 0;

    BipedCache *slot = &g_bipedCache[(player >> 4) % PHOTON_SLOTS];
    if (slot->player == player && slot->frame == g_photonFrame)
        return slot->biped;

    Vector3 feet = {0,0,0};
    bool haveFeet = PlayerFeet(player, &feet, task);

    mach_vm_address_t found = 0;
    Vector3 foundHead = {0,0,0};
    for (int i = 0; i < BIPED_SOURCE_COUNT && !found; i++) {
        mach_vm_address_t owner = Read<mach_vm_address_t>(player + kBipedSources[i].owner, task);
        if (owner < 0x1000000) continue;

        mach_vm_address_t biped = Read<mach_vm_address_t>(owner + kBipedSources[i].biped, task);
        if (biped < 0x1000000) continue;

        Vector3 head = {0,0,0};
        if (BipedAlive(biped, feet, haveFeet, task, &head)) {
            found     = biped;
            foundHead = head;
        }
    }

    // Голова уже прочитана — кладём её в кэш костей текущего кадра. Когда
    // скелет не разрешился, кладём нули: ровно то, что вернул бы
    // GetBonePosition на нулевом BipedMap, только без повторного обхода.
    BonePosCacheSeed(player, BB_HEAD, found ? foundHead : Vector3{0,0,0});

    slot->player = player;
    slot->biped  = found;
    slot->frame  = g_photonFrame;
    return found;
}

// Позиция кости считается один раз на кадр. В одном кадре её спрашивают оба
// потребителя — верх бокса ESP и отбор цели аима, — и при выбранной голове это
// два одинаковых обхода цепочки родителей, ~20 чтений каждый. Кэш прямой,
// ключ — (игрок, кость, кадр): кадр сдвигается PhotonBeginFrame, поэтому
// прошлый кадр в него не попадает. На 64 слота при десятке игроков коллизий
// практически нет, а промах стоит ровно одного обхода — как и раньше.
#define BONE_POS_SLOTS 64

struct BonePosCache {
    mach_vm_address_t player;
    uint64_t          frame;
    int               boneIdx;
    Vector3           pos;
};
static BonePosCache g_bonePosCache[BONE_POS_SLOTS];

static inline BonePosCache *BonePosSlot(mach_vm_address_t player, int boneIdx) {
    return &g_bonePosCache[((player >> 4) ^ (uint64_t)(boneIdx * 131)) & (BONE_POS_SLOTS - 1)];
}

static inline bool BonePosHit(const BonePosCache *slot, mach_vm_address_t player, int boneIdx) {
    return slot->frame == g_photonFrame && slot->player == player && slot->boneIdx == boneIdx;
}

// Кладёт уже прочитанную позицию в слот текущего кадра. Зовётся из
// BipedForPlayer (см. объявление выше) — единственный потребитель этой
// записи снаружи, и он отдаёт ровно ту кость, которую сам и обошёл.
static inline void BonePosCacheSeed(mach_vm_address_t player, int boneIdx, Vector3 pos) {
    if (boneIdx < 0 || boneIdx >= BIPED_BONE_COUNT) return;
    BonePosCache *slot = BonePosSlot(player, boneIdx);
    slot->player  = player;
    slot->boneIdx = boneIdx;
    slot->frame   = g_photonFrame;
    slot->pos     = pos;
}

static Vector3 GetBonePosition(mach_vm_address_t player, int boneIdx, task_t task) {
    if (boneIdx < 0 || boneIdx >= BIPED_BONE_COUNT) return {0,0,0};

    BonePosCache *slot = BonePosSlot(player, boneIdx);
    if (BonePosHit(slot, player, boneIdx)) return slot->pos;

    mach_vm_address_t bipedMap = BipedForPlayer(player, task);

    // BipedForPlayer проверяет живость скелета по голове, и для BB_HEAD он уже
    // положил её в этот же слот. Без повторной проверки кэша обход цепочки
    // родителей шёл бы второй раз — на ровном месте, каждый кадр, на игрока.
    if (BonePosHit(slot, player, boneIdx)) return slot->pos;

    Vector3 p = bipedMap ? BoneWorldPos(bipedMap, boneIdx, task) : Vector3{0,0,0};

    slot->player  = player;
    slot->boneIdx = boneIdx;
    slot->frame   = g_photonFrame;
    slot->pos     = p;
    return p;
}

// ── Точка наведения: ближайшая из выбранных костей ────────────────────
//
// В меню можно держать выбранными несколько костей (маска aimbot_bone_mask), и
// аим берёт из них ту, что ближе всех к прицелу. Меряем по экрану, а не в
// метрах: игрок в двух шагах сбоку и игрок в тридцати метрах прямо — в метрах
// ближе первый, а его кость может уехать за край экрана. Аим наводит по
// экрану, по экрану и выбираем.
//
// СТРОГО кости из BipedMap, без фаллбэков: что прочиталось, в то и целимся
// (без подъёмов, без feet+высота, без ступней). Ни одна выбранная кость не
// прочиталась — точки нет, игрока для аима нет и кружка на экране нет.
// Никаких оценок: иначе кружок врал бы, стоя не на кости.
//
// Одна функция на наведение и на красный кружок, поэтому разойтись они не
// могут: кружок рисуется ровно там, куда считается угол.
struct AimBone {
    Vector3 world;    // кость в мире — по ней считается угол
    Vector3 screen;   // она же на экране, z > 0
    bool    valid;

    AimBone() : valid(false) {}
    AimBone(Vector3 w, Vector3 s) : world(w), screen(s), valid(true) {}
};

// Выбранная кость держится, пока новая не окажется заметно ближе к прицелу
// (см. g_aimStickyBone выше): на границе выбора наводка иначе дёргалась бы
// между головой и корпусом каждый кадр.
#define AIM_BONE_STICKY_PX 8.0f   // на сколько пикселей новая кость должна быть ближе

static AimBone SelectAimBone(mach_vm_address_t player, task_t task,
                             SO2_Matrix viewMatrix, CGFloat w, CGFloat h) {
    AimBone best;
    AimBone sticky;
    float bestDist = FLT_MAX;
    float stickyDist = FLT_MAX;
    int   bestIdx = -1;

    const float cx = (float)w / 2.0f;
    const float cy = (float)h / 2.0f;
    const int mask = aimbot_bone_mask & AIM_BONE_ALL;

    for (int i = 0; i < AIM_BONE_MENU_COUNT; i++) {
        if (!(mask & (1 << i))) continue;

        Vector3 p = GetBonePosition(player, AimMenuToBone(i), task);
        if (IsZeroVec(p)) continue;

        Vector3 sp = WorldToScreen(p, viewMatrix, w, h);
        if (sp.z <= 0) continue;

        float dx = sp.x - cx, dy = sp.y - cy;
        float d = sqrtf(dx*dx + dy*dy);

        if (d < bestDist) {
            bestDist = d;
            bestIdx  = i;
            best     = AimBone(p, sp);
        }
        if (i == g_aimStickyBone) {
            stickyDist = d;
            sticky     = AimBone(p, sp);
        }
    }

    if (sticky.valid && best.valid && stickyDist <= bestDist + AIM_BONE_STICKY_PX)
        return sticky;                      // g_aimStickyBone уже равен этой кости
    g_aimStickyBone = best.valid ? bestIdx : -1;
    return best;
}

// ── Отрисовка скелета ─────────────────────────────────────────────────
//
// Смещения — из той же таблицы kBipedBones, что и аим. Рисуется ровно то, по
// чему аим считает угол, поэтому картинка и наводка не могут разъехаться.
//
// Указатели на трансформы идут подряд от 0x20 до 0x250, без дыр, — поэтому
// весь массив читается ОДНИМ ReadBuf (0x230 = 560 байт) вместо семидесяти
// отдельных Read<T>. Семьдесят сисколлов на игрока за кадр — это и была бы
// просадка FPS.
#define BIPED_SLOT_BYTES (kBipedBones[BIPED_BONE_COUNT - 1].offset + 8 - kBipedBones[0].offset)

// Хребет и конечности — то, что вообще читаемо на экране. Кисти рук (пальцы,
// 0xD0..0x248) в скелет не идут: это ещё полсотни костей, каждая — обход
// цепочки родителей. Таблица их знает, отрисовка — нет.
static const int kBoneEdges[][2] = {
    {BB_HEAD, BB_NECK}, {BB_NECK, BB_SPINE2},
    {BB_SPINE2, BB_SPINE1}, {BB_SPINE1, BB_SPINE}, {BB_SPINE, BB_HIP},
    {BB_SPINE2, BB_LSHOULDER}, {BB_LSHOULDER, BB_LUPPERARM},
    {BB_LUPPERARM, BB_LFOREARM}, {BB_LFOREARM, BB_LHAND},
    {BB_SPINE2, BB_RSHOULDER}, {BB_RSHOULDER, BB_RUPPERARM},
    {BB_RUPPERARM, BB_RFOREARM}, {BB_RFOREARM, BB_RHAND},
    {BB_HIP, BB_LUPLEG}, {BB_LUPLEG, BB_LLEG}, {BB_LLEG, BB_LFOOT}, {BB_LFOOT, BB_LTOE},
    {BB_HIP, BB_RUPLEG}, {BB_RUPLEG, BB_RLEG}, {BB_RLEG, BB_RFOOT}, {BB_RFOOT, BB_RTOE}
};
#define BONE_EDGE_COUNT ((int)(sizeof(kBoneEdges) / sizeof(kBoneEdges[0])))

// Сколько костей рисуем: всё до RightToeBase включительно (0xC8), то есть
// первые 22 записи таблицы. Хвост kBipedBones — кисти.
#define BONE_DRAW_COUNT 22

static void DrawPlayerBones(mach_vm_address_t player, Vector3 feet,
                            SO2_Matrix viewMatrix, CGFloat w, CGFloat h,
                            task_t task, UIBezierPath *bonePath,
                            UIBezierPath *aimPath,
                            bool isAimTarget) {
    // Кружок рисуется ДО выхода по скелету. Раньше выход стоял первым, и когда
    // скелет не разрешался, метка исчезала вместе с ним — хотя аим в этот
    // момент продолжал работать по корпусу, и наоборот, метка пропадала ровно
    // там, где она нужнее всего: когда что-то сломалось.
    if (isAimTarget) {
        // Ровно та точка, которую аим берёт за цель: та же функция, что считает
        // угол выстрела, поэтому разойтись с наведением не может.
        // Только честные кости: ни одна из выбранных не прочиталась — кружка
        // нет, рисовать нечего.
        AimBone aim = SelectAimBone(player, task, viewMatrix, w, h);
        if (!aim.valid) return;
        [aimPath appendPath:[UIBezierPath bezierPathWithArcCenter:CGPointMake(aim.screen.x, aim.screen.y)
                                                          radius:4.0
                                                      startAngle:0.0
                                                        endAngle:(CGFloat)(M_PI * 2.0)
                                                       clockwise:YES]];
    }

    mach_vm_address_t biped = BipedForPlayer(player, task);
    if (!biped) return;

    mach_vm_address_t slots[BIPED_BONE_COUNT];
    if (!ReadBuf(biped + kBipedBones[0].offset, slots, BIPED_SLOT_BYTES, task)) return;

    Vector3 boneScreen[BONE_DRAW_COUNT];
    bool    boneOk[BONE_DRAW_COUNT];

    for (int i = 0; i < BONE_DRAW_COUNT; i++) {
        boneOk[i] = false;
        if (slots[i] < 0x1000000) continue;

        Vector3 p = get_position_by_transform(slots[i], task);
        if (p.x == 0 && p.y == 0 && p.z == 0) continue;

        // Кость не может висеть дальше двух метров от ступней этого игрока.
        // Проверка отсекает чужие и стухшие трансформы — иначе скелет
        // нарисуется поверх чужой модели и тест будет врать.
        float dx = p.x - feet.x, dy = p.y - feet.y, dz = p.z - feet.z;
        if (dx*dx + dy*dy + dz*dz > 4.0f) continue;

        Vector3 sp = WorldToScreen(p, viewMatrix, w, h);
        if (sp.z <= 0.01f) continue;

        boneScreen[i] = sp;
        boneOk[i]     = true;
    }

    for (int e = 0; e < BONE_EDGE_COUNT; e++) {
        int a = kBoneEdges[e][0], b = kBoneEdges[e][1];
        if (!boneOk[a] || !boneOk[b]) continue;
        [bonePath moveToPoint:CGPointMake(boneScreen[a].x, boneScreen[a].y)];
        [bonePath addLineToPoint:CGPointMake(boneScreen[b].x, boneScreen[b].y)];
    }
}

// Команда игрока. -1 — свойства нет или цепочка не прочиталась; это НЕ повод
// считать игрока своим (см. отбор в runAimbot).
static int GetPlayerTeamAim(mach_vm_address_t player, task_t task) {
    const PhotonEntry *p = PhotonGet(player, task);
    return p ? p->team : -1;
}

static int GetPlayerPlatform(mach_vm_address_t player, task_t task) {
    const PhotonEntry *p = PhotonGet(player, task);
    return p ? p->platform : 0;
}

// Здоровье из photon-свойства "heal". Возвращает -1, если цепочка свойств не
// прочиталась, и само значение (0 = мёртв) — если прочиталась. Разделение
// важно: раньше «не смог прочитать» и «мёртв» были одним нулём, и аим молча
// отбрасывал всех игроков сразу, если имя свойства не находилось.
static int GetPlayerHealthAim(mach_vm_address_t player, task_t task) {
    const PhotonEntry *p = PhotonGet(player, task);
    return p ? p->health : -1;
}

static BOOL IsPlayerVisible(mach_vm_address_t player, task_t task) {
    if (!player || player < 0x1000000) return NO;
    mach_vm_address_t occ = Read<mach_vm_address_t>(player + 0xB8, task);
    if (!occ || occ < 0x1000000) return YES;
    
    int visState = Read<int>(occ + 0x34, task);
    int occState = Read<int>(occ + 0x38, task);
    
    return (visState == 2 && occState != 1);
}
#endif // 1.0.0 disabled: aim/bones end

- (void)applyViewmodelSettings:(mach_vm_address_t)localPlayer task:(task_t)task {
    if (!localPlayer || localPlayer < 0x1000000) return;

    if (viewmodel_enabled) {
        mach_vm_address_t armsController = Read<mach_vm_address_t>(localPlayer + 0xA0, task);
        if (armsController && armsController > 0x1000000) {
            Vector3 offset = {viewmodel_x / -10.0f, viewmodel_y / -10.0f, viewmodel_z / -10.0f};
            Write<Vector3>(armsController + 0xE8, offset, task);
        }
    }
}


- (void)startBackgroundKeeper {
    [[AVAudioSession sharedInstance]
        setCategory:AVAudioSessionCategoryPlayback
        withOptions:AVAudioSessionCategoryOptionMixWithOthers
        error:nil];
    [[AVAudioSession sharedInstance] setActive:YES error:nil];

    NSURL *url = [NSURL URLWithString:@"https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3"];
    self.backgroundPlayer                 = [[AVPlayer alloc] initWithURL:url];
    self.backgroundPlayer.volume          = 0.0f;
    self.backgroundPlayer.actionAtItemEnd = AVPlayerActionAtItemEndNone;

    [[NSNotificationCenter defaultCenter]
        addObserver:self
           selector:@selector(playerItemDidReachEnd:)
               name:AVPlayerItemDidPlayToEndTimeNotification
             object:self.backgroundPlayer.currentItem];

    [self.backgroundPlayer play];
}

- (void)playerItemDidReachEnd:(NSNotification *)notification {
    [(AVPlayerItem *)notification.object seekToTime:kCMTimeZero completionHandler:nil];
}

@end

// Menu hit-test used by the HUD touch callback (HUDApp.mm).
// This build has no global ESP_View pointer, so the live view is located
// through the window hierarchy.
static ESP_View *PWFindESPView(UIView *root) {
    if ([root isKindOfClass:[ESP_View class]]) return (ESP_View *)root;
    for (UIView *sub in root.subviews) {
        ESP_View *found = PWFindESPView(sub);
        if (found) return found;
    }
    return nil;
}

bool PWPointIsInMenu(CGPoint point) {
    ESP_View *esp = nil;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        esp = PWFindESPView(w);
        if (esp) break;
    }
    MenuView *menu = esp.menuView;
    if (!menu || menu.hidden) return false;
    CGPoint p = [menu convertPoint:point fromView:nil];
    return [menu pointInside:p withEvent:nil];
}
