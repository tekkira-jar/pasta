
// ================================================================================
// >> TG BOT: @imguisource_bot
// >> CHANNEL: @ImGui_Source_FIXNEY (ImGui Source)
// >> BACKUP: @il2cpp_src (shit src 🧨)
// ================================================================================

#import "unity.h"

struct c_matrix_new {
    float m[4][4];
};

static int gtpTO = 0, gtpMA = 0, gtpIX = 0, gtpML = 0, gtpOK = 0;

// Нативный лейаут Transform за m_CachedPtr (+0x10 — стабилен, IL2CPP
// UnityEngine.Object). Старая классика 0x38/0x40 поплыла с версией Unity
// (девайс: карты есть, структура читается без ошибок, но все позиции нули).
// Верные оффсеты — из рабочего примера под Android на том же движке:
// matrix 0x28 / index 0x30 / list 0x18 / indices 0x20. Оставлены переменными:
// рантайм-сканнер из esp.mm подтверждает их по ground truth в первый же кадр
// и служит страховкой при следующем обновлении движка.
static int g_trMatrixOff = 0x28;
static int g_trIndexOff  = 0x30;
static int g_trListOff   = 0x18;
static int g_trIdxOff    = 0x20;

// Per-frame marker. Used to stand here: a hierarchy-array cache (read both
// native arrays once per rig per frame, walk parents in CPU memory).
// REMOVED 05.10.2026, two stacked bugs, do not re-add in this form:
//   1. The entry count was read from list+0x18, which is rotation.z of node 0
//      (a native TMatrix buffer has no length header) - garbage count, so the
//      cache silently covered truncated arrays on some rigs.
//   2. The cached accumulation used scrambled rotation terms (Ry/Rz/Rw mixed
//      across the wrong components - compare with the loop below), so every
//      bone resolved through it landed off the body while the same walk
//      without the cache was exact. It only fired on rigs whose node-0
//      rotation bits decoded as 1..320, which is why single limbs (one
//      hierarchy each) were wrong while the rest was right.
// The skeleton bulk path in esp.mm already reads per-hierarchy arrays once
// per refresh; everything here is cold paths (feet, eye, single bones) where
// the exact per-level walk is cheap enough.
void UnityFrameBegin(void) {
}

void SetTransformLayout(int matrixOff, int indexOff, int listOff, int indicesOff) {
    g_trMatrixOff = matrixOff; g_trIndexOff = indexOff;
    g_trListOff = listOff;     g_trIdxOff = indicesOff;
}

void GetTransformLayout(int &matrixOff, int &indexOff, int &listOff, int &indicesOff) {
    matrixOff = g_trMatrixOff; indexOff = g_trIndexOff;
    listOff = g_trListOff;     indicesOff = g_trIdxOff;
}

// Пара соседних полей одним read_overwrite: 16 байт вместо двух сисколлов.
// Верхняя половина отдаётся как 64 бита — для указателя это указатель, для
// int это int в младших четырёх байтах. Раскладка Transform приходит из
// рантайм-сканнера, поэтому соседство полей проверяет вызывающий, а не
// предполагает эта функция.
static inline bool ReadNeighbor64(mach_vm_address_t base, int firstOff,
                                  mach_vm_address_t *first, uint64_t *second, task_t task)
{
    struct Pair { uint64_t lo; uint64_t hi; } __attribute__((packed)) p;
    if (!ReadBuf(base + (mach_vm_address_t)firstOff, &p, sizeof(p), task)) return false;
    *first  = (mach_vm_address_t)p.lo;
    *second = p.hi;
    return true;
}

