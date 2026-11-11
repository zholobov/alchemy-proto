#[compute]
#version 450

// A guard fixture, not a stage of the solver: no float is named, and the
// three-argument mix with an integer weight converts its integer operands
// to float. The text patterns pass this file; its SPIR-V declares a float
// type.

layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;
layout(set = 0, binding = 0, std430) restrict buffer Out { int rows[]; };

void main() {
    int a = rows[1];
    int b = rows[2];
    int c = rows[3];
    rows[0] = int(mix(a, b, c));
}
