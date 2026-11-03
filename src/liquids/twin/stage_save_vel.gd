class_name LiqSaveVel
extends RefCounted
## Stage 5 of the substep (liquids design 2026-11-02, 6.1 stage 5): saves
## the face velocities after the wall zero and before gravity, u into
## u_old and v into v_old, so that stage 13's FLIP delta is the change the
## grid stages 6 to 12 made, the new face less the saved one, sampled at
## the particle. The copy is element by element, one face per work unit,
## the twin of a dispatch over faces that share no writes (exact S1): a
## PackedInt32Array assigned whole would alias, and u_old would follow
## every later write to u. A copied word fits its word, so no store here
## needs the guard of B1.


static func run(s: LiquidState) -> void:
	## Copies u into u_old and v into v_old, face by face.
	assert(s.u_old.size() == s.u.size() and s.v_old.size() == s.v.size(), "LiqSaveVel: the saved arrays are not sized as the faces")
	for f in range(s.u.size()):
		s.u_old[f] = s.u[f]
	for f in range(s.v.size()):
		s.v_old[f] = s.v[f]
