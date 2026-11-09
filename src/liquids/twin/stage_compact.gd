class_name LiqCompact
extends RefCounted
## Compaction at the tick boundary (liquids design 2026-11-02, 5, 7.3;
## exact P3, R3; ruling R10 of 2026-11-02): a particle whose amount
## reached 0 (consumed, converted, merged away) is dead, and its slot is
## dropped by a stable prefix sum over the live particles in index order,
## each live particle's PARTICLE_WORDS words moved to the slot the count
## of live particles before it names, the buffer resized and live
## updated; the survivors keep their order and their indices are stable
## within a tick. The words are moved, not derived, so they are copied
## directly (their fit is the fit they had, B1) and no changed flag is
## set: whatever killed the particle set it (a REMOVE, the conversion of
## stage 15, a merge) and the boundary's apply runs this twice, after the
## edits and after the spawns and the merge and split (3 step 4). The
## per-cell lists are stale after and LiqCellLists rebuilds them. The GPU
## formulation is the prefix sum over the alive flags (P3).

const WORDS := LiquidConstants.PARTICLE_WORDS


static func run(s: LiquidState) -> void:
	## Drops the dead slots.
	var n := 0
	for i in range(s.live):
		var src := i * WORDS
		if s.particles[src + LiquidConstants.W_AMOUNT] == 0:
			continue
		if n != i:
			var dst := n * WORDS
			for w in range(WORDS):
				s.particles[dst + w] = s.particles[src + w]
		n += 1
	s.particles.resize(n * WORDS)
	s.live = n