static Vector3 TransPosCore(mach_vm_address_t mach_transform_ptr,
                            int matrixOff, int indexOff,
                            int listOff, int indicesOff,
                            task_t task, bool count)
{
    mach_vm_address_t transObj = Read<mach_vm_address_t>(mach_transform_ptr + 0x10, task);
    if (!transObj) { if (count) gtpTO++; return Vector3{0,0,0}; }

    // matrix (+0x28) и index (+0x30) лежат вплотную — один сисколл на 16 байт
    // вместо двух. Пара читается на каждую кость каждого игрока за кадр, так
    // что экономия умножается на весь обход, а не остаётся одной операцией.
    mach_vm_address_t matrix = 0;
    int index = 0;
    uint64_t idxRaw = 0;
    if (indexOff == matrixOff + (int)sizeof(mach_vm_address_t) &&
        ReadNeighbor64(transObj, matrixOff, &matrix, &idxRaw, task)) {
        index = (int)(int32_t)(uint32_t)idxRaw;
    } else {
        matrix = Read<mach_vm_address_t>(transObj + matrixOff, task);
        index  = Read<int>(transObj + indexOff, task);
    }
    if (!matrix) { if (count) gtpMA++; return Vector3{0,0,0}; }

    // То же самое для пары list (+0x18) / indices (+0x20) на объекте матриц.
    mach_vm_address_t matrix_list = 0, matrix_indices = 0;
    uint64_t indRaw = 0;
    if (indicesOff == listOff + (int)sizeof(mach_vm_address_t) &&
        ReadNeighbor64(matrix, listOff, &matrix_list, &indRaw, task)) {
        matrix_indices = (mach_vm_address_t)indRaw;
    } else {
        matrix_list    = Read<mach_vm_address_t>(matrix + listOff, task);
        matrix_indices = Read<mach_vm_address_t>(matrix + indicesOff, task);
    }
    if (!matrix_list || !matrix_indices) { if (count) gtpML++; return Vector3{0,0,0}; }

    // Exact per-level walk: two small reads per level (matrix slot, parent
    // index), every slot validated like Axiom does - a torn slot fails the
    // bone instead of displacing it.
    TMatrix own = Read<TMatrix>(matrix_list + (size_t)sizeof(TMatrix) * (size_t)index, task);
    if (!TMatrixSane(own)) return Vector3{0,0,0};
    Vector3 result = {own.position.x, own.position.y, own.position.z};
    int transformIndex = Read<int>(matrix_indices + (size_t)sizeof(int) * (size_t)index, task);

    if (transformIndex < 0) { if (count) gtpOK++; return result; }

    int max_safety = 50;
    while (transformIndex >= 0 && max_safety-- > 0)
    {
        TMatrix tMatrix = Read<TMatrix>(matrix_list + (size_t)sizeof(TMatrix) * (size_t)transformIndex, task);
        if (!TMatrixSane(tMatrix)) return Vector3{0,0,0};

        float rotX = tMatrix.rotation.x;
        float rotY = tMatrix.rotation.y;
        float rotZ = tMatrix.rotation.z;
        float rotW = tMatrix.rotation.w;

        float scaleX = result.x * tMatrix.scale.x;
        float scaleY = result.y * tMatrix.scale.y;
        float scaleZ = result.z * tMatrix.scale.z;

        result.x = tMatrix.position.x + scaleX +
            (scaleX * ((rotY * rotY * -2.0f) - (rotZ * rotZ * 2.0f))) +
            (scaleY * ((rotW * rotZ * -2.0f) - (rotY * rotX * -2.0f))) +
            (scaleZ * ((rotZ * rotX * 2.0f) - (rotW * rotY * -2.0f)));
        result.y = tMatrix.position.y + scaleY +
            (scaleX * ((rotX * rotY * 2.0f) - (rotW * rotZ * -2.0f))) +
            (scaleY * ((rotZ * rotZ * -2.0f) - (rotX * rotX * 2.0f))) +
            (scaleZ * ((rotW * rotX * -2.0f) - (rotZ * rotY * -2.0f)));
        result.z = tMatrix.position.z + scaleZ +
            (scaleX * ((rotW * rotY * -2.0f) - (rotX * rotZ * -2.0f))) +
            (scaleY * ((rotY * rotZ * 2.0f) - (rotW * rotX * -2.0f))) +
            (scaleZ * ((rotX * rotX * -2.0f) - (rotY * rotY * 2.0f)));

        transformIndex = Read<int>(matrix_indices + (size_t)sizeof(int) * (size_t)transformIndex, task);
    }

    if (count) gtpOK++;
    return result;
}

Vector3 get_position_by_transform_with(mach_vm_address_t mach_transform_ptr,
                                       int matrixOff, int indexOff,
                                       int listOff, int indicesOff, task_t task)
{
    return TransPosCore(mach_transform_ptr, matrixOff, indexOff, listOff, indicesOff, task, false);
}

Vector3 get_position_by_transform(mach_vm_address_t mach_transform_ptr, task_t task)
{
    return TransPosCore(mach_transform_ptr, g_trMatrixOff, g_trIndexOff,
                        g_trListOff, g_trIdxOff, task, true);
}

