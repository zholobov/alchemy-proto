#[compute]
#version 450
#extension GL_EXT_shader_explicit_arithmetic_types_float32 : require

// A guard fixture, not a stage of the solver: a float under the sized name
// the extension gives it. The text patterns pass this file; its SPIR-V
// declares a float type.

layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;
layout(set = 0, binding = 0, std430) restrict buffer Out { int rows[]; };

void main() {
    float32_t x = float32_t(rows[1]);
    rows[0] = int(x * x);
}
