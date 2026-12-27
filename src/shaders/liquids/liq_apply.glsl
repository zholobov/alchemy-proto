#[compute]
#version 450

// liq_apply: the boundary's edits (liquids design 2026-11-02, 3 step 4, 5
// and 7.3; bounds B1 and B5; exact R1, R2, D4, P3, S1; rulings R7, R10,
// R13, R18, R76 and R120; plan Task 21b), the transcription of LiqApply
// (src/liquids/twin/stage_apply.gd), bit-equal to it: REMOVE, SCALE_SOLUTE,
// ADD_SOLUTE and SET_ENERGY on the particles of an edited cell.
//
// One invocation per item of the batch the CPU wrote into `edits`
// (LiquidApplyLayout.pack_edits): an item is one edited cell with its rows,
// and the invocation walks the cell's run of the particle lists,
// cell_particles[cell_start[cell] .. cell_start[cell + 1]) in ascending
// index order (the lists were built just before, by the two list stages),
// once a row, in the rows' order. The CPU packs a cell's rows in the order
// the twin's walk runs them, its edits that are no SET_ENERGY in the sorted
// order and then its SET_ENERGY edits (design 7.3: "amount and solute
// edits, then set_energy"), so the rows are run as they come and a list
// past the buffer's room goes on in the next batch from the row it stopped
// at. A dead particle (amount 0) is absent to every edit (R10).
//
// The edits, each as the twin's function of that name runs it:
//   REMOVE        every matching live particle (that substance and kind)
//                 gives floor(amount * c / d), a product of two words over
//                 a word (mul_div_u); the remainder, c less the shares, is
//                 then taken in index order from the first matching
//                 particle that still holds some, as much as it holds. A
//                 particle brought to 0 is dead: its energy and its two
//                 solute amounts are 0. A remove of nothing (c = 0) is
//                 nothing.
//   SCALE_SOLUTE  every live particle's solute slot of the id holds
//                 amount * num / den, the twin's quotient of a signed
//                 amount by orientation (mul_div_oriented).
//   ADD_SOLUTE    the amount is shared among the cell's live KIND_LIQUID
//                 particles of the solvent by amount, floor(amount * a_i /
//                 A) with A their sum, the remainder to the lowest index,
//                 each share into the particle's slot of the id or its
//                 first empty slot. A is two words (a crowded cell's
//                 amounts pass a word), so the quotient is formed by
//                 mul_div_wide.
//   SET_ENERGY    the energy, two words, is partitioned among the cell's
//                 live particles by fine thermal mass (thermal_mass_fine on
//                 the substance table), floor(energy * m_i / M) with M
//                 their sum, two words, the remainder to the lowest live
//                 index; a dead particle of the run takes 0, and so does
//                 every particle when M is 0, the lowest then taking all.
// Every stored word goes through set_particle (the grid include's), which
// stores a word that differs and sets the changed flag for a motion word:
// a REMOVE changes an amount and sets it, the three others change energy
// and solute words and leave it clear (R18).
//
// Where the twin stops (its asserts on the state: a remove that finds less
// than it takes, an ADD_SOLUTE with no particle of the solvent or no free
// slot, a quotient past a word) the stage stores what its arithmetic
// gives and stops nowhere; the range check of the edits
// (LiquidApplyLayout.edit_fault) refuses what the twin asserts on the
// arguments alone, before anything goes up.
//
// Order-free (exact S1, P3). The items of one batch are distinct cells
// (the CPU cuts a batch so), a particle stands in one cell's run, and an
// invocation writes the particles of its own cell's run alone; the changed
// flag takes an atomic OR. Within an invocation the walk is serial, in the
// twin's order.
//
// The roads (B1). Every loop over a run is bounded by the pool's capacity
// and one over the rows by the rows' room, the push block's words, and
// leaves at the run's or the item's end; a run's bounds, a particle's
// index, an item's cell and its rows are held to their buffers where they
// are read (the apply's include; clamp), so no word `edits` or the lists
// could hold sends a read or a store outside a buffer. mul_div_wide runs
// 96 rounds whatever its operands.
//
// No value the source assigns once from a buffer read, directly, by an
// expression or through a function that stores nothing, is used behind a
// store to its word (ruling R131 of 2026-11-11 as R165 of 2026-11-16
// words it; liq_merge_split's header has the rule whole, what stands
// outside it, its one exception, and what the Vulkan path of this
// machine makes of each form). Every store here is made through
// set_particle, a call, which is never an exception, so no value formed
// from a read of a particle's word, a local or a function's result, is
// named behind a call that stores to that word; what stands outside the
// rule here, leave's parameter and the sums carried from particle to
// particle, is ordered the same:
//   - leave stores the amount last. The amount it is handed is formed
//     from the amount its caller read, and the test of a dead particle
//     stands before the store (the energy and the two solute amounts it
//     zeroes are other words);
//   - remove_edit adds a share to `taken`, and takes a part off
//     `remainder`, before it calls leave: the share and the part are
//     formed from the amount read. `taken` and `remainder` are carried
//     from particle to particle: sums of shares and parts, each formed
//     before its particle's store, which name no word to read again;
//   - scale_solute_edit reads each word in the statement that stores to
//     it, and so does add_to_slot where the solute's slot is held; where
//     it claims an empty slot it stores the solute's id behind the test
//     that found the slot empty and the amount unread, and no local holds
//     either word. add_solute_edit's and set_energy_edit's shares are
//     formed from amounts and the substance table, which neither edit
//     stores, and their sums (the totals, `given`) are carried.
//     set_energy_edit's last statement reads the lowest particle's
//     energy again behind the walk's stores: it means the share the walk
//     stored there, to which the twin adds the remainder.
// (Until the safety item's part 3, 2026-11-15, leave tested its amount
// behind the store and remove_edit summed behind the call. Both forms
// were right on both drivers of this machine: leave's amount is a
// parameter, and the share and the part were each named more than once.
// A function's result or an expression named once behind the call would
// have been evaluated there, on the amount the store left: forms F02 and
// F08 of tests/perf/exact_arith/REPORT.md, probe 5. They are not kept,
// because the rule does not lean on what a translator keeps.)
//
// The boundary does not sleep: the stage asks the fault alone (halted).

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict buffer Changed { int changed[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer CellStart { int cell_start[]; };
layout(set = 0, binding = 4, std430) restrict readonly buffer CellParticles { int cell_particles[]; };
layout(set = 0, binding = 5, std430) restrict readonly buffer SubstanceDensity { int substance_density[]; };
layout(set = 0, binding = 6, std430) restrict readonly buffer SubstanceCapacity { int substance_capacity[]; };
layout(set = 0, binding = 7, std430) restrict readonly buffer Driver { int driver[]; };
layout(set = 0, binding = 8, std430) restrict readonly buffer Edits { int edits[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_DRIVER
#define LIQUID_GRID_STORE
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc e3e230612a0b823dd402c30c37ef8f86
#include "liquid_readback.glslinc"
// include-hash liquid_readback.glslinc c3e029dec45552827e4088557ebe06a3
#define LIQUID_APPLY_HALT
#define LIQUID_APPLY_RUNS
#include "liquid_apply.glslinc"
// include-hash liquid_apply.glslinc 9164ee20e5d7f4694990514428326916

// The low word of floor(a * b / d) for the unsigned values a = a_hi * 2^32
// + a_lo, b a word and d = d_hi * 2^32 + d_lo: the twin's FixedMath.mul_div
// where its divisor, or its first operand, is a sum past a word. The
// product is three words, a_lo * b with a_hi * b a word up; the quotient
// is formed by 96 rounds of restoring shift-subtract division, the
// remainder two words: each round shifts the remainder left by one and
// brings in the product's next bit from the top, so the true shifted
// remainder is under 2 * d, and subtracts d when it reaches d, which a
// remainder whose top bit was set before the shift has done whatever its
// wrapped words read (the carry test of udivmod64_32); the wrapped
// difference is exact because the true difference is under d. The caller
// keeps d above 0 and the quotient under 2^32, as the twin's stores
// assert. Two of its lines are carries, which plan Task 21b's fix round 1
// (the tests review's Minor 2) took for holds that no state the CPU's
// side packs reaches; one is none:
//   - the carry into the product's third word. An add's first operand is
//     one word (a_hi is 0, so the sum that could carry adds to 0). An
//     energy's product with a fine mass was taken to stay under 2^63, the
//     twin forming it in 64 signed bits; that premise is withdrawn (the
//     safety item's part 1, rulings R65 and R135 of 2026-11-12): a cell
//     at the portion's bound holds an energy whose product with a
//     particle's fine mass passes 63 bits, and the twin's share there is
//     a wide quotient (FixedMath.mul_div_wide). In the dense cell's cases
//     of the apply parity (LiquidApplyStates' edits_dense and
//     apply_dense, the safety item's part 3) the energies from
//     20_971_500_000 on are two words, the product's third word is in
//     use and the sum that forms the second word carries into it: the
//     parity reaches this line on both drivers, and without the carry
//     the shares are not the twin's;
//   - the carry of the remainder's shift, which is a hold, kept so that
//     the function is the quotient for any operands. It arises when the
//     remainder's top bit is set before a shift, which wants a divisor
//     above 2^63; the divisors are a cell's sum of amounts and its sum of
//     fine masses, which the twin holds in 64 signed bits: under 2^47
//     with every particle of the sandbox's pool in one cell. No parity
//     can reach it; the form's unit test (apply_pack_wide_quotient) holds
//     it by a value of its own, as it holds the first.
uint mul_div_wide(uint a_hi, uint a_lo, uint b, uint d_hi, uint d_lo) {
    uint p0;
    uint up;
    umulExtended(a_lo, b, up, p0);
    uint p1;
    uint p2;
    umulExtended(a_hi, b, p2, p1);
    p1 = p1 + up;
    // The carry into the third word (the comment above).
    p2 = p2 + ((p1 < up) ? 1u : 0u);
    uint r_hi = 0u;
    uint r_lo = 0u;
    uint q = 0u;
    for (int bit = 0; bit < 96; bit++) {
        uint carry = r_hi >> 31;
        r_hi = (r_hi << 1) | (r_lo >> 31);
        r_lo = (r_lo << 1) | (p2 >> 31);
        p2 = (p2 << 1) | (p1 >> 31);
        p1 = (p1 << 1) | (p0 >> 31);
        p0 = p0 << 1;
        q = q << 1;
        // `carry` is a hold (the comment above): the carry of the
        // remainder's shift.
        if (carry != 0u || r_hi > d_hi || (r_hi == d_hi && r_lo >= d_lo)) {
            uint borrow = (r_lo < d_lo) ? 1u : 0u;
            r_lo = r_lo - d_lo;
            r_hi = r_hi - d_hi - borrow;
            q = q | 1u;
        }
    }
    return q;
}

// LiqApply._matches: whether particle i is live and of the substance and
// kind.
bool matches(int i, int substance, int kind) {
    int base = i * PARTICLE_WORDS;
    return particles[base + W_AMOUNT] > 0 && particles[base + W_SUBSTANCE] == substance && particles[base + W_KIND] == kind;
}

// LiqApply._leave: particle i's amount after a remove; at 0 it is dead and
// its energy and solute amounts are 0 too. The amount is stored last: it
// is formed from the amount the caller read, and no statement behind the
// store names it (the header's rule of a value read from a buffer).
void leave(int i, int amount) {
    if (amount == 0) {
        set_particle(i, W_ENERGY, 0);
        set_particle(i, W_SOLUTE_AMT_A, 0);
        set_particle(i, W_SOLUTE_AMT_B, 0);
    }
    set_particle(i, W_AMOUNT, amount);
}

// LiqApply._remove on the run of n entries from `first`: the shares, then
// the remainder in index order. A share is added, and a part taken off
// the remainder, before leave stores the amount each was formed from (the
// header's rule of a value read from a buffer).
void remove_edit(int first, int n, int substance, int kind, int c, int d) {
    if (c == 0) {
        return;
    }
    int taken = 0;
    for (int at = 0; at < k.capacity; at++) {
        if (at >= n) {
            break;
        }
        int i = run_particle(first + at);
        if (!matches(i, substance, kind)) {
            continue;
        }
        int amount = particles[i * PARTICLE_WORDS + W_AMOUNT];
        int share = int(mul_div_u(uint(amount), uint(c), uint(d)));
        if (share > 0) {
            taken += share;
            leave(i, amount - share);
        }
    }
    int remainder = c - taken;
    for (int at = 0; at < k.capacity; at++) {
        if (at >= n || remainder == 0) {
            break;
        }
        int i = run_particle(first + at);
        if (!matches(i, substance, kind)) {
            continue;
        }
        int amount = particles[i * PARTICLE_WORDS + W_AMOUNT];
        int part = min(remainder, amount);
        remainder -= part;
        leave(i, amount - part);
    }
}

// LiqApply._scale_solute: every live particle's solute slot of the id
// scaled by num / den.
void scale_solute_edit(int first, int n, int substance, int num, int den) {
    for (int at = 0; at < k.capacity; at++) {
        if (at >= n) {
            break;
        }
        int i = run_particle(first + at);
        int base = i * PARTICLE_WORDS;
        if (particles[base + W_AMOUNT] == 0) {
            continue;
        }
        if (particles[base + W_SOLUTE_A] == substance) {
            set_particle(i, W_SOLUTE_AMT_A, mul_div_oriented(particles[base + W_SOLUTE_AMT_A], num, den));
        }
        if (particles[base + W_SOLUTE_B] == substance) {
            set_particle(i, W_SOLUTE_AMT_B, mul_div_oriented(particles[base + W_SOLUTE_AMT_B], num, den));
        }
    }
}

// LiqApply._add_to_slot: share into particle i's solute slot of the id, or
// into its first empty slot, which it then claims. A particle whose two
// slots hold other ids has no room: the twin stops there, and nothing is
// stored here.
void add_to_slot(int i, int substance, int share) {
    int base = i * PARTICLE_WORDS;
    if (particles[base + W_SOLUTE_A] == substance) {
        set_particle(i, W_SOLUTE_AMT_A, particles[base + W_SOLUTE_AMT_A] + share);
    } else if (particles[base + W_SOLUTE_B] == substance) {
        set_particle(i, W_SOLUTE_AMT_B, particles[base + W_SOLUTE_AMT_B] + share);
    } else if (particles[base + W_SOLUTE_A] == 0) {
        set_particle(i, W_SOLUTE_A, substance);
        set_particle(i, W_SOLUTE_AMT_A, share);
    } else if (particles[base + W_SOLUTE_B] == 0) {
        set_particle(i, W_SOLUTE_B, substance);
        set_particle(i, W_SOLUTE_AMT_B, share);
    }
}

// LiqApply._add_solute: the amount shared among the solvent's live liquid
// particles by amount, the remainder to the lowest index.
void add_solute_edit(int first, int n, int solvent, int substance, int amount) {
    if (amount == 0) {
        return;
    }
    uint total_hi = 0u;
    uint total_lo = 0u;
    int lowest = -1;
    for (int at = 0; at < k.capacity; at++) {
        if (at >= n) {
            break;
        }
        int i = run_particle(first + at);
        if (!matches(i, solvent, KIND_LIQUID)) {
            continue;
        }
        uint sum = total_lo + uint(particles[i * PARTICLE_WORDS + W_AMOUNT]);
        total_hi += (sum < total_lo) ? 1u : 0u;
        total_lo = sum;
        if (lowest < 0) {
            lowest = i;
        }
    }
    if (lowest < 0) {
        return;
    }
    int given = 0;
    for (int at = 0; at < k.capacity; at++) {
        if (at >= n) {
            break;
        }
        int i = run_particle(first + at);
        if (!matches(i, solvent, KIND_LIQUID)) {
            continue;
        }
        int share = int(mul_div_wide(0u, uint(amount), uint(particles[i * PARTICLE_WORDS + W_AMOUNT]), total_hi, total_lo));
        if (share > 0) {
            add_to_slot(i, substance, share);
            given += share;
        }
    }
    if (amount > given) {
        add_to_slot(lowest, substance, amount - given);
    }
}

// LiqApply._fine: particle i's fine thermal mass on the substance table,
// its substance held to the table's ids where it is read.
uint fine_of(int i) {
    int base = i * PARTICLE_WORDS;
    int sub = clamp(particles[base + W_SUBSTANCE], 0, k.sub_cap - 1);
    return thermal_mass_fine(uint(particles[base + W_AMOUNT]), uint(substance_density[sub]), uint(substance_capacity[sub]));
}

// LiqApply._set_energy: the energy (energy_hi, energy_lo) partitioned by
// fine thermal mass, the remainder to the lowest live index. The shares'
// sum and the remainder are kept as low words: what the lowest particle
// then holds fits a word (the twin asserts it), so the low words of the
// 64-bit sums the twin forms give it.
void set_energy_edit(int first, int n, uint energy_lo, uint energy_hi) {
    uint mass_hi = 0u;
    uint mass_lo = 0u;
    int lowest = -1;
    for (int at = 0; at < k.capacity; at++) {
        if (at >= n) {
            break;
        }
        int i = run_particle(first + at);
        if (particles[i * PARTICLE_WORDS + W_AMOUNT] == 0) {
            continue;
        }
        uint sum = mass_lo + fine_of(i);
        mass_hi += (sum < mass_lo) ? 1u : 0u;
        mass_lo = sum;
        if (lowest < 0) {
            lowest = i;
        }
    }
    bool massive = mass_hi != 0u || mass_lo != 0u;
    uint given = 0u;
    for (int at = 0; at < k.capacity; at++) {
        if (at >= n) {
            break;
        }
        int i = run_particle(first + at);
        int share = 0;
        if (massive && particles[i * PARTICLE_WORDS + W_AMOUNT] > 0) {
            share = int(mul_div_wide(energy_hi, energy_lo, fine_of(i), mass_hi, mass_lo));
        }
        set_particle(i, W_ENERGY, share);
        given += uint(share);
    }
    if (lowest >= 0) {
        set_particle(lowest, W_ENERGY, particles[lowest * PARTICLE_WORDS + W_ENERGY] + int(energy_lo - given));
    }
}

// LiqApply._walk on one item: the rows of cell `cell` from row_first on,
// row_count of them, in the order they stand, which is the order the twin
// runs them in.
void walk_item(int cell, int row_first, int row_count) {
    int first = run_first(cell);
    int n = run_count(cell);
    for (int r = 0; r < edit_rows_room(); r++) {
        if (r >= row_count) {
            break;
        }
        int at = edit_rows_base() + (row_first + r) * EDIT_ROW_WORDS;
        int kind = edits[at];
        if (kind == EDIT_REMOVE) {
            remove_edit(first, n, edits[at + 1], edits[at + 2], edits[at + 3], edits[at + 4]);
        } else if (kind == EDIT_SCALE_SOLUTE) {
            scale_solute_edit(first, n, edits[at + 1], edits[at + 2], edits[at + 3]);
        } else if (kind == EDIT_ADD_SOLUTE) {
            add_solute_edit(first, n, edits[at + 1], edits[at + 2], edits[at + 3]);
        } else if (kind == EDIT_SET_ENERGY) {
            set_energy_edit(first, n, uint(edits[at + 1]), uint(edits[at + 2]));
        }
    }
}

// LiqApply.run: an edited cell an invocation
void main() {
    if (halted()) {
        return;
    }
    int item = int(gl_GlobalInvocationID.x);
    int cells = k.width * k.height;
    if (item >= clamp(edits[ED_ITEMS], 0, cells)) {
        return;
    }
    int rows = clamp(edits[ED_ROWS], 0, edit_rows_room());
    int at = ED_HEADER_WORDS + item * ED_ITEM_WORDS;
    int cell = clamp(edits[at], 0, cells - 1);
    int row_first = clamp(edits[at + 1], 0, rows);
    int row_count = clamp(edits[at + 2], 0, rows - row_first);
    walk_item(cell, row_first, row_count);
}
