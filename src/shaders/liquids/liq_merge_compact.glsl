#[compute]
#version 450

// liq_merge_compact: the compaction of the boundary's merge (liquids design
// 2026-11-02, 3 step 1 and 7.2; bounds B1 and B3; exact P3 and S1; ruling
// R88; plan Task 21a), the transcription of LiqMerge._compact
// (src/liquids/twin/stage_merge.gd), bit-equal to it: per cell, the keys
// with a count above 0, walked in substance-id order then kind order (ids
// 1 to sub_cap - 1, the kinds 0 to 2), take the cell's MERGE_SLOTS slots in
// that order, each with its substance, its kind, its count, its amount
// sum, its energy sum and its two solute sums ranked by id (the lower id
// first; one id alone first); the fifth and later keys go to the overflow
// list, nothing dropped; a slot no key takes is zero in every word. The
// slots are written straight into the readback buffer, one word a slot for
// the substance, the kind and the count and two for the 64-bit columns of
// BridgeReadback, the low word first (an amount, an id and a solute sum
// are one signed word widened: the high word is its sign, sign_word; the
// energy is the scratch's two words).
//
// As it walks the keys an invocation stores, in each entry of its cell,
// the two solute ids in place of the two claims the scatter left there
// (first_id, second_id: liquid_readback.glslinc), substance 0's entries
// too: after this stage the scratch is the twin's, word for word. The two
// ids are read from the claims' words, so the two stores stand at the end
// of an entry's turn, behind its slot or its logged key, and the second
// id's first, which is formed from both claims (the rule of a value the
// source assigns once from a buffer read, here through a function that
// stores nothing; ruling R131 of 2026-11-11 as R165 of 2026-11-16 words
// it: liq_merge_split's header has it whole and what the Vulkan path of
// this machine makes of each form). (Until the safety item's part 3,
// 2026-11-15, the ids were stored at the head of the turn and named behind
// the stores. That form was right on both drivers of this machine: each id
// was named more than once, and the stores of the claims, plain stores of
// compact's own text, stood between the ids' forming and their uses. A
// function's result named once behind a call that stores is evaluated
// there: form F02 of tests/perf/exact_arith/REPORT.md, probe 5. It is not
// kept, because the rule does not lean on what a translator keeps.)
//
// One invocation per cell. Order-free (exact S1): an invocation reads the
// particles, which no stage of the readback writes, and reads and writes
// the scratch's entries and the slots of its own cell alone; a fifth key
// reserves its entry of the overflow list by an atomic add on the list's
// count and writes it, with the pool's capacity plus its place in the
// scratch as its key, so that the solver orders the fifth keys after the
// logged particles and among themselves by cell, then id, then kind, as
// the twin's walk appends them.
//
// The roads (B1). The loop walks sub_cap times the three kinds, the push
// block's words, whatever the buffers hold; a slot's index is the cell's
// and under MERGE_SLOTS by the loop's own count; an overflow entry is
// written only where the count the atomic add returned lies in the list's
// room; a claim is held to the pool's slots where it is read.
//
// A boundary stage does not sleep and is not halted: no invocation asks
// idle().

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Particles { int particles[]; };
layout(set = 0, binding = 1, std430) restrict readonly buffer MergeAmount { int merge_amount[]; };
layout(set = 0, binding = 2, std430) restrict readonly buffer MergeEnergyLo { int merge_energy_lo[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer MergeEnergyHi { int merge_energy_hi[]; };
layout(set = 0, binding = 4, std430) restrict readonly buffer MergeCount { int merge_count[]; };
layout(set = 0, binding = 5, std430) restrict buffer MergeSoluteA { int merge_solute_a[]; };
layout(set = 0, binding = 6, std430) restrict readonly buffer MergeSoluteAmtA { int merge_solute_amt_a[]; };
layout(set = 0, binding = 7, std430) restrict buffer MergeSoluteB { int merge_solute_b[]; };
layout(set = 0, binding = 8, std430) restrict readonly buffer MergeSoluteAmtB { int merge_solute_amt_b[]; };
layout(set = 0, binding = 9, std430) restrict buffer Readback { int readback[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_PARTICLES
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc d3634fd7758421b3683b16246e70270a
#define LIQUID_READBACK_PARTICLES
#define LIQUID_READBACK_CLAIMS
#define LIQUID_READBACK_BUFFER
#include "liquid_readback.glslinc"
// include-hash liquid_readback.glslinc 2947bc6c946e90bd8252f7d2f50b3443

// A fifth key's entry of the overflow list: {cell, substance, kind, amount,
// energy}, its solute words 0, keyed by the capacity plus its place in the
// scratch
void log_key(int c, int sub, int kind, int at) {
    int n = atomicAdd(readback[RB_OVERFLOW_COUNT], 1);
    if (n < 0 || n >= list_room()) {
        return;
    }
    int o = overflow_base() + n * RB_OVERFLOW_WORDS;
    readback[o + RB_O_KEY] = k.capacity + at;
    readback[o + RB_O_CELL] = c;
    readback[o + RB_O_SUBSTANCE] = sub;
    readback[o + RB_O_KIND] = kind;
    readback[o + RB_O_AMOUNT] = merge_amount[at];
    readback[o + RB_O_ENERGY_LO] = merge_energy_lo[at];
    readback[o + RB_O_ENERGY_HI] = merge_energy_hi[at];
    readback[o + RB_O_SOLUTE_A] = 0;
    readback[o + RB_O_SOLUTE_AMT_A] = 0;
    readback[o + RB_O_SOLUTE_B] = 0;
    readback[o + RB_O_SOLUTE_AMT_B] = 0;
}

// A slot's words: the key, the count, the sums, and the two solute sums in
// the order given
void put_slot(int slot, int sub, int kind, int at, int id_a, int amt_a, int id_b, int amt_b) {
    readback[slot_base(RB_SLOT_SUBSTANCE) + slot] = sub;
    readback[slot_base(RB_SLOT_KIND) + slot] = kind;
    readback[slot_base(RB_SLOT_COUNT) + slot] = merge_count[at];
    put_pair(slot_base(RB_SLOT_AMOUNT), slot, merge_amount[at], sign_word(merge_amount[at]));
    put_pair(slot_base(RB_SLOT_ENERGY), slot, merge_energy_lo[at], merge_energy_hi[at]);
    put_pair(slot_base(RB_SLOT_SOLUTE_A), slot, id_a, sign_word(id_a));
    put_pair(slot_base(RB_SLOT_SOLUTE_AMT_A), slot, amt_a, sign_word(amt_a));
    put_pair(slot_base(RB_SLOT_SOLUTE_B), slot, id_b, sign_word(id_b));
    put_pair(slot_base(RB_SLOT_SOLUTE_AMT_B), slot, amt_b, sign_word(amt_b));
}

// An unused slot: zero in every word
void clear_slot(int slot) {
    readback[slot_base(RB_SLOT_SUBSTANCE) + slot] = 0;
    readback[slot_base(RB_SLOT_KIND) + slot] = 0;
    readback[slot_base(RB_SLOT_COUNT) + slot] = 0;
    put_pair(slot_base(RB_SLOT_AMOUNT), slot, 0, 0);
    put_pair(slot_base(RB_SLOT_ENERGY), slot, 0, 0);
    put_pair(slot_base(RB_SLOT_SOLUTE_A), slot, 0, 0);
    put_pair(slot_base(RB_SLOT_SOLUTE_AMT_A), slot, 0, 0);
    put_pair(slot_base(RB_SLOT_SOLUTE_B), slot, 0, 0);
    put_pair(slot_base(RB_SLOT_SOLUTE_AMT_B), slot, 0, 0);
}

// LiqMerge._compact for cell c
void compact(int c) {
    int n = 0;
    for (int sub = 0; sub < k.sub_cap; sub++) {
        for (int kind = 0; kind < MERGE_KINDS; kind++) {
            int at = merge_index(c, sub, kind);
            int first = first_id(at);
            int second = second_id(at, first);
            if (sub != 0 && merge_count[at] != 0) {
                if (n >= k.merge_slots) {
                    log_key(c, sub, kind, at);
                } else {
                    if (second != 0 && (first == 0 || second < first)) {
                        put_slot(c * k.merge_slots + n, sub, kind, at, second, merge_solute_amt_b[at], first, merge_solute_amt_a[at]);
                    } else {
                        put_slot(c * k.merge_slots + n, sub, kind, at, first, merge_solute_amt_a[at], second, merge_solute_amt_b[at]);
                    }
                    n++;
                }
            }
            merge_solute_b[at] = second;
            merge_solute_a[at] = first;
        }
    }
    for (int rest = n; rest < k.merge_slots; rest++) {
        clear_slot(c * k.merge_slots + rest);
    }
}

// LiqMerge._compact
void main() {
    int c = int(gl_GlobalInvocationID.x);
    if (c >= k.width * k.height) {
        return;
    }
    compact(c);
}
