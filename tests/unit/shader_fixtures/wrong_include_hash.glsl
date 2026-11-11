#[compute]
#version 450

// A guard fixture, not a stage of the solver (tests/unit/test_static_guards.gd,
// guard_liquids_spirv_no_float_type): an integer stage that compiles, whose
// line for the file it includes names another text than the file holds,
// thirty-two zeros where the hash of the include's text belongs. The guard
// must reject it and give the line to write. The zeros are the fixture: do
// not correct the line.

layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;
layout(set = 0, binding = 0, std430) restrict buffer Out { int rows[]; };

#include "res://src/shaders/liquids/liquid_math.glslinc"
// include-hash res://src/shaders/liquids/liquid_math.glslinc 00000000000000000000000000000000

void main() {
    rows[0] = int(udiv64_32(0u, uint(rows[1]), 7u));
}
