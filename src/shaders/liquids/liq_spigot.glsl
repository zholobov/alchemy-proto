#[compute]
#version 450

// liq_spigot: the spigot's stage, the first of a substep while the spigot
// is on (liquids design 2026-11-02, 6.7 and 7.2; exact R1, R2, R4 and P2;
// bounds B1 and B5; rulings R9 and R17), the transcription of LiqSpigot.run
// and LiqSpigot._spawn (src/liquids/twin/stage_spigot.gd), bit-equal to
// them. The substep's share of the tick's rate is total = rate_q + carry,
// amount = total / SUBSTEPS_PER_TICK, the carry total - amount *
// SUBSTEPS_PER_TICK (the remainder is kept, R1); it is appended as amount
// / SPAWN_AMOUNT_Q particles of SPAWN_AMOUNT_Q and one of what is left
// when that is not 0, in that order: the n-th particle of the substep
// takes the slot live + n, the index the twin's append gives it. Each lies
// at the nozzle, is KIND_LIQUID of the spigot's substance with its solutes,
// carries and reserved words 0, and has the aim perturbed by the
// perpendicular scaled by f / FRAC_ONE, vel_x = aim_x + (-aim_y * f) /
// FRAC_ONE and vel_y = aim_y + (aim_x * f) / FRAC_ONE by orientation (B5),
// f = hash32(run_seed, tick, substep, n) % (2 * SPIGOT_SPREAD_Q + 1) -
// SPIGOT_SPREAD_Q, then the cap on each axis; its energy is
// ambient_energy_of its amount (R2, the paint law). spigot_amount and
// spigot_energy take the amount and the energy of every spawn; they
// accumulate over the tick, and no stage clears them (R9). A spawn is an
// append, not a changed word: it sets no changed flag (R17). With the
// spigot off the stage does nothing and the carry stays.
//
// One invocation walks the substep's particles in order: a serial stage,
// so the slots it fills and the sums it leaves cannot depend on
// scheduling, and the twin's index order is its own. The file's local
// size is 1 and its dispatch is one group, so there is one invocation by
// construction and no line that could be forgotten makes it so (ruling
// R113 of 2026-11-11). It is the one stage of a substep that moves
// `live`; the stages after it read the count it leaves.
//
// The roads (B1). The total is formed unsigned, a rate that is not
// negative plus a carry under SUBSTEPS_PER_TICK (the range check of an
// upload holds both, LiquidStateRange): under 2^31 + 12 for any rate the
// state holds. The count of particles is at most that total over 12 over
// the spawn amount, 1366 for the largest rate the range check passes; for
// any two words the buffer could hold, read unsigned, the loop's rounds
// are at most 2730 (two words under 2^32, over 12, over the spawn amount)
// and the particles 2731 with the remainder's, and the cover test below
// holds the count to the slots the dispatches cover, k.live - first,
// before a slot is written: the loop is bounded whatever the buffers hold.
// hash32 takes the run seed's and the tick's two words from the push block
// and the substep's index and the particle's number as words (the twin's
// 64-bit values: both are under 2^31 here, their high words 0). A
// perpendicular component times f is one signed product (mul64; the minus
// of -aim_y is put on f, which is under 2^17, so the most negative word
// needs no negation), divided by FRAC_ONE by orientation (div_oriented64);
// the sum with the aim is one word, as the twin asserts it fits. The
// energy is formed once for a full particle and once for the remainder.
//
// What the dispatches cover (the review of Task 18's M2). The particle
// dispatches of this substep cover the slots the CPU counts after this
// stage, k.live, which it derives from the rate and the carry by the same
// law (LiquidSubstepDriver.spawned). The stage appends only what they
// cover: when its own count would leave more particles than k.live, or
// the count the device holds is not one of the buffer's, it appends
// nothing, changes no word of the state and leaves MARK_REFUSED in the
// driver's D_SPIGOT_MARK, which the substep's turn makes a fault that
// halts the substeps until the CPU reads it. So no stage runs on a part
// of the particles, and a spawn never writes past the particle buffer
// (the CPU records no call whose spawns would pass the capacity, and
// k.live is at most that).
//
// The mark (ruling R112 of 2026-11-11). While the device's spigot is on
// the stage leaves a mark that it ran, MARK_RAN, whatever it appended
// (MARK_REFUSED when it refused). The turn reads it: a substep that ran
// with the device's spigot on and no mark is one whose dispatches held no
// spigot stage, the solver's copy of `on` being off, and the turn makes
// that a fault too, so a spawn the CPU did not record is as loud as one
// it could not cover. The mark is a word idle() does not read: no stage
// of the substep changes what another stage's early-out reads.
//
// No value the source assigns once from a buffer read, directly, by an
// expression or through a function that stores nothing, is used behind a
// store to its word (ruling R131 of 2026-11-11 as R165 of 2026-11-16 words
// it; liq_merge_split's header has the rule whole, what stands outside it,
// its one exception, and what the Vulkan path of this machine makes of
// each form). The share, the count and the amounts are formed from the
// rate and the carry, and the first slot is the live count, all read
// before anything is stored; the live count and the carry are stored last,
// the live count first (the carry's new value is formed from the rate and
// the carry alone), each behind every use of what was formed from its
// word. Between the reads and those two stores stand the mark (nothing is
// read from the driver's buffer but idle()'s test), spawn's stores to the
// particle buffer, from which this stage reads nothing, and its two sums,
// each a word read in the statement that stores to it: the order the
// record's form F27 holds to its source (tests/perf/exact_arith/REPORT.md,
// probe 5). (Until the safety item's part 3, 2026-11-15, the carry was
// stored before the spawns, whose count and amounts are formed from it.
// That form was right on both drivers of this machine, the carry's plain
// store standing in main's own text between the reads and those uses; it
// is not kept, because the rule does not lean on what a translator keeps.)
//
// A substep the solver sleeps through runs no stage (design 6.4): the
// stage returns first when idle() holds (liquid_grid.glslinc), before it
// reads or writes a word of the state. While the spigot is on no substep
// is slept through.

layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict readonly buffer SubstanceDensity { int substance_density[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer SubstanceCapacity { int substance_capacity[]; };
layout(set = 0, binding = 4, std430) restrict buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc 419d95e2795ff7615a136e2e45e03ba8
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc 902d1b850fc300ecc7566ed10faf4fe2

// LiqSpigot._spawn: appends the n-th particle of the substep, of the
// given amount and energy, at the slot `slot`.
void spawn(int slot, int amount, int energy, int n) {
    uint draw = hash32(uint(k.run_seed_hi), uint(k.run_seed_lo), uint(k.tick_hi), uint(k.tick_lo), 0u, uint(k.substep), 0u, uint(n));
    int f = int(draw % uint(2 * k.spigot_spread_q + 1)) - k.spigot_spread_q;
    int aim_x = sc.spigot_vel_x_q;
    int aim_y = sc.spigot_vel_y_q;
    int hi;
    uint lo;
    mul64(aim_y, -f, hi, lo);
    int vx = aim_x + div_oriented64(hi, lo, FRAC_ONE);
    mul64(aim_x, f, hi, lo);
    int vy = aim_y + div_oriented64(hi, lo, FRAC_ONE);
    int base = slot * PARTICLE_WORDS;
    for (int word = 0; word < PARTICLE_WORDS; word++) {
        particles[base + word] = 0;
    }
    particles[base + W_POS_X] = sc.spigot_x_q;
    particles[base + W_POS_Y] = sc.spigot_y_q;
    particles[base + W_VEL_X] = clamp(vx, -k.vel_cap_q, k.vel_cap_q);
    particles[base + W_VEL_Y] = clamp(vy, -k.vel_cap_q, k.vel_cap_q);
    particles[base + W_SUBSTANCE] = sc.spigot_substance;
    particles[base + W_KIND] = KIND_LIQUID;
    particles[base + W_AMOUNT] = amount;
    particles[base + W_ENERGY] = energy;
    sc.spigot_amount += amount;
    sc.spigot_energy += energy;
}

// LiqSpigot.run
void main() {
    if (idle()) {
        return;
    }
    if (sc.spigot_on == 0) {
        return;
    }
    uint total = uint(sc.spigot_rate_q) + uint(sc.spigot_carry);
    uint share = total / uint(k.substeps_per_tick);
    int amount = int(share);
    int full = amount / k.spawn_amount_q;
    int rest = amount - full * k.spawn_amount_q;
    int count = full + ((rest > 0) ? 1 : 0);
    int first = sc.live;
    if (first < 0 || first > k.live || count > k.live - first) {
        driver[D_SPIGOT_MARK] = MARK_REFUSED;
        return;
    }
    driver[D_SPIGOT_MARK] = MARK_RAN;
    int sub = sc.spigot_substance;
    if (full > 0) {
        int energy = ambient_energy_of(k.spawn_amount_q, substance_density[sub], substance_capacity[sub], k.t_ambient_q);
        for (int n = 0; n < full; n++) {
            spawn(first + n, k.spawn_amount_q, energy, n);
        }
    }
    if (rest > 0) {
        spawn(first + full, rest, ambient_energy_of(rest, substance_density[sub], substance_capacity[sub], k.t_ambient_q), full);
    }
    sc.live = first + count;
    sc.spigot_carry = int(total - share * uint(k.substeps_per_tick));
}
