#[compute]
#version 450

// A guard fixture, not a stage of the solver: integer arithmetic alone. The
// three-argument mix that selects by a bool and an integer sampler are
// integer GLSL: the text patterns and the SPIR-V check both pass this file.

layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;
layout(set = 0, binding = 0, std430) restrict buffer Out { int rows[]; };
layout(set = 0, binding = 1) uniform isampler2D cells;

void main() {
    int a = rows[1];
    int b = rows[2];
    int c = rows[3];
    ivec2 at = ivec2(a, b);
    rows[0] = (a * b) / max(c, 1) + clamp(a, 0, 3) + abs(b) + mix(b, c, a > 0) + texelFetch(cells, at, 0).x;
}
