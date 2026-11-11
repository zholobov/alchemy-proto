#[compute]
#version 450

// liq_p2g: the two particle-to-grid stages of the substep (liquids design
// 2026-11-02, 6.1 stages 2 and 3b, 6.2 and 6.6; bounds B2 and B3; rulings
// R10, R11, R23 and R24), each the transcription of its twin class and
// bit-equal to it, selected by the push block's `part`:
//   part 0  LiqP2g.run (src/liquids/twin/stage_p2g.gd), stage 2: every
//           live particle adds vel * weight and weight to the four u faces
//           and the four v faces around it, and its amount, its energy
//           and, for a liquid, its viscosity to its cell;
//   part 1  LiqMass.run (src/liquids/twin/stage_mass.gd), stage 3b: every
//           live particle adds amount * rho_used to its cell's mass sum,
//           rho_used the density the particle loads its cell with, by the
//           predicate of LiqBuoyancy (src/liquids/twin/stage_buoyancy.gd:
//           rests_in_medium, is_majority, supported, carried_below), which
//           reads stage 3's dominant and fill_all and the obstacle mask.
// The mass was stage 2's until ruling R24 moved it behind stage 3, which
// is why the two share this file: both are a dispatch over the particles
// whose only shared writes are sums.
//
// One invocation per particle slot under `live`; a dead particle (amount
// 0) adds nothing (R10). Order-free (exact S1, S4, P3): an invocation reads
// its own particle and, in part 1, grid words stage 3 wrote before this
// dispatch began; every write is an integer atomic add. A one-word sum (a
// weight, an amount) is the sum of its terms in any order. A two-word sum
// (a face's vel * weight, a cell's energy, viscosity and mass; B3) takes
// the term's low word by an atomic add and the term's high word plus the
// carry by a second one, the carry read from the value the first add
// returned: 1 when the low word wrapped at that add. However the adds
// interleave, the low word passes 2^32 as often as the low terms' total
// holds it, so the carries add up to the same number and the two words
// are the 64-bit sum the twin forms through LiquidMath.add64 in index
// order.

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(push_constant, std430) uniform Constants {
    int width; int height; int sub_cap; int capacity;
    int run_seed_lo; int run_seed_hi;
    int substeps_per_tick; int vel_cap_q; int gravity_substep_q;
    int weight_shift; int inv_rho_shift; int fluid_fill_q;
    int density_stiffness_q; int p_settle_q; int visc_rate_den;
    int flip_num; int flip_den; int rest_speed_q; int liq_min_q;
    int spawn_amount_q; int spigot_spread_q; int t_ambient_q;
    int merge_slots; int merge_above; int split_below;
    int split_offset_q; int part; int reserved_1;
} k;

