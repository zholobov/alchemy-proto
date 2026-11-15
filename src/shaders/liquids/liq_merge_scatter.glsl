#[compute]
#version 450

// liq_merge_scatter: the scatter of the boundary's merge (liquids design
// 2026-11-02, 3 step 1 and 7.2; bounds B1 and B3; exact P3, S1 and S4;
// rulings R9, R10 and R88; plan Task 21a), the transcription of
// LiqMerge._scatter (src/liquids/twin/stage_merge.gd), bit-equal to it in
// what it leaves: the merge's scratch (per (cell, substance, kind) the
// amount sum, the energy sum in two words, the particle count and the two
// solute sums) and the particles the twin logs whole. Four parts, selected
// by the push block's `part`:
//   part 0  one invocation per cell: every entry of the cell's scratch
//           zeroed and its two solute claims set to none (RB_NONE); the
//           invocation of cell 0 also zeroes the count of overflow entries
//           in the readback buffer's header. The scratch is zeroed here,
//           at the readback's start, and not at its end: a readback may
//           follow a readback with no substep between (design 6.4);
//   part 1  one invocation per particle slot under `live`: a live particle
//           (amount above 0; a dead one is absent, R10) that carries a
//           solute id offers its index as its entry's first claim, an
//           atomic min into the entry's merge_solute_a;
//   part 2  one invocation per particle slot: a live particle that carries
//           exactly one id other than its entry's first offers its index
//           as the second claim, an atomic min into merge_solute_b;
//   part 3  one invocation per particle slot: a live particle each of
//           whose ids is the entry's first or second adds its amount, its
//           energy (the low word by an atomic add, the carry read from the
//           word that add found, carry_of: the twin's add64) and 1 to its
//           entry, and each solute amount to the sum of its id; a particle
//           that brings another id is not scattered: it reserves an entry
//           of the overflow list by an atomic add on the list's count and
//           writes itself there whole, with its index as the entry's key.
// The order-free form of the twin's claims, and why it judges every
// particle as the twin's index-order walk does, is set out in
// liquid_readback.glslinc. Each part is order-free (exact S1): a minimum
// and an integer sum are the same in any order, an invocation of part 0
// writes its own cell's entries alone, and an overflow entry is written by
// the one invocation that reserved it; the entries' order in the buffer is
// the order the threads reserved them in, which is why each carries a key
// the solver orders them by (LiquidReadbackLayout.unpack: the logged
// particles in index order, as the twin's walk appends them).
//
// The roads (B1). An amount sum and a solute sum are one word, as the twin
// asserts each fits (LiquidState.store); the energy sum is two. An index
// into the scratch is formed from a particle's cell, substance and kind,
// each held to its range (merge_entry); a claim read back is a particle
// index held to the pool's slots (first_id, second_id); an overflow entry
// is written only where the count the atomic add returned lies in the
// list's room. No loop's bound is a word of a buffer: part 0 walks sub_cap
// times the three kinds, the push block's words. A cell of any number of
// particles costs what its particles cost anywhere: no part walks a cell's
// run, so 4_096 particles in one cell are 4_096 invocations that add to the
// same few words.
//
// The range (the review of Task 20's I1). The particle parts run on the
// slots under the device's live count, `sc.live`, and on no slot past it:
// after an upload or a compaction those slots hold particles that look
// alive.
//
// A boundary stage does not sleep and is not halted: the readback runs
// whatever the driver's verdict, and a fault the device holds is what the
// readback reports, so no part asks idle().

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict readonly buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict buffer MergeAmount { int merge_amount[]; };
layout(set = 0, binding = 3, std430) restrict buffer MergeEnergyLo { int merge_energy_lo[]; };
layout(set = 0, binding = 4, std430) restrict buffer MergeEnergyHi { int merge_energy_hi[]; };
layout(set = 0, binding = 5, std430) restrict buffer MergeCount { int merge_count[]; };
layout(set = 0, binding = 6, std430) restrict buffer MergeSoluteA { int merge_solute_a[]; };
layout(set = 0, binding = 7, std430) restrict buffer MergeSoluteAmtA { int merge_solute_amt_a[]; };
layout(set = 0, binding = 8, std430) restrict buffer MergeSoluteB { int merge_solute_b[]; };
layout(set = 0, binding = 9, std430) restrict buffer MergeSoluteAmtB { int merge_solute_amt_b[]; };
layout(set = 0, binding = 10, std430) restrict buffer Readback { int readback[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc 419d95e2795ff7615a136e2e45e03ba8
#define LIQUID_GRID_PARTICLES
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc e989b0c58d48c300577467534eb00985
#define LIQUID_READBACK_PARTICLES
#define LIQUID_READBACK_CLAIMS
#include "liquid_readback.glslinc"
// include-hash liquid_readback.glslinc 733a8f4062588a8acd931063a84685c6

// Part 0: LiqMerge._scatter's eight fills, for the entries of cell c
void clear_cell(int c) {
    for (int sub = 0; sub < k.sub_cap; sub++) {
        for (int kind = 0; kind < MERGE_KINDS; kind++) {
            int at = merge_index(c, sub, kind);
            merge_amount[at] = 0;
            merge_energy_lo[at] = 0;
            merge_energy_hi[at] = 0;
            merge_count[at] = 0;
            merge_solute_a[at] = RB_NONE;
            merge_solute_amt_a[at] = 0;
            merge_solute_b[at] = RB_NONE;
            merge_solute_amt_b[at] = 0;
        }
    }
    if (c == 0) {
        readback[RB_OVERFLOW_COUNT] = 0;
    }
}

// Part 1: the first claim of particle i's entry
void first_claim(int i) {
    int base = i * PARTICLE_WORDS;
    if (particles[base + W_AMOUNT] == 0) {
        return;
    }
    if (particles[base + W_SOLUTE_A] == 0 && particles[base + W_SOLUTE_B] == 0) {
        return;
    }
    atomicMin(merge_solute_a[merge_entry(i)], i);
}

// Part 2: the second claim of particle i's entry
void second_claim(int i) {
    if (particles[i * PARTICLE_WORDS + W_AMOUNT] == 0) {
        return;
    }
    int at = merge_entry(i);
    int first = first_id(at);
    if (first == 0) {
        return;
    }
    if (other_id(i, first) != 0) {
        atomicMin(merge_solute_b[at], i);
    }
}

// LiqMerge._add_solute: a solute slot's amount added to the entry's sum of
// its id, the first sum for the entry's first id, else the second
void add_solute(int at, int id, int amount, int first) {
    if (id == 0) {
        return;
    }
    if (id == first) {
        atomicAdd(merge_solute_amt_a[at], amount);
    } else {
        atomicAdd(merge_solute_amt_b[at], amount);
    }
}

// Part 3: LiqMerge._scatter's loop body for particle i
void scatter(int i) {
    int base = i * PARTICLE_WORDS;
    int amount = particles[base + W_AMOUNT];
    if (amount == 0) {
        return;
    }
    int at = merge_entry(i);
    int first = first_id(at);
    int second = second_id(at, first);
    int id_a = particles[base + W_SOLUTE_A];
    int id_b = particles[base + W_SOLUTE_B];
    int energy = particles[base + W_ENERGY];
    bool fits_a = id_a == 0 || id_a == first || id_a == second;
    bool fits_b = id_b == 0 || id_b == first || id_b == second;
    if (!(fits_a && fits_b)) {
        int n = atomicAdd(readback[RB_OVERFLOW_COUNT], 1);
        if (n >= 0 && n < list_room()) {
            int o = overflow_base() + n * RB_OVERFLOW_WORDS;
            readback[o + RB_O_KEY] = i;
            readback[o + RB_O_CELL] = cell_of_particle(i);
            readback[o + RB_O_SUBSTANCE] = particles[base + W_SUBSTANCE];
            readback[o + RB_O_KIND] = particles[base + W_KIND];
            readback[o + RB_O_AMOUNT] = amount;
            readback[o + RB_O_ENERGY_LO] = energy;
            readback[o + RB_O_ENERGY_HI] = sign_word(energy);
            readback[o + RB_O_SOLUTE_A] = id_a;
            readback[o + RB_O_SOLUTE_AMT_A] = particles[base + W_SOLUTE_AMT_A];
            readback[o + RB_O_SOLUTE_B] = id_b;
            readback[o + RB_O_SOLUTE_AMT_B] = particles[base + W_SOLUTE_AMT_B];
        }
        return;
    }
    atomicAdd(merge_amount[at], amount);
    uint was = uint(atomicAdd(merge_energy_lo[at], energy));
    atomicAdd(merge_energy_hi[at], carry_of(was, uint(energy)));
    atomicAdd(merge_count[at], 1);
    add_solute(at, id_a, particles[base + W_SOLUTE_AMT_A], first);
    add_solute(at, id_b, particles[base + W_SOLUTE_AMT_B], first);
}

// LiqMerge._scatter, its fills and its loop as the parts above
void main() {
    int i = int(gl_GlobalInvocationID.x);
    if (k.part == 0) {
        if (i < k.width * k.height) {
            clear_cell(i);
        }
        return;
    }
    if (i >= sc.live) {
        return;
    }
    if (k.part == 1) {
        first_claim(i);
    } else if (k.part == 2) {
        second_claim(i);
    } else {
        scatter(i);
    }
}
