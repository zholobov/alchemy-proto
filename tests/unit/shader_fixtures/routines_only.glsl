#[compute]
#version 450

// A guard fixture, not a stage of the solver (tests/unit/test_static_guards.gd,
// guard_liquids_spirv_no_float_type): the shared integer routines compiled on
// their own, through the stage importer's #include, so that the module they
// make is read for a float type whether or not a stage calls them yet. The
// compiler leaves out a function nothing calls, so main calls every routine
// of the include; the guard fails when the include gains one that is not
// called here. The line under the #include names the include's text by its
// hash, as every stage's does: when the include changes the guard gives the
// line to write, and the changed line has Godot import this file again.

layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;
layout(set = 0, binding = 0, std430) restrict buffer Out { int rows[]; };

#include "res://src/shaders/liquids/liquid_math.glslinc"
// include-hash res://src/shaders/liquids/liquid_math.glslinc af5bfbe62ac0d9dba2067bbba9daacf5

void main() {
    uint low = uint(rows[1]);
    uint q;
    uint r;
    udivmod64_32(0u, low, 7u, q, r);
    int sum_hi;
    uint sum_lo;
    add64(rows[2], uint(rows[3]), rows[4], uint(rows[5]), sum_hi, sum_lo);
    int prod_hi;
    uint prod_lo;
    mul64(rows[2], rows[4], prod_hi, prod_lo);
    rows[0] = int(q + r + udiv64_32(0u, low, 5u) + umod64_32(0u, low, 5u) + mul_div_u(low, 3u, 5u))
            + div_oriented(rows[2], 3) + mul_div_oriented(rows[2], rows[3], 5) + div_oriented64(rows[4], uint(rows[5]), 3)
            + sum_hi + int(sum_lo) + prod_hi + int(prod_lo);
}
