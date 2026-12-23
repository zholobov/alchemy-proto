#[compute]
#version 450

// liq_compact_scatter: the move of the boundary's compaction (liquids
// design 2026-11-02, 5 and 7.3; exact P3, R3, S1; ruling R10; plan Task
// 21b), the second half of LiqCompact.run
// (src/liquids/twin/stage_compact.gd) behind liq_compact_scan: every
// survivor's PARTICLE_WORDS words stand at the index the count of the
// survivors before it names.
//
// The twin moves a survivor down in place as its walk reaches it. Threads
// cannot: one particle's new slot is another's old one. So the survivors
// are gathered in a buffer of their own, `moved`, and copied back. Two
// parts, selected by the push block's `part`:
//   part 0  one invocation per particle slot under the live count the
//           scan found: a survivor (amount not 0) finds its new index,
//           the count the scan left for its block (the survivors in the
//           blocks before it) and the survivors among the slots of its
//           own block before it, at most COMPACT_BLOCK - 1 reads, and
//           writes its words there in `moved`;
//   part 1  one invocation per survivor, by its new index: the words are
//           copied from `moved` into the particle buffer.
// When nothing died the survivors stand where they are, and both parts
// return at once: a pool with no dead particle pays no copy.
//
// The words are moved, not derived: they are copied directly and no
// changed flag is set (the twin's stage sets none: whatever killed a
// particle set it).
//
// The range (the stale-slot shape; ruling R114). After a compaction the
// slots past the count still hold the words of particles that look alive,
// and the dispatch covers more slots than the pool has in use (the cover
// of the live count, LiquidApplyLayout.covers). Part 0 is ranged by the
// count the scan found, CO_OLD, the live count before the compaction: a
// slot at or past it walks nothing and stores nothing (plan Task 21b's fix
// round 1, the source review's M2; until it such a slot that looked alive
// walked its block and stored its words in `moved` past the survivors,
// where nothing reads them, and two such slots of different blocks could
// form one index). Part 1 copies the slots under the survivors' count and
// no other, so the slots past it hold after the compaction what they held
// before it. And the scatter stores nothing in `moved` past the
// survivors: what the buffer holds there is what an earlier compaction
// that kept more left (the first of an apply before its second), words
// that nothing reads.
//
// Order-free (exact S1, P3). A survivor's new index is the count of the
// survivors before it, which is one index per survivor; part 0 reads the
// particle buffer and the scan's counts, which no invocation of it
// writes, and an invocation of it writes its own slot of `moved` or none;
// part 1 writes its own slot of the particle buffer from its own slot of
// `moved`.
//
// The roads. The walk within a block is bounded by COMPACT_BLOCK; the two
// counts and the index formed from the scan's words are held to the pool
// where they are read.
//
// The boundary does not sleep: the stage asks the fault alone (halted).

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict buffer Particles { int particles[]; };
layout(set = 0, binding = 1, std430) restrict readonly buffer Driver { int driver[]; };
layout(set = 0, binding = 2, std430) restrict readonly buffer Compaction { int compaction[]; };
layout(set = 0, binding = 3, std430) restrict buffer Moved { int moved[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc 419d95e2795ff7615a136e2e45e03ba8
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc 902d1b850fc300ecc7566ed10faf4fe2
#define LIQUID_APPLY_HALT
#include "liquid_apply.glslinc"
// include-hash liquid_apply.glslinc 1ff9a3f52c81f73b8e8ff01ae93a892c

// A survivor's words gathered at its new index
void move_out(int i) {
    int block = i >> COMPACT_SHIFT;
    int before = 0;
    for (int n = 0; n < COMPACT_BLOCK; n++) {
        int j = (block << COMPACT_SHIFT) + n;
        if (j >= i) {
            break;
        }
        if (particles[j * PARTICLE_WORDS + W_AMOUNT] != 0) {
            before++;
        }
    }
    int to = clamp(compaction[CO_HEADER_WORDS + block] + before, 0, k.capacity - 1);
    for (int word = 0; word < PARTICLE_WORDS; word++) {
        moved[to * PARTICLE_WORDS + word] = particles[i * PARTICLE_WORDS + word];
    }
}

// LiqCompact.run's move, as the parts above
void main() {
    if (halted()) {
        return;
    }
    int i = int(gl_GlobalInvocationID.x);
    int found = clamp(compaction[CO_OLD], 0, k.capacity);
    int kept_count = clamp(compaction[CO_NEW], 0, found);
    if (kept_count == found) {
        return;
    }
    if (k.part == 0) {
        if (i < found && particles[i * PARTICLE_WORDS + W_AMOUNT] != 0) {
            move_out(i);
        }
    } else {
        if (i < kept_count) {
            for (int word = 0; word < PARTICLE_WORDS; word++) {
                particles[i * PARTICLE_WORDS + word] = moved[i * PARTICLE_WORDS + word];
            }
        }
    }
}
