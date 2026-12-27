#[compute]
#version 450

// liq_cell_sort: the order of the per-cell particle lists (liquids design
// 2026-11-02, sections 5 and 13; exact P3), the second half of
// LiqCellLists.run (src/liquids/twin/stage_cell_lists.gd). The twin
// scatters the particles in index order, so every run of its lists is
// ascending by particle index as it is written; liq_cell_lists scatters by
// atomic counters in whatever order the threads run, and this stage sorts
// each run ascending, which lands on the twin's lists (the tie-break of P3:
// the indices of a run are distinct, so its ascending order is one order).
//
// One invocation per cell (x, y): it sorts its own run,
// cell_particles[cell_start[c] .. cell_start[c + 1]), in place, by a
// heapsort: the run is made a max-heap (every entry at least its two
// children at 2 * at + 1 and 2 * at + 2), then the largest entry is swapped
// to the end of the part still unsorted and the heap restored over what
// remains, until one entry is left.
//
// The bound (the range row of this stage; plan Task 18, ruling R78): a run
// has no cap of its own. The merge joins particles only up to the spawn
// amount, so a crowded cell holds more than MERGE_ABOVE, and nothing but
// the particle capacity bounds what one cell may hold; the run's length n
// is at most `live`, which is at most the capacity, and every index and
// counter here is at most that (B1). The heapsort takes at most about
// 2 * n * log2(n) steps for any run and needs no scratch: under four
// million for a run of the sandbox's whole capacity of 110_592, where an
// insertion sort's n * n / 4, three thousand million, would hold one
// thread for seconds; a run of sixteen takes about a hundred.
//
// Order-free (exact S1, P3): the runs of two cells share no entry, so no
// invocation reads or writes a word another writes; the result of an
// invocation is its run's entries in ascending order, which does not
// depend on the order the scatter left them in.
//
// The run's bounds are words of cell_start, and this is the one stage
// whose loops and whose writes go where a scratch word says. After the
// scatter the starts are a prefix sum and every run lies inside the
// lists; so that starts which are not one (lists uploaded with other
// words: nothing the solver makes) cannot send the sort outside the
// buffer or hold a thread for good, the start is held to 0 .. capacity
// and the length to what the buffer has left after it, which changes
// nothing for a run the scatter made.
//
// Two values here are used behind a store to their own word: the one
// exception of the rule of a value read from a buffer (ruling R165 of
// 2026-11-16, after rulings R161 and R162 of 2026-11-15;
// liq_merge_split's header has the rule whole and what the Vulkan path of
// this machine makes of each form). No order of the statements removes
// either use: an exchange in place keeps one entry while its word is
// overwritten. And each value has a use that stands, in the text, behind
// a plain store of its function's own text to the buffer, which is what
// the exception asks and what makes that path keep the value for every
// use.
//   - main's `largest` is the heap's largest entry, read from the run's
//     first word. Its one use, the store of it at the end of the part
//     still unsorted, stands in the text behind main's plain store of the
//     last entry over the first word (form F19 of the record; F04 is the
//     same with one store). The call of sift_down, which stores, stands
//     behind that use.
//   - sift_down's `value` is the sinking entry, read from the root before
//     the walk, whose first turn stores a child over the root. Its last
//     use, the store at the walk's end, stands in the text behind the
//     walk's plain store: by that use the value stands under the
//     exception, and the path keeps it from its read on. Its other use,
//     the walk's test, stands before the walk's store in the text and,
//     from the second turn on, behind it in the run: it reads the kept
//     value, the path keeping a value for every use, a loop's next turn
//     among them (F20, which is this walk, and whose words come out as
//     its source's only when the second turn's test reads the kept entry;
//     in the translated stage both values are temporaries declared at
//     their reads). A value none of whose uses stood behind the store in
//     the text would be read again at that turn (F05) and is never an
//     exception. The walk's store is to an index the walk moves: the
//     keeping is by buffer, whichever word a plain store of the
//     function's own text names (F26).
// Both are right GLSL and right on Metal, and right on the Vulkan path of
// this machine by those measured forms: tests/perf/exact_arith/
// gpu_reread_forms.gd holds F04, F19, F20 and F26 to their source on
// whatever path it is run on and fails when one differs (the record of
// this machine: tests/perf/exact_arith/REPORT.md, probe 5). The parity
// row that holds the two is the lists' own, on both drivers:
// liquid_parity_stages, "stage liq_cell_lists" (with `largest` read again
// behind its store any run of two entries comes out with one index
// twice, and with `value` read again a run of two that stands in rising
// order does, the heap's build lifting the larger entry over the root).
// A sort that kept no entry across a store would be another sort (an
// exchange by three stores of an exclusive or, at three times the stores
// of a step; a merge into a second buffer): ruling R161 (b) lets the two
// stand, and none is built here.
//
// A substep the solver sleeps through runs no stage (design 6.4): every
// invocation returns first when idle() holds (liquid_grid.glslinc), before
// it reads or writes a word of the state.

layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer CellStart { int cell_start[]; };
layout(set = 0, binding = 1, std430) restrict buffer CellParticles { int cell_particles[]; };
layout(set = 0, binding = 2, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 3, std430) restrict readonly buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc e3e230612a0b823dd402c30c37ef8f86

// Restores the max-heap of the n entries from `first` on, below the entry
// at `root`, which alone may be smaller than a child of its own: the entry
// sinks, each time under its larger child, until both children are at most
// it or it has none.
void sift_down(int first, int root, int n) {
    int value = cell_particles[first + root];
    int at = root;
    while (true) {
        int child = 2 * at + 1;
        if (child >= n) {
            break;
        }
        if (child + 1 < n && cell_particles[first + child + 1] > cell_particles[first + child]) {
            child = child + 1;
        }
        if (cell_particles[first + child] <= value) {
            break;
        }
        cell_particles[first + at] = cell_particles[first + child];
        at = child;
    }
    cell_particles[first + at] = value;
}

// The order of LiqCellLists.run's scatter: every run ascending
void main() {
    if (idle()) {
        return;
    }
    int x = int(gl_GlobalInvocationID.x);
    int y = int(gl_GlobalInvocationID.y);
    if (x >= k.width || y >= k.height) {
        return;
    }
    int c = y * k.width + x;
    int first = clamp(cell_start[c], 0, k.capacity);
    int n = clamp(cell_start[c + 1] - cell_start[c], 0, k.capacity - first);
    for (int root = n / 2 - 1; root >= 0; root--) {
        sift_down(first, root, n);
    }
    for (int end = n - 1; end > 0; end--) {
        int largest = cell_particles[first];
        cell_particles[first] = cell_particles[first + end];
        cell_particles[first + end] = largest;
        sift_down(first, 0, end);
    }
}
