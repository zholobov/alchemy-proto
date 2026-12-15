# Diagnosis seat: puts env-driven experiment switches into the SCRATCH copy (never the repository).
#   stage_merge_split.gd: DIAG_NO_MEND=1 the sized walk skips the mend; DIAG_NO_DIVIDE=1 the sized split keeps only the
#     clause in force; DIAG_LONE_SPLIT=<q> a particle alone of its key in its cell and of at least <q> also halves (trial of proposal P3).
#   stage_gradient.gd, stage_jacobi.gd: DIAG_FACE=1 a face between a FLUID cell and an AIR cell that holds matter weighs
#     the mean of the two cells' inv_rho, as a face between two FLUID cells does (trial of proposal P1).
import sys
root = sys.argv[1]
assert "/scratchpad/diag2/tree" in root, "scratch copy only"
def patch(rel, pairs):
    p = root + "/" + rel
    s = open(p).read()
    for a, b in pairs:
        assert s.count(a) == 1, (rel, a)
        s = s.replace(a, b)
    open(p, "w").write(s)
    print("switched", p)
patch("src/liquids/twin/stage_merge_split.gd", [
 ("static func run_sized(", '''static var diag_no_mend := OS.get_environment("DIAG_NO_MEND") == "1"
static var diag_no_divide := OS.get_environment("DIAG_NO_DIVIDE") == "1"
static var diag_lone := int(OS.get_environment("DIAG_LONE_SPLIT")) if OS.get_environment("DIAG_LONE_SPLIT") != "" else 0


static func run_sized('''),
 ("		reshaped = _mend(s, first, last) or reshaped\n", "		if not diag_no_mend:\n			reshaped = _mend(s, first, last) or reshaped\n"),
 ("		if amount > LiquidConstants.SIZE_MAX_Q or (amount > LiquidConstants.SPAWN_AMOUNT_Q and count + made < SPLIT_BELOW):\n",
  '''		var over := amount > LiquidConstants.SIZE_MAX_Q and not diag_no_divide
		var lone := false
		if diag_lone > 0 and amount >= diag_lone:
			lone = true
			for k2 in range(first, last):
				var j := s.cell_particles[k2]
				if j != i and s.particle(j, LiquidConstants.W_AMOUNT) > 0 and _same_key(s, i, j):
					lone = false
					break
		if over or lone or (amount > LiquidConstants.SPAWN_AMOUNT_Q and count + made < SPLIT_BELOW):
'''),
])
patch("src/liquids/twin/stage_gradient.gd", [
 ("static func _loss(", '''static var diag_face := OS.get_environment("DIAG_FACE") == "1"


static func _loss('''),
 ("	elif there_fluid:\n		weight = s.inv_rho[there]\n", '''	elif there_fluid:
		weight = s.inv_rho[there]
	if diag_face and there_fluid != here_fluid and s.inv_rho[there] > 0 and s.inv_rho[here] > 0:
		weight = (s.inv_rho[there] + s.inv_rho[here]) / 2
'''),
])
patch("src/liquids/twin/stage_jacobi.gd", [
 ("		else:\n			wsum += inv_c\n", '''		else:
			var n_air := ny * s.width + nx
			if LiqGradient.diag_face and s.inv_rho[n_air] > 0:
				wsum += (inv_c + s.inv_rho[n_air]) / 2
			else:
				wsum += inv_c
'''),
])
