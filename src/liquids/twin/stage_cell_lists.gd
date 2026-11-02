class_name LiqCellLists
extends RefCounted
## The per-cell particle lists (liquids design 2026-11-02, sections 5 and
## 13; exact P3): a counting sort of the live particles by cell_of_particle
## into cell_start and cell_particles, so that cell c's particles are
## cell_particles[cell_start[c] .. cell_start[c + 1]) and the serial walks
## of the apply, the merge and the split (plan Task 10) read a cell in a
## defined order. Four passes over cell_start and no scratch (exact S5):
## the counts land at cell_start[c + 1]; a prefix sum turns them into the
## starts; the scatter walks the particles in index order, placing each at
## its cell's cursor cell_start[c] and advancing it, so every run is
## ascending by particle index as it is written and each cursor ends at
## the next cell's start; a shift down by one entry restores the starts.
## The GPU's formulation (plan Task 21) scatters by atomic counters in
## whatever order its threads run and then sorts each run ascending, and
## lands on the same lists, the documented tie-break of P3. Every value
## stored is a count or an index at most live, which fits a word (B1).


static func run(s: LiquidState) -> void:
	var n := s.cell_count
	s.cell_start.fill(0)
	for i in range(s.live):
		s.cell_start[s.cell_of_particle(i) + 1] += 1
	for c in range(1, n + 1):
		s.cell_start[c] += s.cell_start[c - 1]
	s.cell_particles.resize(s.live)
	for i in range(s.live):
		var c := s.cell_of_particle(i)
		s.cell_particles[s.cell_start[c]] = i
		s.cell_start[c] += 1
	for c in range(n, 0, -1):
		s.cell_start[c] = s.cell_start[c - 1]
	s.cell_start[0] = 0
