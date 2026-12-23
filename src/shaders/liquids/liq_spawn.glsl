#[compute]
#version 450

// liq_spawn: the boundary's spawns (liquids design 2026-11-02, 4, 5 and
// 7.3; exact P2, P3, S1; bound B1; rulings R79, R108 and R120; plan Task
// 21b), the transcription of LiqSpawn.run
// (src/liquids/twin/stage_spawn.gd), bit-equal to it, on the entries the
// CPU formed (LiqSpawn.expand: a request of more than a cell enters as
// several particles, each with its rank in its cell; the division of a
// request is a 64-bit line the CPU runs) and wrote into `spawns`
// (LiquidApplyLayout.pack_spawns).
//
// The twin appends the entries in their order while the pool has a free
// slot and refuses the tail (ruling R108). An append has an order, so the
// stage has two parts, selected by the push block's `part`:
//   part 0  the invocation of index 0 alone: the count taken is the
//           lesser of the entries handed and the slots the pool has free,
//           capacity - live, read after the compaction that precedes the
//           spawns; the header takes the slot of the first entry taken
//           (SP_FIRST, the live count as it stood) and the count (SP_TAKEN)
//           for part 1, `live` moves on by the count, the readback
//           buffer's header takes the count (RB_SPAWNS_TAKEN: the next
//           readback reports it, and the bridge hands the refused tail
//           again), and the changed flag is set when an entry was taken
//           (the twin's `if taken > 0`). The part is dispatched over one
//           group of this file's 64 invocations, and its first line is
//           the test that lets the first of them alone run (ruling R113);
//   part 1  one invocation per entry taken: entry n lands in the slot
//           SP_FIRST + n, the index the twin's n-th append has, with the
//           twin's words: the position inside the entry's cell at the two
//           fractions of FixedMath.hash32(run_seed, tick, cell, rank), the
//           velocity, the carries and the solutes 0, the entry's
//           substance, kind, amount and energy.
// An entry the pool does not take changes nothing: its slot is not
// written and the entries taken keep the ranks, and so the positions,
// they had.
//
// Every word of the slot is written (the stale-slot shape; ruling R114):
// after a compaction the slot may hold the words of a particle that
// looked alive there, and a spawn that left one of them would differ
// from the twin's append.
//
// Order-free (exact S1, P3). Part 0 is one invocation. In part 1 entry n
// writes the slot SP_FIRST + n alone, and reads the header and its own
// entry, which no invocation of the part writes.
//
// No value the source assigns once from a buffer read, directly, by an
// expression or through a function that stores nothing, is used behind a
// store to its word (ruling R131 of 2026-11-11 as R165 of 2026-11-16 words
// it; liq_merge_split's header has the rule whole, what stands outside it,
// its one exception, and what the Vulkan path of this machine makes of
// each form). Part 0 forms the count taken from the entries handed and the
// live count, and stores the live count last, behind every other use of
// the first slot and of the count taken: the header's two words, the
// readback's word and the flag's test. Part 1 reads the header and its own
// entry, which no invocation of the part stores, and nothing from the
// particle buffer it writes. (Until the safety item's part 3, 2026-11-15,
// the live count was stored before the readback's word and the flag. That
// form was right on both drivers of this machine, the live count's plain
// store standing in open_spawns' own text between the reads and those
// uses; it is not kept, because the rule does not lean on what a
// translator keeps.)
//
// The roads (B1). The entries handed and the live count are held to the
// pool where they are read, so the count taken is at most the free slots
// and no slot past the pool is written; an entry's cell is held to the
// grid's cells. The range check of the requests
// (LiquidApplyLayout.spawn_fault) holds each entry's substance, kind,
// amount and energy to what the twin asserts, before anything goes up.
//
// The boundary does not sleep: the stage asks the fault alone (halted).

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict buffer Changed { int changed[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer Driver { int driver[]; };
layout(set = 0, binding = 4, std430) restrict buffer Spawns { int spawns[]; };
layout(set = 0, binding = 5, std430) restrict buffer Readback { int readback[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc 419d95e2795ff7615a136e2e45e03ba8
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc 902d1b850fc300ecc7566ed10faf4fe2
#include "liquid_readback.glslinc"
// include-hash liquid_readback.glslinc 733a8f4062588a8acd931063a84685c6
#define LIQUID_APPLY_HALT
#include "liquid_apply.glslinc"
// include-hash liquid_apply.glslinc 1ff9a3f52c81f73b8e8ff01ae93a892c

// LiqSpawn.run's count and its last lines: how many entries the pool
// takes, where they land, and what the count leaves behind.
void open_spawns() {
    int count = clamp(spawns[SP_COUNT], 0, k.capacity);
    int first = clamp(sc.live, 0, k.capacity);
    int taken = min(count, k.capacity - first);
    spawns[SP_FIRST] = first;
    spawns[SP_TAKEN] = taken;
    readback[RB_SPAWNS_TAKEN] = taken;
    if (taken > 0) {
        changed[flag_word()] = 1;
    }
    sc.live = first + taken;
}

// LiqSpawn.run's append of entry n: every word of its slot.
void spawn_entry(int n) {
    int at = SP_HEADER_WORDS + n * SP_ENTRY_WORDS;
    int cell = clamp(spawns[at + SP_E_CELL], 0, k.width * k.height - 1);
    uint draw = hash32(uint(k.run_seed_hi), uint(k.run_seed_lo), uint(k.tick_hi), uint(k.tick_lo), 0u, uint(cell), 0u,
            uint(spawns[at + SP_E_RANK]));
    int base = clamp(spawns[SP_FIRST] + n, 0, k.capacity - 1) * PARTICLE_WORDS;
    for (int word = 0; word < PARTICLE_WORDS; word++) {
        particles[base + word] = 0;
    }
    particles[base + W_POS_X] = (cell % k.width) * POS_ONE + int(draw & 65535u);
    particles[base + W_POS_Y] = (cell / k.width) * POS_ONE + int((draw >> 16) & 65535u);
    particles[base + W_SUBSTANCE] = spawns[at + SP_E_SUBSTANCE];
    particles[base + W_KIND] = spawns[at + SP_E_KIND];
    particles[base + W_AMOUNT] = spawns[at + SP_E_AMOUNT];
    particles[base + W_ENERGY] = spawns[at + SP_E_ENERGY];
}

// LiqSpawn.run, as the parts above
void main() {
    if (halted()) {
        return;
    }
    if (k.part == 0) {
        if (gl_GlobalInvocationID.x == 0u) {
            open_spawns();
        }
    } else {
        int n = int(gl_GlobalInvocationID.x);
        if (n < clamp(spawns[SP_TAKEN], 0, k.capacity)) {
            spawn_entry(n);
        }
    }
}
