#pragma once
// External iOS 2D ESP: World Transform -> validated camera -> 2D box.
// Axiom 1.2.0 ARM64 correspondence:
//   Transform traversal: 0x1000D1314
//   Projection:         0x10018D814
//   Adaptive rectangle: 0x10018B020
// Generic C++17 core; no engine SDK dependency. All reads are callback-based.

#include <array>
#include <algorithm>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <cstring>
#include <limits>
#include <vector>
#include <utility>

namespace external_box {

struct Vec3 { float x{}, y{}, z{}; };
struct Vec4 { float x{}, y{}, z{}, w{}; };
using Matrix4 = std::array<float, 16>;
struct Box {
    float x{}, y{}, w{}, h{}, depth{};
    std::uint64_t entity{};
    Vec3 rootWorld{};
    float rootScreenX{}, rootScreenY{};
};

// Axiom Transform local node uses 0x30 bytes: position, quaternion, scale.
struct alignas(16) MatrixNode { Vec4 position, rotation, scale; };
static_assert(sizeof(MatrixNode) == 0x30, "Transform stride must be 0x30");

using ReadMemory = bool (*)(void* context, std::uint64_t address, void* data, std::size_t size);
struct Reader {
    ReadMemory fn{};
    void* context{};
    bool get(std::uint64_t p, void* destination, std::size_t n) const noexcept {
        return fn != nullptr && destination != nullptr && n != 0 && fn(context, p, destination, n);
    }
    template <class T> bool get(std::uint64_t p, T& out) const noexcept {
        out = T{};
        return get(p, &out, sizeof(T));
    }
};

inline bool ValidPtr(std::uint64_t x) noexcept;

// Axiom's camera reader (0x1000D02E4) double-reads the source block and
// checks that its owner pointer did not change. Use this *before* producing
// P*V when the current build has a known camera source layout.
// pointerFieldAddress points to the uint64_t owner pointer; blockOffset is
// relative to that owner. This only copies a raw block; it does not invent a
// Camera->P*V layout. No partially read data are published.
inline bool ReadConsistentBlock(const Reader& mem,
                                std::uint64_t pointerFieldAddress,
                                std::uint64_t blockOffset,
                                void* destination,
                                std::size_t n,
                                int attempts=3) noexcept {
    if (!destination || n==0 || n>4096 || attempts<=0) return false;
    std::vector<std::uint8_t> first(n), second(n);
    for (int attempt=0; attempt<attempts; ++attempt) {
        std::uint64_t before{}, middle{}, after{};
        if (!mem.get(pointerFieldAddress,before) || !ValidPtr(before)) continue;
        if (!mem.get(before+blockOffset,first.data(),n)) continue;
        if (!mem.get(pointerFieldAddress,middle) || before!=middle) continue;
        if (!mem.get(middle+blockOffset,second.data(),n)) continue;
        if (!mem.get(pointerFieldAddress,after) || after!=before) continue;
        if (std::memcmp(first.data(),second.data(),n)!=0) continue;
        std::memcpy(destination,first.data(),n);
        return true;
    }
    return false;
}

inline bool Finite(float x) noexcept { return std::isfinite(x); }
inline bool Finite(Vec3 v) noexcept { return Finite(v.x) && Finite(v.y) && Finite(v.z); }
inline bool Finite(const Matrix4& a) noexcept {
    for (float v : a) if (!Finite(v)) return false;
    return true;
}
inline bool ValidPtr(std::uint64_t x) noexcept {
    return x >= 0x1000000ull && x < 0x0000800000000000ull && (x & 7u) == 0;
}
inline bool SaneNode(const MatrixNode& t) noexcept {
    Vec3 p{t.position.x, t.position.y, t.position.z};
    if (!Finite(p) || std::abs(p.x)>1e7f || std::abs(p.y)>1e7f || std::abs(p.z)>1e7f) return false;
    const Vec4 q = t.rotation;
    const float q2 = q.x*q.x + q.y*q.y + q.z*q.z + q.w*q.w;
    if (!Finite(q2) || q2 < .5f || q2 > 1.5f) return false;
    const Vec3 s{t.scale.x, t.scale.y, t.scale.z};
    return Finite(s) && std::abs(s.x) < 10000.f && std::abs(s.y) < 10000.f && std::abs(s.z) < 10000.f;
}
inline Vec3 ApplyParent(const MatrixNode& parent, Vec3 childPoint) noexcept {
    const Vec4 q = parent.rotation;
    const float x = childPoint.x * parent.scale.x;
    const float y = childPoint.y * parent.scale.y;
    const float z = childPoint.z * parent.scale.z;
    // Equivalent to standard Unity quaternion-vector rotation. This applies
    // the parent transform to the accumulated point, not the bone's rotation.
    return {
        parent.position.x + (1.f - 2.f*(q.y*q.y + q.z*q.z))*x + (2.f*(q.x*q.y-q.z*q.w))*y + (2.f*(q.x*q.z+q.y*q.w))*z,
        parent.position.y + (2.f*(q.x*q.y+q.z*q.w))*x + (1.f - 2.f*(q.x*q.x+q.z*q.z))*y + (2.f*(q.y*q.z-q.x*q.w))*z,
        parent.position.z + (2.f*(q.x*q.z-q.y*q.w))*x + (2.f*(q.y*q.z+q.x*q.w))*y + (1.f - 2.f*(q.x*q.x+q.y*q.y))*z
    };
}

// Layout recovered from Axiom's 0x1000D1314:
// Transform + 0x10 -> access pointer
// access + 0x18 -> [matrixNodesPtr, parentIndicesPtr]
// access + 0x28 -> [hierarchyPointer, transformIndex(32 bit), padding]
// NOTE: these are observed in Axiom's reader and must be validated against
// the particular game's version before being used as its universal layout.
#pragma pack(push,1)
struct PtrPair { std::uint64_t nodes{}, parents{}; };
struct IndexedTransform { std::uint64_t hierarchy{}; std::int32_t index{}; std::uint32_t padding{}; };
#pragma pack(pop)
static_assert(sizeof(IndexedTransform) == 16, "index record length");

enum class WorldError { Ok, BadPointer, ReadFailed, InvalidIndex, InvalidNode, ParentCycle, ParentOutOfRange, NotRooted };
struct WorldResult { Vec3 position{}; WorldError error{WorldError::ReadFailed}; int depth{}; };

inline WorldResult ReadWorld(const Reader& mem, std::uint64_t transformPtr) noexcept {
    WorldResult out{};
    if (!ValidPtr(transformPtr)) { out.error=WorldError::BadPointer; return out; }
    std::uint64_t access=0;
    if (!mem.get(transformPtr + 0x10, access)) return out;
    if (!ValidPtr(access)) { out.error=WorldError::BadPointer; return out; }
    PtrPair arrays{};
    IndexedTransform indexed{};
    if (!mem.get(access + 0x18, arrays) || !mem.get(access + 0x28, indexed)) return out;
    if (!ValidPtr(arrays.nodes) || !ValidPtr(arrays.parents)) {
        out.error=WorldError::BadPointer; return out;
    }
    // 0x270 is the first-node index cap observed in Axiom.
    if (indexed.index < 0 || indexed.index > 0x270) {
        out.error=WorldError::InvalidIndex; return out;
    }
    constexpr int kMaxDepth=64;
    constexpr int kMaxParentIndex=9999;
    std::array<std::int32_t, kMaxDepth+1> visited{};
    int visitedCount=0;
    int index=indexed.index;
    bool first=true;
    Vec3 accumulated{};
    while (true) {
        if (index < 0 || index > kMaxParentIndex) {
            out.error=WorldError::ParentOutOfRange; return out;
        }
        if (visitedCount == static_cast<int>(visited.size())) {
            out.error=WorldError::NotRooted; return out;
        }
        for (int j=0; j<visitedCount; ++j)
            if (visited[j]==index) { out.error=WorldError::ParentCycle; return out; }
        visited[visitedCount++]=index;
        const auto matrixAddr=arrays.nodes + static_cast<std::uint64_t>(index) * 0x30ull;
        const auto parentAddr=arrays.parents + static_cast<std::uint64_t>(index) * 4ull;
        MatrixNode node{}; std::int32_t parentIndex=-2;
        if (!mem.get(matrixAddr, node) || !mem.get(parentAddr, parentIndex)) return out;
        if (!SaneNode(node)) { out.error=WorldError::InvalidNode; return out; }
        if (first) {
            accumulated={node.position.x,node.position.y,node.position.z};
            first=false;
        } else {
            accumulated=ApplyParent(node, accumulated);
        }
        if (!Finite(accumulated)) { out.error=WorldError::InvalidNode; return out; }
        if (parentIndex == -1) {
            out.position=accumulated;
            out.depth=visitedCount;
            out.error=WorldError::Ok;
            return out;
        }
        if (parentIndex < -1) { out.error=WorldError::NotRooted; return out; }
        index=parentIndex;
    }
}

struct Projection { float x{}, y{}, depth{}; };
inline bool Project(const Matrix4& mat, Vec3 p, float viewportW, float viewportH,
                    Projection& out, float minClipW=0.9f) noexcept {
    out={};
    if (!Finite(mat) || !Finite(p) || !Finite(viewportW) || !Finite(viewportH) ||
        viewportW<=1.f || viewportH<=1.f) return false;
    const float w=mat[3]*p.x + mat[7]*p.y + mat[11]*p.z + mat[15];
    if (!Finite(w) || w <= minClipW) return false;
    const float x=mat[0]*p.x + mat[4]*p.y + mat[8]*p.z + mat[12];
    const float y=mat[1]*p.x + mat[5]*p.y + mat[9]*p.z + mat[13];
    if (!Finite(x)||!Finite(y)) return false;
    out={ viewportW*.5f*(1.f+x/w), viewportH*.5f*(1.f-y/w), w };
    return Finite(out.x) && Finite(out.y);
}
inline bool BuildBox(const Matrix4& cameraPV, Vec3 root, float width, float height,
                     std::uint64_t entity, Box& out) noexcept {
    Projection foot{},head{};
    if (!Project(cameraPV,root,width,height,foot) ||
        !Project(cameraPV,{root.x,root.y+1.25f,root.z},width,height,head)) return false;
    float t=(foot.depth-4.f)/11.f; t = t<0.f?0.f:(t>1.f?1.f:t); // clamp (C++11-safe)
    const float k=1.35f+.15f*t*t*(3.f-2.f*t);
    const float h=std::abs(head.y-foot.y)*k;
    const float w=.52f*h;
    if (!Finite(h)||!Finite(w)||h<1.f||h>4.f*height||w<=0.f) return false;
    out={foot.x-w*.5f, foot.y-h+2.f, w, h, foot.depth, entity, root, foot.x, foot.y};
    if (!Finite(out.x)||!Finite(out.y)||out.x>=width||out.y>=height||
        out.x+w<=0.f||out.y+h<=0.f) return false;
    return true;
}

using CameraReader = bool (*)(void* context, Matrix4& combinedPV);
struct Frame {
    Matrix4 cameraPV{};
    std::vector<Box> boxes;
    std::uint64_t generation{};
};
struct FrameSettings { float width{}, height{}, maxCameraDriftPx{3.f}; int maxAttempts{3}; };

// This fetches fresh world positions and camera data together, and retries if
// camera moves substantially while the remote object reads are underway.
// The caller publishes this complete Frame atomically at the UI boundary.
inline bool ReadFrame(const Reader& remote, CameraReader camera, void* cameraCtx,
                      const std::vector<std::uint64_t>& playerTransforms,
                      const FrameSettings& cfg, Frame& out) {
    if (!camera || cfg.width<=1 || cfg.height<=1 || cfg.maxAttempts<=0) return false;
    for (int attempt=0; attempt<cfg.maxAttempts; ++attempt) {
        Matrix4 start{}, end{};
        if (!camera(cameraCtx,start) || !Finite(start)) continue;
        std::vector<std::pair<std::uint64_t,Vec3>> anchors;
        anchors.reserve(playerTransforms.size());
        for (auto ptr : playerTransforms) {
            auto result=ReadWorld(remote,ptr);
            if (result.error==WorldError::Ok) anchors.emplace_back(ptr,result.position);
        }
        if (!camera(cameraCtx,end) || !Finite(end)) continue;
        bool cameraStable=true;
        for (const auto& a : anchors) {
            Projection p{},q{};
            if (Project(start,a.second,cfg.width,cfg.height,p) &&
                Project(end,a.second,cfg.width,cfg.height,q)) {
                if (std::abs(p.x-q.x)>cfg.maxCameraDriftPx ||
                    std::abs(p.y-q.y)>cfg.maxCameraDriftPx) {
                    cameraStable=false; break;
                }
            }
        }
        if (!cameraStable) continue;
        Frame fresh{};
        fresh.cameraPV=end;
        fresh.generation=out.generation+1;
        fresh.boxes.reserve(anchors.size());
        for (const auto& a : anchors) {
            Box box{};
            if (BuildBox(end,a.second,cfg.width,cfg.height,a.first,box)) fresh.boxes.push_back(box);
        }
        out=std::move(fresh);
        return true;
    }
    return false;
}
} // namespace external_box