layout(set = 0, binding = 0, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict readonly buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict buffer AccULo { int acc_u_lo[]; };
layout(set = 0, binding = 3, std430) restrict buffer AccUHi { int acc_u_hi[]; };
layout(set = 0, binding = 4, std430) restrict buffer AccUW { int acc_u_w[]; };
layout(set = 0, binding = 5, std430) restrict buffer AccVLo { int acc_v_lo[]; };
layout(set = 0, binding = 6, std430) restrict buffer AccVHi { int acc_v_hi[]; };
layout(set = 0, binding = 7, std430) restrict buffer AccVW { int acc_v_w[]; };
layout(set = 0, binding = 8, std430) restrict buffer CellAmountLiquid { int cell_amount_liquid[]; };
layout(set = 0, binding = 9, std430) restrict buffer CellAmountAll { int cell_amount_all[]; };
layout(set = 0, binding = 10, std430) restrict buffer CellEnergyLo { int cell_energy_lo[]; };
layout(set = 0, binding = 11, std430) restrict buffer CellEnergyHi { int cell_energy_hi[]; };
layout(set = 0, binding = 12, std430) restrict buffer CellViscLo { int cell_visc_lo[]; };
layout(set = 0, binding = 13, std430) restrict buffer CellViscHi { int cell_visc_hi[]; };
layout(set = 0, binding = 14, std430) restrict buffer CellViscW { int cell_visc_w[]; };
layout(set = 0, binding = 15, std430) restrict buffer CellSubAmount { int cell_sub_amount[]; };
layout(set = 0, binding = 16, std430) restrict readonly buffer SubstanceViscosity { int substance_viscosity[]; };
layout(set = 0, binding = 17, std430) restrict readonly buffer SubstanceDensity { int substance_density[]; };
layout(set = 0, binding = 18, std430) restrict readonly buffer Dominant { int dominant[]; };
layout(set = 0, binding = 19, std430) restrict readonly buffer FillAll { int fill_all[]; };
layout(set = 0, binding = 20, std430) restrict readonly buffer Obstacle { int obstacle[]; };
layout(set = 0, binding = 21, std430) restrict buffer CellMassLo { int cell_mass_lo[]; };
layout(set = 0, binding = 22, std430) restrict buffer CellMassHi { int cell_mass_hi[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc af5bfbe62ac0d9dba2067bbba9daacf5

const int POS_SHIFT = 16;
const int POS_ONE = 65536;
const int FRAC_ONE = 1048576;
const int PARTICLE_WORDS = 16;
const int W_POS_X = 0;
const int W_POS_Y = 1;
const int W_VEL_X = 2;
const int W_VEL_Y = 3;
const int W_SUBSTANCE = 4;
const int W_KIND = 5;
const int W_AMOUNT = 6;
const int W_ENERGY = 7;
const int KIND_LIQUID = 0;
const int KIND_GAS = 1;
// LiqP2g.HALF and LiqP2g.FRAC_MASK
const int HALF = 32768;
const int FRAC_MASK = 65535;

// The low word of the unsigned 64-bit value hi * 2^32 + lo shifted right
// by s, for 0 < s < 32 and a value under 2^(32 + s), so that nothing is
// lost above: the floor a twin stage takes by a native shift of a
// non-negative value (B5).
uint shr64(uint hi, uint lo, uint s) {
    return (hi << (32u - s)) | (lo >> s);
}

// (a * b) >> s for unsigned words whose product shifted fits a word: the
// product as two words by umulExtended, shifted by shr64.
uint mul_shr(uint a, uint b, uint s) {
    uint hi;
    uint lo;
    umulExtended(a, b, hi, lo);
    return shr64(hi, lo, s);
}

// The carry LiquidMath.add64 takes from its low words, formed after the
// fact: `was` is the low word an atomic add found and `term` what it
// added; the sum wrapped exactly when it is smaller than the word found.
int carry_of(uint was, uint term) {
    return ((was + term) < was) ? 1 : 0;
}

// LiquidState.cell_of_particle
int cell_of_particle(int i) {
    int base = i * PARTICLE_WORDS;
    int cx = particles[base + W_POS_X] >> POS_SHIFT;
    int cy = particles[base + W_POS_Y] >> POS_SHIFT;
    return cy * k.width + cx;
}

// LiqP2g.stencil: the bilinear stencil of the sample (sx, sy) on one
// lattice, its faces indexed 0 to top_x by 0 to top_y with `stride` faces
// per row: the faces (x0, y0), (x0 + 1, y0), (x0, y0 + 1), (x0 + 1, y0 + 1)
// and their weights, a face past the lattice's end -1. The weight product
// reaches 2^32 when both fractions are 0, so it is formed in two words.
void stencil(int sx, int sy, int top_x, int top_y, int stride, out int face[4], out int weight[4]) {
    int gx = clamp(sx, 0, top_x * POS_ONE);
    int gy = clamp(sy, 0, top_y * POS_ONE);
    int x0 = gx >> POS_SHIFT;
    int y0 = gy >> POS_SHIFT;
    int fx = gx & FRAC_MASK;
    int fy = gy & FRAC_MASK;
    int cx = POS_ONE - fx;
    int cy = POS_ONE - fy;
    bool right = x0 + 1 <= top_x;
    bool below = y0 + 1 <= top_y;
    int f0 = y0 * stride + x0;
    face[0] = f0;
    face[1] = right ? f0 + 1 : -1;
    face[2] = below ? f0 + stride : -1;
    face[3] = (right && below) ? f0 + stride + 1 : -1;
    uint shift = uint(k.weight_shift);
    weight[0] = int(mul_shr(uint(cx), uint(cy), shift));
    weight[1] = int(mul_shr(uint(fx), uint(cy), shift));
    weight[2] = int(mul_shr(uint(cx), uint(fy), shift));
    weight[3] = int(mul_shr(uint(fx), uint(fy), shift));
}

// LiqBuoyancy.is_majority
bool is_majority(int i) {
    return particles[i * PARTICLE_WORDS + W_SUBSTANCE] == dominant[cell_of_particle(i)];
}

// LiqBuoyancy.carried_below
bool carried_below(int i) {
    int below = cell_of_particle(i) + k.width;
    if (below >= k.width * k.height || obstacle[below] == 1) {
        return true;
    }
    if (fill_all[below] < FRAC_ONE) {
        return false;
    }
    return substance_density[dominant[below]] >= substance_density[particles[i * PARTICLE_WORDS + W_SUBSTANCE]];
}

// LiqBuoyancy.supported
bool supported(int i) {
    int c = cell_of_particle(i);
    int rho_self = substance_density[particles[i * PARTICLE_WORDS + W_SUBSTANCE]];
    int rho_amb = substance_density[dominant[c]];
    if (rho_self == rho_amb) {
        return false;
    }
    if (rho_self > rho_amb) {
        return carried_below(i);
    }
    int dest = c - k.width;
    if (dest < 0 || obstacle[dest] == 1) {
        return true;
    }
    if (particles[i * PARTICLE_WORDS + W_KIND] != KIND_GAS && fill_all[dest] < k.fluid_fill_q) {
        return true;
    }
    if (fill_all[dest] < FRAC_ONE) {
        return false;
    }
    return substance_density[dominant[dest]] <= rho_self;
}

// LiqBuoyancy.rests_in_medium
bool rests_in_medium(int i) {
    return is_majority(i) || supported(i);
}

// LiqP2g.run for particle i: LiqP2g._scatter on each lattice, LiqP2g._add
// for every face of the stencil that exists, then the cell's sums.
void p2g(int i) {
    int w = k.width;
    int h = k.height;
    int base = i * PARTICLE_WORDS;
    int px = particles[base + W_POS_X];
    int py = particles[base + W_POS_Y];
    int vx = particles[base + W_VEL_X];
    int vy = particles[base + W_VEL_Y];
    int sub = particles[base + W_SUBSTANCE];
    int kind = particles[base + W_KIND];
    int amount = particles[base + W_AMOUNT];
    int energy = particles[base + W_ENERGY];
    if (amount == 0) {
        return;
    }
    int face[4];
    int weight[4];
    stencil(px, py - HALF, w, h - 1, w + 1, face, weight);
    for (int n = 0; n < 4; n++) {
        if (face[n] >= 0) {
            int prod_hi;
            uint prod_lo;
            mul64(vx, weight[n], prod_hi, prod_lo);
            uint was = uint(atomicAdd(acc_u_lo[face[n]], int(prod_lo)));
            atomicAdd(acc_u_hi[face[n]], prod_hi + carry_of(was, prod_lo));
            atomicAdd(acc_u_w[face[n]], weight[n]);
        }
    }
    stencil(px - HALF, py, w - 1, h, w, face, weight);
    for (int n = 0; n < 4; n++) {
        if (face[n] >= 0) {
            int prod_hi;
            uint prod_lo;
            mul64(vy, weight[n], prod_hi, prod_lo);
            uint was = uint(atomicAdd(acc_v_lo[face[n]], int(prod_lo)));
            atomicAdd(acc_v_hi[face[n]], prod_hi + carry_of(was, prod_lo));
            atomicAdd(acc_v_w[face[n]], weight[n]);
        }
    }
    int c = cell_of_particle(i);
    atomicAdd(cell_amount_all[c], amount);
    if (kind != KIND_GAS) {
        atomicAdd(cell_amount_liquid[c], amount);
    }
    atomicAdd(cell_sub_amount[c * k.sub_cap + sub], amount);
    uint energy_was = uint(atomicAdd(cell_energy_lo[c], energy));
    atomicAdd(cell_energy_hi[c], carry_of(energy_was, uint(energy)));
    if (kind == KIND_LIQUID) {
        int visc_hi;
        uint visc_lo;
        mul64(amount, substance_viscosity[sub], visc_hi, visc_lo);
        uint visc_was = uint(atomicAdd(cell_visc_lo[c], int(visc_lo)));
        atomicAdd(cell_visc_hi[c], visc_hi + carry_of(visc_was, visc_lo));
        atomicAdd(cell_visc_w[c], amount);
    }
}

// LiqMass.run for particle i
void mass_of(int i) {
    int base = i * PARTICLE_WORDS;
    int amount = particles[base + W_AMOUNT];
    if (amount == 0) {
        return;
    }
    int c = cell_of_particle(i);
    int sub = rests_in_medium(i) ? dominant[c] : particles[base + W_SUBSTANCE];
    int mass_hi;
    uint mass_lo;
    mul64(amount, substance_density[sub], mass_hi, mass_lo);
    uint was = uint(atomicAdd(cell_mass_lo[c], int(mass_lo)));
    atomicAdd(cell_mass_hi[c], mass_hi + carry_of(was, mass_lo));
}

void main() {
    int i = int(gl_GlobalInvocationID.x);
    if (i >= sc.live) {
        return;
    }
    if (k.part == 0) {
        p2g(i);
    } else {
        mass_of(i);
    }
}
