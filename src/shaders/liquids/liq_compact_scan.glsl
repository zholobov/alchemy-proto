#[compute]
#version 450

// liq_compact_scan: the prefix sum of the boundary's compaction (liquids
// design 2026-11-02, 5 and 7.3; exact P3, R3, S1; ruling R10; plan Task
// 21b), the first half of LiqCompact.run
// (src/liquids/twin/stage_compact.gd); liq_compact_scatter then moves the
// survivors, and the two together are bit-equal to the twin: a particle
// whose amount is 0 is dead, the survivors keep their order, each at the
// index the count of the survivors before it names, and `live` is their
// count.
//
// The twin walks the particles in index order and counts as it goes.
// Threads have no index order, so the count of the survivors before a
// particle is formed in two steps: by block of COMPACT_BLOCK slots here,
// and within the particle's own block by the scatter. Three parts, the
// dispatches of one stage selected by the push block's `part`:
//   part 0  one invocation per block: the block's word of `compaction` is
//           zeroed;
//   part 1  one invocation per particle slot under the device's live
//           count: a survivor (amount not 0) adds 1 to its block's word,
//           an atomic add;
//   part 2  the invocation of index 0 alone, a serial walk over the
//           blocks: each block's word takes the count of the survivors in
//           the blocks before it, the running sum; the header takes the
//           live count the compaction found (CO_OLD) and the count of the
//           survivors (CO_NEW), and `live` becomes that count. The part is
//           dispatched over one group of this file's 64 invocations, and
//           its first line is the test that lets the first of them alone
//           walk (ruling R113).
//
// The range (the stale-slot shape; ruling R114). Part 1 counts the slots
// under `sc.live` and no other: after a compaction the slots past the
// count still hold the words of particles that look alive, and counting
// one would make room for it among the survivors.
//
// Order-free (exact S1, P3). Part 0 writes each word once. Part 1's only
// writes are integer atomic adds, whose sum is the count whatever the
// order. Part 2 is one invocation. Every value is a count at most the
// capacity (B1).
//
// The roads. The serial walk is bounded by the count of the blocks, a
// function of the push block's capacity (1728 blocks at the sandbox's
// 96x72). The live count the scalars hold is held to the pool where it is
// read.
//
// No value the source assigns once from a buffer read, directly, by an
// expression or through a function that stores nothing, is used behind a
// store to its word (ruling R131 of 2026-11-11 as R165 of 2026-11-16 words
// it; liq_merge_split's header has the rule whole, what stands outside it,
// its one exception, and what the Vulkan path of this machine makes of
// each form). The walk of part 2 reads a block's count and stores the
// running sum in its place: the count is added to the sum before the
// store. The running sum is carried from block to block, a local assigned
// at every block and so outside the rule by its subject (F16): a sum of
// counts each read before its word was stored, which names no word to read
// again; the live count is read once, for CO_OLD, before its own store.
// (Until the safety item's part 3, 2026-11-15, the count was kept in a
// local and added behind the store. That form was right on both drivers of
// this machine, the plain store standing in sum_blocks' own text between
// the read and that use; it is not kept, because the rule does not lean on
// what a translator keeps.)
//
// The boundary does not sleep: the stage asks the fault alone (halted).

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict readonly buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict readonly buffer Driver { int driver[]; };
layout(set = 0, binding = 3, std430) restrict buffer Compaction { int compaction[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc 419d95e2795ff7615a136e2e45e03ba8
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc 3fa9d0dc56d78da04ed36ea95095b4f7
#define LIQUID_APPLY_HALT
#include "liquid_apply.glslinc"
// include-hash liquid_apply.glslinc 1ff9a3f52c81f73b8e8ff01ae93a892c

// The blocks' counts turned into the counts before each block, and the
// live count moved to the survivors' (LiqCompact.run's n and its last two
// lines)
void sum_blocks() {
    int running = 0;
    for (int b = 0; b < block_count(); b++) {
        int before = running;
        running += compaction[CO_HEADER_WORDS + b];
        compaction[CO_HEADER_WORDS + b] = before;
    }
    compaction[CO_OLD] = clamp(sc.live, 0, k.capacity);
    compaction[CO_NEW] = running;
    sc.live = running;
}

// LiqCompact.run's count, its three passes as the parts above
void main() {
    if (halted()) {
        return;
    }
    int i = int(gl_GlobalInvocationID.x);
    if (k.part == 0) {
        if (i < block_count()) {
            compaction[CO_HEADER_WORDS + i] = 0;
        }
    } else if (k.part == 1) {
        if (i < min(sc.live, k.capacity) && particles[i * PARTICLE_WORDS + W_AMOUNT] != 0) {
            atomicAdd(compaction[CO_HEADER_WORDS + (i >> COMPACT_SHIFT)], 1);
        }
    } else if (k.part == 2) {
        if (gl_GlobalInvocationID.x == 0u) {
            sum_blocks();
        }
    }
}
