#[compute]
#version 450

// liq_g2p: the two stages that give a particle its velocity from the grid
// (liquids design 2026-11-02, 6.1 stages 13 and 13b, 6.2, 6.4 and 6.6;
// settling design 2026-11-23, 6.1, and its amendment 1, 5.2; bounds B1,
// B2 and B5; rulings R12, R20, R22 to R25 and R61), each the
// transcription of its twin class and bit-equal to it, selected by the
// push block's `part`:
//   part 0  LiqG2p.run (src/liquids/twin/stage_g2p.gd), stage 13: every
//           live particle in a TYPE_FLUID cell, or in a TYPE_AIR cell
//           that the cell below carries (blends; the support's fit test),
//           samples the new faces (u, v) and the saved ones (u_old,
//           v_old) with stage 2's stencil; where the four samples are all
//           under REST_SPEED_Q in magnitude the field is at rest
//           (field_at_rest, S20) and the saved samples are read as the
//           new ones, so the FLIP term is 0; then it blends per axis, vel
//           + (pic - old) * FLIP_NUM / FLIP_DEN + (pic - vel) * (FLIP_DEN
//           - FLIP_NUM) / FLIP_DEN, each quotient by orientation (B5);
//           then the rest rule, both axes 0 when each is under
//           REST_SPEED_Q, and the cap;
//   part 1  LiqBuoyancy.run (src/liquids/twin/stage_buoyancy.gd), stage
//           13b: every live gas particle (KIND_GAS; a liquid or a
//           sediment particle is skipped before anything is read of its
//           cell, settling design 6.1) in a TYPE_FLUID cell that neither
//           is of its cell's majority nor is supported (rests_in_medium,
//           on the fit test) adds GRAVITY_SUBSTEP_Q * (rho_self -
//           rho_amb) / max(rho_self, rho_amb), by orientation, to vel_y,
//           then the cap, unless the term is 0.
// Stage 13b has no file of its own in the plan (ruling R20 added it behind
// stage 13): it shares this one as the mass stage shares liq_p2g, both
// parts being a dispatch over the particles that writes a particle's own
// velocity from grid words, with one predicate between them
// (LiqBuoyancy.carried_below in part 0, rests_in_medium in part 1, the
// grid include's). Each reads the particle's amount for the fit test
// before the invocation stores a word (the re-read rule, R165): part 0
// asks blends before its two stores and part 1 asks rests_in_medium before
// its one, and neither stores the amount.
//
// One invocation per particle slot under `live`; a dead particle (amount
// 0) is untouched (R10). Order-free (exact S1, P3): an invocation reads
// its own particle and grid words no stage of this dispatch writes (the
// faces, the types, dominant, fill_all, the obstacle mask, the substance
// table) and writes its own particle's velocity alone; the one shared
// write is the changed flag, an atomic OR of 1 by every invocation that
// stored a word different from the one it read (set_particle), which is 1
// in any order.
//
// The roads (B1). A sample is the sum of at most four products of a
// weight (at most WEIGHT_ONE) and a face word, each one signed product
// (mul64), summed in two words (add64) and divided by the weight sum, a
// positive word, by orientation (div_oriented64): the twin's
// div_oriented_i64 on its 64-bit sum. The blend's two differences and its
// sum are formed in one word, as the twin asserts they fit; each product
// with FLIP_NUM or FLIP_DEN - FLIP_NUM divides by FLIP_DEN through
// mul_div_oriented, the magnitude's product in two words. The still
// field's four comparisons and the rest rule compare each word with both
// ends of the open range, the twin's absi under the rest speed for any
// word (a sample may be any word, and the magnitude of -2^31 is no signed
// word). Stage 13b's term is one signed
// product of GRAVITY_SUBSTEP_Q and the difference of two densities, two
// positive words, divided by the larger by orientation; its magnitude is
// at most GRAVITY_SUBSTEP_Q. The twin adds the term to vel_y in 64 bits
// and clamps the sum to the cap; here the comparison stands before the
// sum, so that no sum passes a word (ruling R111 of 2026-11-11: an
// uploaded velocity is any word, not a capped one). For a term above 0
// the sum can pass the top of a word alone: when vel_y is above cap -
// term the sum is above the cap and the clamp gives the cap; else the
// sum is at most the cap and at least vel_y, a word. For a term under 0
// the mirror: when vel_y is under -cap - term the clamp gives -cap; else
// the sum is at least -cap and under vel_y. Both bounds are words (the
// term's magnitude is under the cap). So the stored word is the twin's
// clampi for every word of vel_y.
//
// A substep the solver sleeps through runs no stage (design 6.4): every
// invocation returns first when idle() holds (liquid_grid.glslinc), before
// it reads or writes a word of the state.

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict buffer Changed { int changed[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer U { int u[]; };
layout(set = 0, binding = 4, std430) restrict readonly buffer V { int v[]; };
layout(set = 0, binding = 5, std430) restrict readonly buffer UOld { int u_old[]; };
layout(set = 0, binding = 6, std430) restrict readonly buffer VOld { int v_old[]; };
layout(set = 0, binding = 7, std430) restrict readonly buffer Type { int type[]; };
layout(set = 0, binding = 8, std430) restrict readonly buffer Dominant { int dominant[]; };
layout(set = 0, binding = 9, std430) restrict readonly buffer FillAll { int fill_all[]; };
layout(set = 0, binding = 10, std430) restrict readonly buffer Obstacle { int obstacle[]; };
layout(set = 0, binding = 11, std430) restrict readonly buffer SubstanceDensity { int substance_density[]; };
layout(set = 0, binding = 12, std430) restrict readonly buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_PARTICLES
#define LIQUID_GRID_SUPPORT
#define LIQUID_GRID_DRIVER
#define LIQUID_GRID_STORE
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc e3e230612a0b823dd402c30c37ef8f86

// The face f of one of the four lattices LiqG2p.run samples: 0 the new u
// faces, 1 the saved ones (u_old), 2 the new v faces, 3 the saved ones.
int face_word(int lattice, int f) {
    if (lattice == 0) {
        return u[f];
    }
    if (lattice == 1) {
        return u_old[f];
    }
    if (lattice == 2) {
        return v[f];
    }
    return v_old[f];
}

// LiqG2p.sample: the bilinear sample of one lattice at (sx, sy), the sum
// of weight * face over the stencil's faces that exist divided by the
// actual weight sum by orientation (R12); 0 when that sum is 0.
int sample_lattice(int lattice, int sx, int sy, int top_x, int top_y, int stride) {
    int face[4];
    int weight[4];
    stencil(sx, sy, top_x, top_y, stride, face, weight);
    int acc_hi = 0;
    uint acc_lo = 0u;
    int wsum = 0;
    for (int n = 0; n < 4; n++) {
        if (face[n] >= 0) {
            int term_hi;
            uint term_lo;
            mul64(weight[n], face_word(lattice, face[n]), term_hi, term_lo);
            int sum_hi;
            uint sum_lo;
            add64(acc_hi, acc_lo, term_hi, term_lo, sum_hi, sum_lo);
            acc_hi = sum_hi;
            acc_lo = sum_lo;
            wsum += weight[n];
        }
    }
    if (wsum == 0) {
        return 0;
    }
    return div_oriented64(acc_hi, acc_lo, wsum);
}

// LiqG2p._blend: vel + (pic - old) * FLIP_NUM / FLIP_DEN + (pic - vel) *
// (FLIP_DEN - FLIP_NUM) / FLIP_DEN, the quotients by orientation.
int blend(int vel, int pic, int old) {
    int delta = pic - old;
    int pull = pic - vel;
    return vel + mul_div_oriented(delta, k.flip_num, k.flip_den) + mul_div_oriented(pull, k.flip_den - k.flip_num, k.flip_den);
}

// LiqG2p.blends: whether stage 13 blends live particle i, its cell
// TYPE_FLUID, or TYPE_AIR with the cell below carrying it (R25, on the fit
// test).
bool blends(int i) {
    int t = type[cell_of_particle(i)];
    return t == TYPE_FLUID || (t == TYPE_AIR && carried_below(i));
}

// LiqG2p.field_at_rest (S20): whether the four samples, the new field's
// (pic) and the saved one's (old) on both axes, are all under
// REST_SPEED_Q in magnitude, each compared with both ends of the open
// range.
bool field_at_rest(int pic_x, int old_x, int pic_y, int old_y) {
    int rest = k.rest_speed_q;
    return pic_x > -rest && pic_x < rest && old_x > -rest && old_x < rest
        && pic_y > -rest && pic_y < rest && old_y > -rest && old_y < rest;
}

// LiqG2p.run for particle i
void g2p(int i) {
    int base = i * PARTICLE_WORDS;
    if (particles[base + W_AMOUNT] == 0 || !blends(i)) {
        return;
    }
    int w = k.width;
    int h = k.height;
    int px = particles[base + W_POS_X];
    int py = particles[base + W_POS_Y];
    int pic_x = sample_lattice(0, px, py - HALF, w, h - 1, w + 1);
    int old_x = sample_lattice(1, px, py - HALF, w, h - 1, w + 1);
    int pic_y = sample_lattice(2, px - HALF, py, w - 1, h, w);
    int old_y = sample_lattice(3, px - HALF, py, w - 1, h, w);
    if (field_at_rest(pic_x, old_x, pic_y, old_y)) {
        old_x = pic_x;
        old_y = pic_y;
    }
    int vx = blend(particles[base + W_VEL_X], pic_x, old_x);
    int vy = blend(particles[base + W_VEL_Y], pic_y, old_y);
    int rest = k.rest_speed_q;
    if (vx > -rest && vx < rest && vy > -rest && vy < rest) {
        vx = 0;
        vy = 0;
    }
    set_particle(i, W_VEL_X, clamp(vx, -k.vel_cap_q, k.vel_cap_q));
    set_particle(i, W_VEL_Y, clamp(vy, -k.vel_cap_q, k.vel_cap_q));
}

// LiqBuoyancy._quantum: GRAVITY_SUBSTEP_Q * (rho_self - rho_amb) /
// max(rho_self, rho_amb) by orientation, for two positive densities.
int quantum(int rho_self, int rho_amb) {
    int hi;
    uint lo;
    mul64(k.gravity_substep_q, rho_self - rho_amb, hi, lo);
    return div_oriented64(hi, lo, max(rho_self, rho_amb));
}

// LiqBuoyancy.run for particle i: gas alone.
void buoyancy(int i) {
    int base = i * PARTICLE_WORDS;
    if (particles[base + W_AMOUNT] == 0 || particles[base + W_KIND] != KIND_GAS) {
        return;
    }
    int c = cell_of_particle(i);
    if (type[c] != TYPE_FLUID || rests_in_medium(i)) {
        return;
    }
    int term = quantum(substance_density[particles[base + W_SUBSTANCE]], substance_density[dominant_of(c)]);
    if (term == 0) {
        return;
    }
    int vy = particles[base + W_VEL_Y];
    int cap = k.vel_cap_q;
    if (term > 0) {
        vy = (vy > cap - term) ? cap : clamp(vy + term, -cap, cap);
    } else {
        vy = (vy < -cap - term) ? -cap : clamp(vy + term, -cap, cap);
    }
    set_particle(i, W_VEL_Y, vy);
}

void main() {
    if (idle()) {
        return;
    }
    int i = int(gl_GlobalInvocationID.x);
    if (i >= sc.live) {
        return;
    }
    if (k.part == 0) {
        g2p(i);
    } else {
        buoyancy(i);
    }
}
