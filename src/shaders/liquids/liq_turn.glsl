#[compute]
#version 450

// liq_turn: the substep driver's two steps on the device (liquids design
// 2026-11-02, 6.4, exact P5; plan Task 20), which are no stage of the
// twin's but the code of its driver (LiquidTwinSolver.run_substeps and the
// last lines of _run_substep), selected by the push block's `part`:
//   part 0  the opening check of a call (the review of Task 18's M2): the
//           particle dispatches of the call cover the slots the CPU
//           counts, k.live; when the device holds more, sc.live above
//           k.live, the fault is set (FAULT_LIVE) and every stage of
//           every substep returns at once from then on (idle), so that
//           no stage runs on a part of the particles. The CPU reads the
//           fault with the driver's words, reports it and clears it.
//   part 1  the turn, the substep's last dispatch. When a fault halted
//           the substep, nothing. When the substep was slept through
//           (sleeps: the twin's `skip_enabled and _asleep and not _woken
//           and not on`), it is counted as skipped and nothing else
//           changes: the twin's `_substeps_skipped += count - k` taken a
//           substep at a time, every later substep of the call sleeping
//           by the same words. When the substep ran: the verdict is
//           taken, D_ASLEEP = 1 when changed[flag] is clear (the twin's
//           `_asleep = s.changed[s.flag] == 0`), the wake is consumed
//           (`_woken = false`), the flag turns (`s.flag = 1 - s.flag`)
//           and the substep is counted as run. The spigot's mark of
//           the substep (D_SPIGOT_MARK) is read and cleared here, where
//           no stage of the substep is left to read a fault: a spawn the
//           stage refused (MARK_REFUSED) becomes the fault FAULT_SPAWN,
//           and no mark at all while the device's spigot is on becomes
//           FAULT_UNRECORDED (ruling R112 of 2026-11-11: the substep's
//           dispatches held no spigot stage, so the device ran it without
//           its spawn; the solver's copy of the spigot's `on` and the
//           device's word part, and the read that reports the fault
//           mends the copy).
// The two counters are two words each (design B1: a count of substeps
// since setup passes a word in 207 days of running), added to through
// add64.
//
// One invocation: a serial step, so nothing here depends on scheduling.
// The file's local size is 1 and each of its dispatches is one group, so
// there is one invocation by construction and no line that could be
// forgotten makes it so (ruling R113 of 2026-11-11). It reads the changed
// word only after every stage of the substep has run (each dispatch is a
// compute list of its own, in order), and it is the one writer of
// D_ASLEEP, D_WOKEN and the flag on the device: the words every stage's
// first test reads (idle) are written here, after the substep's last
// stage, and by the CPU between calls, never by a stage. The flag it
// stores is 0 or 1 whatever it read.
//
// No value the source assigns once from a buffer read, directly, by an
// expression or through a function that stores nothing, is used behind a
// store to its word (ruling R131 of 2026-11-11 as R165 of 2026-11-16 words
// it; liq_merge_split's header has the rule whole, what stands outside it,
// its one exception, and what the Vulkan path of this machine makes of
// each form). The turn reads the spigot's mark, tests it twice and clears
// it behind both tests (the fault it sets between them is another word);
// it reads the flag's index once and uses it before the flag's store.
// count_one stores a counter's high word first, which is formed from both
// words read (the low word's carry), and the low word behind it, which is
// formed from the low word alone. (Until the safety item's part 3,
// 2026-11-15, the mark was cleared before its tests and the low word
// stored first. Both forms were right on both drivers of this machine: the
// mark's clearing was a plain store of turn's own text standing between
// its read and its tests, and the counter's two words are the out values
// of add64, which the translated stage holds in locals of their own. They
// are not kept, because the rule does not lean on what a translator
// keeps.)

layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict readonly buffer Changed { int changed[]; };
layout(set = 0, binding = 2, std430) restrict buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc 419d95e2795ff7615a136e2e45e03ba8
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc 1064bc475722aabbe2cef586e52a6d65

// Adds 1 to the two-word counter whose low word is driver[lo_at] and whose
// high word follows it.
void count_one(int lo_at) {
    int hi;
    uint lo;
    add64(driver[lo_at + 1], uint(driver[lo_at]), 0, 1u, hi, lo);
    driver[lo_at + 1] = hi;
    driver[lo_at] = int(lo);
}

// The opening check of a call
void open_call() {
    if (sc.live > k.live) {
        driver[D_FAULT] = driver[D_FAULT] | FAULT_LIVE;
    }
}

// LiquidTwinSolver.run_substeps' count of a skipped substep, and
// _run_substep's verdict, wake, flip and count of one that ran
void turn() {
    if (driver[D_FAULT] != 0) {
        return;
    }
    if (sleeps()) {
        count_one(D_SKIPPED_LO);
        return;
    }
    int mark = driver[D_SPIGOT_MARK];
    if (mark == MARK_REFUSED) {
        driver[D_FAULT] = driver[D_FAULT] | FAULT_SPAWN;
    } else if (mark == 0 && sc.spigot_on != 0) {
        driver[D_FAULT] = driver[D_FAULT] | FAULT_UNRECORDED;
    }
    driver[D_SPIGOT_MARK] = 0;
    int f = flag_word();
    driver[D_ASLEEP] = (changed[f] == 0) ? 1 : 0;
    driver[D_WOKEN] = 0;
    sc.flag = 1 - f;
    count_one(D_RUN_LO);
}

void main() {
    if (k.part == 0) {
        open_call();
    } else {
        turn();
    }
}
