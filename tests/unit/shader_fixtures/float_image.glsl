#[compute]
#version 450

// A guard fixture, not a stage of the solver: no float is named, and an
// image without an integer prefix holds floats. The text patterns pass
// this file; its SPIR-V declares a float type.

layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;
layout(set = 0, binding = 0, std430) restrict buffer Out { int rows[]; };
layout(set = 0, binding = 1, rgba8) uniform restrict readonly image2D img;

void main() {
    ivec2 at = ivec2(rows[1], rows[2]);
    rows[0] = ivec4(imageLoad(img, at) * 255).x;
}
