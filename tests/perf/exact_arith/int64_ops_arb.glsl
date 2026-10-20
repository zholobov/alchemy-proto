#[compute]
#version 450
#extension GL_ARB_gpu_shader_int64 : require

// exact_arith probe 3(b), GL_ARB_gpu_shader_int64 form: 64-bit integer multiply, divide, modulo and add on
// 1024 (a, b) pairs. A zero divisor is replaced by 1.

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer InA { int64_t a[]; };
layout(set = 0, binding = 1, std430) restrict readonly buffer InB { int64_t b[]; };
layout(set = 0, binding = 2, std430) restrict writeonly buffer Out { int64_t o[]; };

const uint NPAIRS = 1024u;
const uint SLOTS = 4u;

void main() {
    uint i = gl_GlobalInvocationID.x;
    if (i >= NPAIRS) {
        return;
    }
    int64_t x = a[i];
    int64_t y = b[i];
    int64_t ynz = (y == int64_t(0)) ? int64_t(1) : y;
    uint base = i * SLOTS;
    o[base + 0u] = x * y;
    o[base + 1u] = x / ynz;
    o[base + 2u] = x % ynz;
    o[base + 3u] = x + y;
}
