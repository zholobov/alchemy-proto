#[compute]
#version 450

// exact_arith probe 3(a): 32-bit integer operations on 4096 (a, b) pairs.
// The inputs are raw 32-bit patterns, read both as uint and as int. Where a
// divisor would be zero it is replaced by 1 (GLSL leaves division by zero
// unspecified).

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer InA { uint a[]; };
layout(set = 0, binding = 1, std430) restrict readonly buffer InB { uint b[]; };
layout(set = 0, binding = 2, std430) restrict writeonly buffer Out { uint o[]; };

const uint NPAIRS = 4096u;
const uint SLOTS = 16u;

void main() {
    uint i = gl_GlobalInvocationID.x;
    if (i >= NPAIRS) {
        return;
    }
    uint ua = a[i];
    uint ub = b[i];
    int ia = int(ua);
    int ib = int(ub);
    uint ubnz = (ub == 0u) ? 1u : ub;
    int ibnz = (ib == 0) ? 1 : ib;
    uint umsb;
    uint ulsb;
    umulExtended(ua, ub, umsb, ulsb);
    int imsb;
    int ilsb;
    imulExtended(ia, ib, imsb, ilsb);
    uint base = i * SLOTS;
    o[base + 0u] = ua + ub;
    o[base + 1u] = ua - ub;
    o[base + 2u] = ua * ub;
    o[base + 3u] = ua / ubnz;
    o[base + 4u] = ua % ubnz;
    o[base + 5u] = umsb;
    o[base + 6u] = ulsb;
    o[base + 7u] = uint(ia + ib);
    o[base + 8u] = uint(ia - ib);
    o[base + 9u] = uint(ia * ib);
    o[base + 10u] = uint(ia / ibnz);
    o[base + 11u] = uint(ia % ibnz);
    o[base + 12u] = uint(imsb);
    o[base + 13u] = uint(ilsb);
    o[base + 14u] = ua >> 3u;
    o[base + 15u] = uint(ia >> 3);
}
