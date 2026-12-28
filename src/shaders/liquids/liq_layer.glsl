#[compute]
#version 450

// liq_layer: the liquid layer for the renderer (liquids design 2026-11-02,
// 7.6; rulings R167 and R168; plan Task 23b), the transcription of
// LiquidLayer.sums_of and LiquidLayer.encode (src/liquids/liquid_layer.gd),
// byte-equal to LiquidLayer.bytes_of over the readback a merge of the
// state builds. It reads the slot columns of `layer_merge`, the buffer of
// the readback's shape that the layer's own run of the merge's scatter and
// compaction packed (LiquidDispatchPlan.layer_rows: those two files on
// their layer sets, in which `layer_merge` is bound where they declare
// `readback`, so that a layer writes no word of the readback buffer), and
// writes the cell's four bytes into `layer`, one word a cell, R in its low
// byte, then G, B and A: the buffer's bytes in order are LiquidLayer's
// (the device's words are little-endian, as the readback's unpacking takes
// them). One part, one invocation per cell:
//   R  the substance of the largest amount summed over the cell's slots of
//      that substance (every kind: a bubble that is the largest share
//      draws in the gas's colour), the lower id on a tie, when the cell's
//      fill is DRAW_FROM_Q or more; else 0;
//   G  min(fill * 255 / FRAC_ONE, 255), the fill the sum of the slots'
//      amounts clamped to WORD_MAX and to 0 from below;
//   B  the substance of the slot of the largest amount among the slots of
//      any kind but KIND_LIQUID, the first of equal amounts (the slots are
//      in substance-id order: the lower id);
//   A  the sum of the slots' particle counts, clamped to 255.
// A slot of substance 0 is unused and read by none of them; the overflow
// list (a fifth key of a cell) is in no channel.
//
// The roads (B1). A slot's amount is one word, the merge's amount sum
// (the compaction stores it as a pair with its sign word): a fill and a
// substance's total are sums of up to merge_slots such words, kept in two
// words (add64) and compared by less64, as the twin's sums are 64-bit
// ints; G is formed from a fill under FRAC_ONE, whose product with 255 is
// under 2^28. A count's sum is of merge_slots counts, each under the
// pool's capacity. A byte is masked to its eight bits, as a
// PackedByteArray stores one. The loops walk merge_slots, the push
// block's word.
//
// Order-free (exact S1): an invocation reads its own cell's slots and
// writes its own cell's word.
//
// Not a stage of a substep: a layer is asked of the state whatever the
// driver's verdict (a pool the device sleeps through is still drawn), so
// no invocation asks idle() or sleeps().

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer LayerMerge { int layer_merge[]; };
layout(set = 0, binding = 1, std430) restrict buffer Layer { int layer[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc e3e230612a0b823dd402c30c37ef8f86
#include "liquid_readback.glslinc"
// include-hash liquid_readback.glslinc c3e029dec45552827e4088557ebe06a3

// LiquidLayer.DRAW_FROM_Q (a sixteenth of a cell, ruling R168) and
// LiquidLayer.WORD_MAX (the largest word, the fill's clamp)
const int DRAW_FROM_Q = 65536;
const int WORD_MAX = 2147483647;

// The amount of the slot `slot` (a cell's slot n is c * merge_slots + n):
// the low word of its pair, the twin's one-word slot_amount
int layer_amount(int slot) {
    return layer_merge[slot_base(RB_SLOT_AMOUNT) + 2 * slot];
}

// LiquidLayer.sums_of's total: the amounts of cell c's slots of substance
// sub, summed in two words
void layer_total(int c, int sub, out int hi, out uint lo) {
    hi = 0;
    lo = 0u;
    for (int j = 0; j < k.merge_slots; j++) {
        int other = c * k.merge_slots + j;
        if (layer_merge[slot_base(RB_SLOT_SUBSTANCE) + other] == sub) {
            int amount = layer_amount(other);
            add64(hi, lo, sign_word(amount), uint(amount), hi, lo);
        }
    }
}

// LiquidLayer.sums_of and LiquidLayer.encode for cell c
void main() {
    int c = int(gl_GlobalInvocationID.x);
    if (c >= k.width * k.height) {
        return;
    }
    int fill_hi = 0;
    uint fill_lo = 0u;
    int best = 0;
    int best_hi = 0;
    uint best_lo = 0u;
    int count = 0;
    int b = 0;
    int b_amount = 0;
    for (int n = 0; n < k.merge_slots; n++) {
        int slot = c * k.merge_slots + n;
        int sub = layer_merge[slot_base(RB_SLOT_SUBSTANCE) + slot];
        if (sub == 0) {
            continue;
        }
        int amount = layer_amount(slot);
        add64(fill_hi, fill_lo, sign_word(amount), uint(amount), fill_hi, fill_lo);
        int total_hi;
        uint total_lo;
        layer_total(c, sub, total_hi, total_lo);
        bool tie = total_hi == best_hi && total_lo == best_lo;
        if (less64(best_hi, best_lo, total_hi, total_lo) || (tie && best != 0 && sub < best)) {
            best_hi = total_hi;
            best_lo = total_lo;
            best = sub;
        }
        count += layer_merge[slot_base(RB_SLOT_COUNT) + slot];
        if (layer_merge[slot_base(RB_SLOT_KIND) + slot] != KIND_LIQUID && amount > b_amount) {
            b_amount = amount;
            b = sub;
        }
    }
    int fill = less64(fill_hi, fill_lo, 0, uint(WORD_MAX)) ? int(fill_lo) : WORD_MAX;
    fill = max(fill, 0);
    int r = fill >= DRAW_FROM_Q ? best : 0;
    int g = fill >= FRAC_ONE ? 255 : fill * 255 / FRAC_ONE;
    int a = min(count, 255);
    layer[c] = (r & 255) | ((g & 255) << 8) | ((b & 255) << 16) | ((a & 255) << 24);
}
