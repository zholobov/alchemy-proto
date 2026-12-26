#!/usr/bin/env python3
"""Spike 8: writes the flat settle stage's two shaders with the first N of the five
cures (in the brief's order: 1 rounds4, 2 seatshare, 3 loudway, 4 liqfall; the fifth,
lone, is liq_merge_split's and is written whole by hand), from spike 6's texts as they
stand in the backup folder, into the worktree. With --mutant M (1 to 4) the one-line
break of cure M is written as well (the round bound at 3; the seat's quotient not
taken; the test of the giving cell's walk dropped; the gather's count ignored).
    cures.py <spike 6 texts folder> <worktree> <N> [--mutant M]
"""
import sys

src, root, n = sys.argv[1], sys.argv[2], int(sys.argv[3])
mutant = int(sys.argv[5]) if len(sys.argv) > 5 and sys.argv[4] == "--mutant" else 0
plan = open(src + "/liq_flat_plan.glsl").read()
apply_ = open(src + "/liq_flat_apply.glsl").read()


def rep(text, a, b):
    assert text.count(a) == 1, a
    return text.replace(a, b)


HEAD_A = """// No other switch of LiqSpike is ported.
"""
HEAD_B = """// No other switch of LiqSpike is ported but spike 8's cures.
//
// Spike 8 (throwaway; tests/perf/liquids/settling_spikes/spike-8): the
// cures of the arm LZ (amendment 3 of the settling design), written in the
// brief's order, each always on in this text: rounds4 (ROUNDS is 4: an
// exchange's two walks are made at most four times), seatshare (the plan
// marks OP_SEAT on the receiver of a share that crossed the face; the
// apply seats it), loudway (S31's second clause: in a loud pair's exchange
// the walk of a delivery's giving cell passes over a particle moving
// against the delivery's way, and the amounts that can take part leave it
// out) and liqfall (S31's third clause: a loud vertical pair whose guard
// is open, whose upper cell is typed FLUID and whose particles that are no
// gas are of two classes or more asks its single transfers with gravity).
// OP_OUT moved from bit 7 to bit 16 to give OP_SEAT the twin's bit 7.
"""

if n >= 1:
    plan = rep(plan, HEAD_A, HEAD_B)
    plan = rep(plan, "const int ROUNDS = 3;", "const int ROUNDS = 4;" if mutant != 1 else "const int ROUNDS = 3;")
if n >= 2:
    plan = rep(plan, "const int OP_OUT = 128;", "const int OP_SEAT = 128;\nconst int OP_OUT = 65536;")
    plan = rep(plan, """    op_or(giver, OP_GIVE);
    op_or(receiver, OP_RECV);
""", """    op_or(giver, OP_GIVE);
    op_or(receiver, (d.change == 0) ? (OP_RECV | OP_SEAT) : OP_RECV);
""")
    apply_ = rep(apply_, "const int OP_FLAGS = 127;", "const int OP_SEAT = 128;\nconst int OP_FLAGS = 255;")
    apply_ = rep(apply_, """    if ((op & (OP_GIVE | OP_RECV)) != 0) {
        int way""", """    if ((op & OP_SEAT) != 0 && (op & OP_RECV) != 0) {
        // Spike 8, seatshare (S32; LiqSettleFlat._apply): the receiver of a
        // share that crossed the face has its velocity on the pair's axis
        // multiplied by its amount before over its amount after, the
        // magnitude floored. v_was is an operand of the one store to its
        // word; a_was is read before the share's store to the amount.
        int axis_word = (phase < VERTICAL_FROM) ? W_VEL_X : W_VEL_Y;
        int v_was = word_of(i, axis_word);
        if (v_was != 0) {
            int a_was = word_of(i, W_AMOUNT);
            int slowed = int(mul_div_u(uint(abs(v_was)), uint(a_was), uint(a_was + flat_orders[i * FLAT_WORDS + 1])));
            set_particle(i, axis_word, (v_was > 0) ? slowed : -slowed);
        }
    }
    if ((op & (OP_GIVE | OP_RECV)) != 0) {
        int way""")
    if mutant == 2:
        apply_ = rep(apply_, "            set_particle(i, axis_word, (v_was > 0) ? slowed : -slowed);",
                     "            set_particle(i, axis_word, (v_was > 0) ? abs(v_was) : -abs(v_was));")
