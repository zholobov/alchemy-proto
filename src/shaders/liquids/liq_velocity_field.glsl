#[compute]
#version 450

// liq_velocity_field: the velocity field of the boundary's readback
// (liquids design 2026-11-02, 3 step 1 and 7.2; bounds B1 and B5; exact
// S1; ruling R88; plan Task 21a), the transcription of LiqMerge._velocity
// (src/liquids/twin/stage_merge.gd), bit-equal to it: per cell, vel_x is
// the oriented mean of its two u faces, (u_left + u_right) / 2, and vel_y
// that of its two v faces, (v_above + v_below) / 2, the faces as the last
// substep's stage 12 left them, written straight into the readback buffer,
// vel_x a word a cell and vel_y after it.
//
// One invocation per cell. Order-free (exact S1): an invocation reads four
// faces, which no stage of the readback writes, and writes its own two
// words.
//
// The road (B1, B5). The twin sums the two faces in 64 bits and halves by
// orientation. A face a stage stored is capped, and then the sum is one
// word; an uploaded face is any word, and two of them sum past a word, so
// the sum is formed in two words (add64, each face widened by its sign)
// and halved by orientation in two (div_oriented64): the twin's value for
// every pair of words, and the mean of two words is a word. The faces'
// indices are LiquidState.u_index and v_index of a cell inside the grid.
//
// A boundary stage does not sleep and is not halted: no invocation asks
// idle().

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer U { int u[]; };
layout(set = 0, binding = 1, std430) restrict readonly buffer V { int v[]; };
layout(set = 0, binding = 2, std430) restrict buffer Readback { int readback[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc 419d95e2795ff7615a136e2e45e03ba8
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc 90540b98d571b12efeeec27b1fda12df
#include "liquid_readback.glslinc"
// include-hash liquid_readback.glslinc 59d39b04618cfc5929e58a7bf58a9475

// LiquidMath.div_oriented_i64(a + b, 2) for two signed words: the sum in
// two words, halved by orientation
int half_sum(int a, int b) {
    int hi;
    uint lo;
    add64(sign_word(a), uint(a), sign_word(b), uint(b), hi, lo);
    return div_oriented64(hi, lo, 2);
}

// LiqMerge._velocity
void main() {
    int c = int(gl_GlobalInvocationID.x);
    int cells = k.width * k.height;
    if (c >= cells) {
        return;
    }
    int x = c % k.width;
    int y = c / k.width;
    int left = y * (k.width + 1) + x;
    int above = y * k.width + x;
    readback[vel_base() + c] = half_sum(u[left], u[left + 1]);
    readback[vel_base() + cells + c] = half_sum(v[above], v[above + k.width]);
}
