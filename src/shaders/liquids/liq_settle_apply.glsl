#[compute]
#version 450

// liq_settle_apply: the apply of the settle stage's flat law, stage 14b
// (settling amendment 3 of 2026-12-26, sections 5.2, 5.4, 5.6, 5.8 and 7:
// S26, S28's share, S30's credit, S32's seat, S9's crossing; its plan's
// Task F8), the device's form of the twin's LiqSettleApply.run_particle
// (src/liquids/twin/settle_apply.gd), to which the windowed stage parity
// holds it word for word (test_liquid_parity_stages.gd, clause 12). Its
// text is spike 8's (tests/perf/liquids/settling_spikes/spike-8), with the
// seat's magnitude formed unsigned and the slot's six words cleared.
//
// The dispatch. Four parts, selected by the push block's `part`, each the
// apply of one phase (S2; LiqSettle.run_phase's second half): one
// invocation a particle slot, dispatched over the slots in use (64 a group)
// and returning past `live`. It reads its own slot's order words
// (settle_orders, written by liq_settle_plan) and its own particle's words,
// writes its own particle's words through set_particle (a changed motion
// word sets the changed flag, as the twin's set_particle does) and its own
// slot's order words, and nothing else, so the invocations run in any
// order to one state. The twin's flags (LiqSettle.REVERSED and SHUFFLED,
// the order its threads run in) have no device form: the dispatch's order
// is the hardware's, and no flag is read here.
//
// What a slot with an order does, in the twin's order (the op word's low
// eight bits, OP_FLAGS; the plan's marks above them are not read):
//   1. The seat (OP_SEAT with OP_RECV; S32): the receiver of a share that
//      crossed the face has its velocity on the phase's axis multiplied
//      by its amount before over its amount after, the magnitude floored:
//      v becomes sign(v) * floor(|v| * a / (a + share)). The magnitude is
//      formed unsigned, (v < 0) ? 0u - uint(v) : uint(v), as
//      liquid_math.glslinc's div_oriented forms its own (N18: the word
//      -2^31 has no positive int); the quotient is at most |v|, so the
//      signed result is a word. A velocity of 0 is left.
//   2. The share (OP_GIVE or OP_RECV; S14's parts): the energy, the two
//      solute amounts and the amount move by the slot's words, down for a
//      giver and up for a receiver.
//   3. The credit (OP_UPPER; S30): a holder's credit is its stored credit
//      plus its gain; it pays POS_ONE when it crosses or holds OP_PAY, and
//      its gain as well when it crosses on an even upper row (OP_EVEN); an
//      upper particle that is no holder stores 0; the store is held to
//      [-POS_ONE, POS_ONE].
//   4. The crossing (OP_CROSS; S9): the position mirrored across the
//      pair's face on the phase's axis, the velocity and the carry on that
//      axis zeroed.
// Then the slot's six words are cleared (LiqSettleOrders.clear_slot), the
// op word last; a slot with no order is cleared at once. So the plan of the
// next phase finds every word 0, as the twin's run_phase does after its
// fill: words 1 to 5 of a slot are read only where its op word, written in
// the same phase, names them, and are 0 again behind the apply.
//
// The rule of a value formed from a buffer read (ruling R165): `op` is read
// from the op word and the op word is stored last, behind every use of
// `op`; the seat's v_was is an operand of the one store to its word and
// a_was is read before the share's store to the amount; every other value
// is read in the statement that stores its word. Its rows are in
// tests/perf/exact_arith/STAGES_REREAD.md.

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict buffer Changed { int changed[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer Driver { int driver[]; };
layout(set = 0, binding = 4, std430) restrict buffer SettleOrders { int settle_orders[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_DRIVER
#define LIQUID_GRID_STORE
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc e3e230612a0b823dd402c30c37ef8f86
#include "liquid_readback.glslinc"
// include-hash liquid_readback.glslinc c3e029dec45552827e4088557ebe06a3
#define LIQUID_SETTLE_WORDS
#include "liquid_settle.glslinc"
// include-hash liquid_settle.glslinc 007d0b1d185461cb5bff62272739a5cd

int order_of(int i, int word) {
    return settle_orders[i * SETTLE_ORDER_WORDS + word];
}

// Slot i's words 1 to 5 set to 0, the op word left (it is stored last).
void clear_words(int i) {
    for (int w = ORDER_AMOUNT; w <= ORDER_GAIN; w++) {
        settle_orders[i * SETTLE_ORDER_WORDS + w] = 0;
    }
}

void apply(int i, int phase) {
    int op = settle_orders[i * SETTLE_ORDER_WORDS] & OP_FLAGS;
    if (op == 0) {
        clear_words(i);
        settle_orders[i * SETTLE_ORDER_WORDS] = 0;
        return;
    }
    bool horizontal = phase < VERTICAL_FROM;
    if ((op & OP_SEAT) != 0 && (op & OP_RECV) != 0) {
        int axis_word = horizontal ? W_VEL_X : W_VEL_Y;
        int v_was = word_of(i, axis_word);
        if (v_was != 0) {
            int a_was = word_of(i, W_AMOUNT);
            uint magnitude = (v_was < 0) ? (0u - uint(v_was)) : uint(v_was);
            int slowed = int(mul_div_u(magnitude, uint(a_was), uint(a_was + order_of(i, ORDER_AMOUNT))));
            set_particle(i, axis_word, (v_was > 0) ? slowed : -slowed);
        }
    }
    if ((op & (OP_GIVE | OP_RECV)) != 0) {
        int way = ((op & OP_GIVE) != 0) ? -1 : 1;
        set_particle(i, W_ENERGY, word_of(i, W_ENERGY) + way * order_of(i, ORDER_ENERGY));
        set_particle(i, W_SOLUTE_AMT_A, word_of(i, W_SOLUTE_AMT_A) + way * order_of(i, ORDER_SOLUTE_A));
        set_particle(i, W_SOLUTE_AMT_B, word_of(i, W_SOLUTE_AMT_B) + way * order_of(i, ORDER_SOLUTE_B));
        set_particle(i, W_AMOUNT, word_of(i, W_AMOUNT) + way * order_of(i, ORDER_AMOUNT));
    }
    if ((op & OP_UPPER) != 0) {
        int credit = 0;
        if ((op & OP_HOLDER) != 0) {
            int gain = order_of(i, ORDER_GAIN);
            credit = word_of(i, W_SINK_CREDIT) + gain;
            if ((op & OP_CROSS) != 0 || (op & OP_PAY) != 0) {
                credit -= POS_ONE;
                if ((op & OP_EVEN) != 0 && (op & OP_CROSS) != 0) {
                    credit -= gain;
                }
            }
        }
        set_particle(i, W_SINK_CREDIT, clamp(credit, -POS_ONE, POS_ONE));
    }
    if ((op & OP_CROSS) != 0) {
        int word = horizontal ? W_POS_X : W_POS_Y;
        int pos = word_of(i, word);
        int c = pos >> POS_SHIFT;
        int face = (((c & 1) == (phase & 1)) ? (c + 1) : c) * POS_ONE;
        set_particle(i, word, face + (face - 1 - pos));
        set_particle(i, horizontal ? W_VEL_X : W_VEL_Y, 0);
        set_particle(i, horizontal ? W_CARRY_X : W_CARRY_Y, 0);
    }
    clear_words(i);
    settle_orders[i * SETTLE_ORDER_WORDS] = 0;
}

void main() {
    if (idle()) {
        return;
    }
    int i = int(gl_GlobalInvocationID.x);
    if (i >= sc.live) {
        return;
    }
    apply(i, k.part);
}
