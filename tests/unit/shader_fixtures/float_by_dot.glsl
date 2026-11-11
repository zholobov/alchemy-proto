#[compute]
#version 450

// A guard fixture, not a stage of the solver: no float is named, and dot
// converts its integer vectors to float vectors. The text patterns pass
// this file; its SPIR-V declares a float type.

layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;
layout(set = 0, binding = 0, std430) restrict buffer Out { int rows[]; };

void main() {
    ivec2 va = ivec2(rows[1], rows[2]);
    ivec2 vb = ivec2(rows[2], rows[3]);
    rows[0] = int(dot(va, vb));
}
