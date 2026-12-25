#include "external_box.hpp"
#include <cassert>
#include <cstring>
#include <map>

struct FakeMemory {
    std::map<std::uint64_t, std::uint8_t> bytes;

    template <class T> void put(std::uint64_t address, const T& value) {
        const auto* src = reinterpret_cast<const std::uint8_t*>(&value);
        for (std::size_t i = 0; i < sizeof(value); ++i) bytes[address + i] = src[i];
    }

    static bool read(void* ctx, std::uint64_t address, void* dst, std::size_t size) {
        auto& self = *static_cast<FakeMemory*>(ctx);
        auto* out = static_cast<std::uint8_t*>(dst);
        for (std::size_t i = 0; i < size; ++i) {
            auto it = self.bytes.find(address + i);
            if (it == self.bytes.end()) return false;
            out[i] = it->second;
        }
        return true;
    }
};

static bool readCamera(void* ctx, external_box::Matrix4& out) {
    out = *static_cast<external_box::Matrix4*>(ctx);
    return true;
}

int main() {
    using namespace external_box;
    FakeMemory memory;
    constexpr std::uint64_t transform = 0x10000000;
    constexpr std::uint64_t native = 0x20000000;
    constexpr std::uint64_t hierarchy = 0x30000000;
    constexpr std::uint64_t nodes = 0x40000000;
    constexpr std::uint64_t parents = 0x50000000;
    memory.put(transform + 0x10, native);
    memory.put(native + 0x28, IndexedTransform{hierarchy, 0, 0});
    memory.put(hierarchy + 0x18, PtrPair{nodes, parents});
    memory.put(nodes, MatrixNode{{1, 0, 0, 0}, {0, 0, 0, 1}, {1, 1, 1, 0}});
    memory.put(nodes + 0x30, MatrixNode{{10, 2, 3, 0}, {0, 0, 0, 1}, {1, 1, 1, 0}});
    memory.put(parents, std::int32_t{1});
    memory.put(parents + 4, std::int32_t{-1});

    Reader reader{&FakeMemory::read, &memory};
    const auto world = ReadWorld(reader, transform);
    assert(world.error == WorldError::Ok);
    assert(world.depth == 2);
    assert(world.position.x == 11 && world.position.y == 2 && world.position.z == 3);

    Matrix4 camera{};
    camera[0] = camera[5] = camera[11] = 1;
    Frame frame;
    FrameSettings cfg{320, 240, 3, 1};
    assert(ReadFrame(reader, readCamera, &camera, {transform}, cfg, frame));
    assert(frame.validAnchors == 1);
    assert(frame.boxes.empty()); // The root is valid but outside this viewport.
}