if n >= 3:
    plan = rep(plan, """    int gain;
    bool due_only;
    bool no_whole;
};
""", """    int gain;
    bool due_only;
    bool no_whole;
    int against;
};
""")
    plan = rep(plan, """bool skip_ordered = false;
""", """bool skip_ordered = false;
bool loud_pair = false;
""")
    plan = rep(plan, """bool speeds(int v) {""", """// Spike 8, loudway (LiqSettleFlat._moving_against): particle i moves, on
// the pair's axis and at S5's speed or more, against the way a delivery
// would take it (against -1: the delivery passes a to b; 1: b to a).
bool moving_against(int i, int against) {
    int v = word_of(i, horizontal ? W_VEL_X : W_VEL_Y);
    return (against < 0 && v <= -QUIET_SPEED_Q) || (against > 0 && v >= QUIET_SPEED_Q);
}

bool speeds(int v) {""")
    plan = rep(plan, """    if (!takes_part(i) || class_at(i) != d.klass || passed(i) || !eligible(d, i)) {
        return false;
    }
""", """    if (!takes_part(i) || class_at(i) != d.klass || passed(i) || !eligible(d, i)) {
        return false;
    }
    if (d.against != 0 && moving_against(i, d.against)) {
        return false;
    }
""")
    plan = rep(plan, """Delivery deliver(int src, int dst, int kc, int target, bool due_only, int gain, int cap, bool no_whole) {
    Delivery d;
    d.src = src;""", """Delivery deliver(int src, int dst, int kc, int target, bool due_only, int gain, int cap, bool no_whole, int against) {
    Delivery d;
    d.against = against;
    d.src = src;""")
    plan = rep(plan, """        if (!takes_part(i) || class_at(i) != kc || passed(i)) {
            continue;
        }
        int amount = amount_of(i);""", """        if (!takes_part(i) || class_at(i) != kc || passed(i)) {
            continue;
        }
        if (against != 0 && moving_against(i, against)) {
            continue;
        }
        int amount = amount_of(i);""" if mutant != 3 else """        if (!takes_part(i) || class_at(i) != kc || passed(i)) {
            continue;
        }
        if (false && against != 0 && moving_against(i, against)) {
            continue;
        }
        int amount = amount_of(i);""")
    plan = rep(plan, """            if (takes_part(i) && !passed(i)) {
                if (side == 0) {""", """            if (takes_part(i) && !passed(i) && !(way && moving_against(i, (side == 0) ? -1 : 1))) {
                if (side == 0) {""")
    plan = rep(plan, """        held_class[c] = 0;
    }
""", """        held_class[c] = 0;
    }
    bool way = loud_pair;
""")
    plan = rep(plan, "d1 = deliver(cell_a, cell_b, down, v, paced, gain, cap, false);",
               "d1 = deliver(cell_a, cell_b, down, v, paced, gain, cap, false, way ? -1 : 0);")
    plan = rep(plan, "d2 = deliver(cell_b, cell_a, up, v, false, 0, 0, no_whole);",
               "d2 = deliver(cell_b, cell_a, up, v, false, 0, 0, no_whole, way ? 1 : 0);")
    plan = rep(plan, "kc, abs(t), false, 0, 0, false);", "kc, abs(t), false, 0, 0, false, 0);")
    plan = rep(plan, """    bool loud = fast || gas_alone;
""", """    bool loud = fast || gas_alone;
    loud_pair = loud;
""")
if n >= 4:
    plan = rep(plan, """    fill_a = 0;
    fill_b = 0;
    // Walk 2:""", """    fill_a = 0;
    fill_b = 0;
    // Spike 8, liqfall: the classes that a particle of a kind other than
    // gas holds, one bit a class index, counted in walk 2.
    uint no_gas = 0u;
    // Walk 2:""")
    plan = rep(plan, """            visc_c[kc] = max(visc_c[kc], viscosity_of(i));
""", """            visc_c[kc] = max(visc_c[kc], viscosity_of(i));
            if (word_of(i, W_KIND) != KIND_GAS) {
                no_gas = no_gas | (1u << uint(kc));
            }
""")
    plan = rep(plan, """    bool relief_only = loud || !gravity;
""", """    bool relief_only = loud || !gravity;
    bool fall = loud && gravity && !horizontal && type[cell_a] == TYPE_FLUID && bitCount(no_gas) >= 2;
""" if mutant != 4 else """    bool relief_only = loud || !gravity;
    bool fall = false;
""")
    plan = rep(plan, "int t = optimum_flat(kc, !relief_only);", "int t = optimum_flat(kc, !relief_only || fall);")

# The review's round (2026-12-26), on every N: the re-read rule (R165) in the
# apply. Spike 6's text formed op from the op word, stored the word 0 and used op
# behind that store; the word is now cleared behind op's last use, at the end of
# apply(), and on the early return for op == 0 (the word's bits above OP_FLAGS,
# the class index and OP_OUT, are still zeroed on every path). No law changes.
apply_ = rep(apply_, """    int op = flat_orders[i * FLAT_WORDS] & OP_FLAGS;
    flat_orders[i * FLAT_WORDS] = 0;
    if (op == 0) {
        return;
    }
""", """    // The op word is cleared behind op's last use (the re-read rule, R165):
    // here on the early return, else at the end of the function.
    int op = flat_orders[i * FLAT_WORDS] & OP_FLAGS;
    if (op == 0) {
        flat_orders[i * FLAT_WORDS] = 0;
        return;
    }
""")
apply_ = rep(apply_, """        set_particle(i, horizontal ? W_CARRY_X : W_CARRY_Y, 0);
    }
}

void main() {""", """        set_particle(i, horizontal ? W_CARRY_X : W_CARRY_Y, 0);
    }
    flat_orders[i * FLAT_WORDS] = 0;
}

void main() {""")

open(root + "/src/shaders/liquids/liq_flat_plan.glsl", "w").write(plan)
open(root + "/src/shaders/liquids/liq_flat_apply.glsl", "w").write(apply_)
print("cures 1..%d written%s" % (n, (" with mutant %d" % mutant) if mutant else ""))