void GetTPDebug(int &to, int &ma, int &ix, int &ml, int &ok) {
    to = gtpTO; ma = gtpMA; ix = gtpIX; ml = gtpML; ok = gtpOK;
}

Vector4 quatMultiply(Vector4 a, Vector4 b) {
    return Vector4{
        a.w*b.x + a.x*b.w + a.y*b.z - a.z*b.y,
        a.w*b.y - a.x*b.z + a.y*b.w + a.z*b.x,
        a.w*b.z + a.x*b.y - a.y*b.x + a.z*b.w,
        a.w*b.w - a.x*b.x - a.y*b.y - a.z*b.z
    };
}

Vector4 quatNormalize(Vector4 q) {
    float len = sqrtf(q.x*q.x + q.y*q.y + q.z*q.z + q.w*q.w);
    if (len < 0.0001f) return Vector4{0,0,0,1};
    return Vector4{q.x/len, q.y/len, q.z/len, q.w/len};
}

Vector4 get_rotation_by_transform(mach_vm_address_t mach_transform_ptr, task_t task)
{
    mach_vm_address_t transObj = Read<mach_vm_address_t>(mach_transform_ptr + 0x10, task);
    if (!transObj) return Vector4{0,0,0,1};

    mach_vm_address_t matrix = Read<mach_vm_address_t>(transObj + 0x38, task);
    if (!matrix) return Vector4{0,0,0,1};

    int index = Read<int>(transObj + 0x40, task);

    mach_vm_address_t matrix_list = Read<mach_vm_address_t>(matrix + 0x18, task);
    mach_vm_address_t matrix_indices = Read<mach_vm_address_t>(matrix + 0x20, task);
    if (!matrix_list || !matrix_indices) return Vector4{0,0,0,1};

    TMatrix tMatrix = Read<TMatrix>(matrix_list + (size_t)sizeof(TMatrix) * (size_t)index, task);
    Vector4 result = tMatrix.rotation;

    int transformIndex = Read<int>(matrix_indices + (size_t)sizeof(int) * (size_t)index, task);

    if (transformIndex < 0) return quatNormalize(result);

    int max_safety = 50;
    while (transformIndex >= 0 && max_safety-- > 0)
    {
        TMatrix parentMat = Read<TMatrix>(matrix_list + (size_t)sizeof(TMatrix) * (size_t)transformIndex, task);
        result = quatMultiply(parentMat.rotation, result);
        transformIndex = Read<int>(matrix_indices + (size_t)sizeof(int) * (size_t)transformIndex, task);
    }

    return quatNormalize(result);
}

Vector3 WorldToScreen(Vector3 object, SO2_Matrix mat, CGFloat ScreenWidth, CGFloat ScreenHeight)
{

    float screenX = (mat.m11 * object.x) + (mat.m21 * object.y) + (mat.m31 * object.z) + mat.m41;
    float screenY = (mat.m12 * object.x) + (mat.m22 * object.y) + (mat.m32 * object.z) + mat.m42;
    float screenW = (mat.m14 * object.x) + (mat.m24 * object.y) + (mat.m34 * object.z) + mat.m44;

    // Near plane: Axiom 1.2.0's projector (sub_10018D814) rejects clip w <= 0.9
    // exactly like external_box::Project (minClipW=0.9). Accepting w down to
    // 0.0001 lets sub-0.9m points divide by a near-zero w and fling vertices
    // across the screen; callers gate on z <= 0.01 / z <= 0, so -1 rejects.
    Vector3 result = {0, 0, -1};
    if(screenW <= 0.9f) {
        return result;
    }

    float camX = ScreenWidth / 2.0f;
    float camY = ScreenHeight / 2.0f;
    // Our overlay is UIKit TOP-LEFT (y down) and the box gate at esp.mm requires
    // screenFoot.y > screenHead.y. The projection we read at native+0xB0 is
    // GL-style (clip Y grows with world-up), so the screen-down mapping needs the
    // MINUS flip here. A PLUS (Axiom's sub_100312E8C uses it in its own coordinate
    // handling) mirrors Y and fails the foot>head gate for every player -> no ESP.
    // Keep MINUS; the column-major (P*V) combine is what makes the clip rows correct.
    result.x = camX + (camX * screenX / screenW);
    result.y = camY - (camY * screenY / screenW);
    result.z = screenW;
    return result;
}
