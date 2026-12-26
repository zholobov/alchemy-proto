#[compute]
#version 450

// liq_flat_apply: spike 6 (throwaway; tests/perf/liquids/settling_spikes/
// spike-6). The apply pass of the flat settle stage, the twin's
// LiqSettleFlat._apply under spike 5's arm F9 ("hold" off, "paydue" on):
// one invocation a particle slot under `live`, part = phase. It reads its
// own order words (flat_orders, written by liq_flat_plan) and its own
// particle words, writes its own particle words through set_particle (a
// changed motion word sets the changed flag, as the twin's set_particle
// does), and clears its op word, so the next plan finds it at 0. No loop.

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict buffer Changed { int changed[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer Driver { int driver[]; };
layout(set = 0, binding = 4, std430) restrict buffer FlatOrders { int flat_orders[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_DRIVER
#define LIQUID_GRID_STORE
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc 902d1b850fc300ecc7566ed10faf4fe2
#include "liquid_readback.glslinc"
// include-hash liquid_readback.glslinc 829fef3301019c080999753835cc2aaa
#include "liquid_settle.glslinc"
// include-hash liquid_settle.glslinc c0743724c89bd3b1ce466cf2e39f07eb

const int FLAT_WORDS = 6;
const int OP_CROSS = 1;
const int OP_GIVE = 2;
const int OP_RECV = 4;
const int OP_HOLDER = 8;
const int OP_UPPER = 16;
const int OP_EVEN = 32;
const int OP_PAY = 64;
const int OP_FLAGS = 127;

int word_of(int i, int word) {
    return particles[i * PARTICLE_WORDS + word];
}

void apply(int i, int phase) {
    int op = flat_orders[i * FLAT_WORDS] & OP_FLAGS;
    flat_orders[i * FLAT_WORDS] = 0;
    if (op == 0) {
        return;
    }
    if ((op & (OP_GIVE | OP_RECV)) != 0) {
        int way = ((op & OP_GIVE) != 0) ? -1 : 1;
        set_particle(i, W_ENERGY, word_of(i, W_ENERGY) + way * flat_orders[i * FLAT_WORDS + 2]);
        set_particle(i, W_SOLUTE_AMT_A, word_of(i, W_SOLUTE_AMT_A) + way * flat_orders[i * FLAT_WORDS + 3]);
        set_particle(i, W_SOLUTE_AMT_B, word_of(i, W_SOLUTE_AMT_B) + way * flat_orders[i * FLAT_WORDS + 4]);
        set_particle(i, W_AMOUNT, word_of(i, W_AMOUNT) + way * flat_orders[i * FLAT_WORDS + 1]);
    }
    if ((op & OP_UPPER) != 0) {
        int credit = 0;
        if ((op & OP_HOLDER) != 0) {
            int gain = flat_orders[i * FLAT_WORDS + 5];
            credit = word_of(i, W_SINK_CREDIT) + gain;
            bool pays = (op & OP_CROSS) != 0 || (op & OP_PAY) != 0;
            if (pays) {
                credit -= POS_ONE;
                if ((op & OP_EVEN) != 0 && (op & OP_CROSS) != 0) {
                    credit -= gain;
                }
            }
        }
        set_particle(i, W_SINK_CREDIT, clamp(credit, -POS_ONE, POS_ONE));
    }
    if ((op & OP_CROSS) != 0) {
        bool horizontal = phase < VERTICAL_FROM;
        int word = horizontal ? W_POS_X : W_POS_Y;
        int pos = word_of(i, word);
        int c = pos >> POS_SHIFT;
        int face = (((c & 1) == (phase & 1)) ? (c + 1) : c) * POS_ONE;
        set_particle(i, word, face + (face - 1 - pos));
        set_particle(i, horizontal ? W_VEL_X : W_VEL_Y, 0);
        set_particle(i, horizontal ? W_CARRY_X : W_CARRY_Y, 0);
    }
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
