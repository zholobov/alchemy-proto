#[compute]
#version 450

// liq_merge_escaped: the escaped list and the header of the boundary's
// readback, and the clearing of the sums it copies (liquids design
// 2026-11-02, 3 step 1, 6.4 and 7.2; exact P3 and S1; rulings R9, R88 and
// R108; plan Task 21a), the transcription of LiqMerge._escaped, of the
// last lines of LiqMerge.run and of LiquidState.clear_escaped
// (src/liquids/twin/stage_merge.gd, src/liquids/liquid_state.gd), bit-equal
// to them. The escaped list holds one entry per (cell, substance) whose
// escaped amount or energy words are not 0, cell ascending then substance
// ascending, its amount and its energy two words each; the header holds
// the live count, the changed word behind the flag (changed[1 - flag], the
// verdict of the last substep run), the spigot's substance and its two
// sums, the count of the list's entries, whether the buffer holds the
// whole readback, the word chosen for this build (RB_NONCE: the seal of
// LiquidGpuFrame's header; ruling R140) and the eight words of the substep
// driver. Two parts, selected by the push block's `part`:
//   part 0  one invocation per row of the grid: the row's escaped entries
//           counted into the row's word of the buffer's scratch;
//   part 1  one invocation per row: the entries of the rows above are
//           summed from the scratch, which gives the place of the row's
//           first entry, and the row's entries are written from there,
//           cell by cell and substance by substance, each one's three sums
//           cleared as it is copied. The invocation of row 0 also writes
//           the header and clears the spigot's two sums.
// So the list is in the twin's order with no serial walk: a row's place
// follows from the counts of the rows above it, which part 0 fixed.
//
// Whole (LiquidReadbackLayout's RB_WHOLE). The buffer holds the whole
// readback when the two lists fit their room (a list holds one entry a
// cell) and the readback's particle dispatches covered every slot the
// device holds (`sc.live` at most `k.live`). Every row forms the answer
// from the same words (the rows' counts, the count of overflow entries,
// the two live counts), so all agree. When it does not, the list is not
// written and no sum is cleared: the solver reads the state back and runs
// the twin's merge over it, which needs the sums as they are.
//
// The clearing (ruling R9: the twin clears the sums after the merge
// copied them). An escaped sum is cleared by the invocation that copied
// it, the spigot's sums by the one that wrote them into the header: the
// readback takes one wait.
//
// The count of spawn entries the last apply took (RB_SPAWNS_TAKEN; ruling
// R108) is a word of the header this stage does not write: the apply's
// spawn stage stores it (plan Task 21b) and it stands until the next apply.
//
// Order-free (exact S1): an invocation of part 0 writes its own row's word;
// one of part 1 writes the entries from its own place to the next row's
// and clears its own row's sums, and row 0's alone writes the header; what
// each reads beside its own row (the rows' counts, the count of overflow
// entries) no invocation of its part writes.
//
// The roads (B1). The loops walk the grid's height, its width and sub_cap,
// the push block's words. An entry is written at a place under the list's
// room: the list is written only when all of its entries fit.
//
// A boundary stage does not sleep and is not halted: it reads the flag
// through flag_word and copies the driver's words out, and no invocation
// asks idle().

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict readonly buffer Changed { int changed[]; };
layout(set = 0, binding = 2, std430) restrict buffer EscapedAmount { int escaped_amount[]; };
layout(set = 0, binding = 3, std430) restrict buffer EscapedEnergyLo { int escaped_energy_lo[]; };
layout(set = 0, binding = 4, std430) restrict buffer EscapedEnergyHi { int escaped_energy_hi[]; };
layout(set = 0, binding = 5, std430) restrict readonly buffer Driver { int driver[]; };
layout(set = 0, binding = 6, std430) restrict buffer Readback { int readback[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc 419d95e2795ff7615a136e2e45e03ba8
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc e989b0c58d48c300577467534eb00985
#define LIQUID_READBACK_BUFFER
#include "liquid_readback.glslinc"
// include-hash liquid_readback.glslinc 733a8f4062588a8acd931063a84685c6

// LiqMerge._escaped's test: whether the escaped sums hold anything for the
// entry
bool escaped_at(int at) {
    return escaped_amount[at] != 0 || escaped_energy_hi[at] != 0 || escaped_energy_lo[at] != 0;
}

// Part 0: the escaped entries of row y, counted
void count_row(int y) {
    int count = 0;
    for (int x = 0; x < k.width; x++) {
        for (int sub = 0; sub < k.sub_cap; sub++) {
            if (escaped_at((y * k.width + x) * k.sub_cap + sub)) {
                count++;
            }
        }
    }
    readback[row_base() + y] = count;
}

// The header, row 0's to write: the last lines of LiqMerge.run and of
// LiquidTwinSolver.readback, and LiquidState.clear_escaped's two scalars
void head(int escaped, bool whole) {
    readback[RB_LIVE] = sc.live;
    readback[RB_CHANGED] = changed[1 - flag_word()];
    readback[RB_SPIGOT_SUBSTANCE] = sc.spigot_substance;
    readback[RB_SPIGOT_AMOUNT] = sc.spigot_amount;
    readback[RB_SPIGOT_ENERGY] = sc.spigot_energy;
    readback[RB_ESCAPED_COUNT] = escaped;
    readback[RB_WHOLE] = whole ? 1 : 0;
    readback[RB_NONCE] = build_nonce();
    for (int n = 0; n <= D_SKIPPED_HI; n++) {
        readback[RB_DRIVER + n] = driver[n];
    }
    if (whole) {
        sc.spigot_amount = 0;
        sc.spigot_energy = 0;
    }
}

// Part 1: LiqMerge._escaped for the cells of row y, and
// LiquidState.clear_escaped for the sums it copied
void write_row(int y) {
    int above = 0;
    int escaped = 0;
    for (int row = 0; row < k.height; row++) {
        int count = readback[row_base() + row];
        if (row < y) {
            above += count;
        }
        escaped += count;
    }
    bool whole = sc.live <= k.live && escaped <= list_room() && readback[RB_OVERFLOW_COUNT] <= list_room();
    if (y == 0) {
        head(escaped, whole);
    }
    if (!whole) {
        return;
    }
    int n = above;
    for (int x = 0; x < k.width; x++) {
        int c = y * k.width + x;
        for (int sub = 0; sub < k.sub_cap; sub++) {
            int at = c * k.sub_cap + sub;
            if (!escaped_at(at)) {
                continue;
            }
            readback[escaped_base(RB_ESCAPED_CELL) + n] = c;
            readback[escaped_base(RB_ESCAPED_SUBSTANCE) + n] = sub;
            put_pair(escaped_base(RB_ESCAPED_AMOUNT), n, escaped_amount[at], sign_word(escaped_amount[at]));
            put_pair(escaped_base(RB_ESCAPED_ENERGY), n, escaped_energy_lo[at], escaped_energy_hi[at]);
            escaped_amount[at] = 0;
            escaped_energy_lo[at] = 0;
            escaped_energy_hi[at] = 0;
            n++;
        }
    }
}

// LiqMerge._escaped and the readback's header
void main() {
    int y = int(gl_GlobalInvocationID.x);
    if (y >= k.height) {
        return;
    }
    if (k.part == 0) {
        count_row(y);
    } else {
        write_row(y);
    }
}
