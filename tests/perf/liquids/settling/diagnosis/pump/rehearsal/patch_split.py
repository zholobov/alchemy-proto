"""Two mutants of the boundary's split, on copies of w2: a = the clause in
force off (only a particle above SIZE_MAX_Q divides), b = no division."""
import sys
root, which = sys.argv[1], sys.argv[2]
p = root + "/src/liquids/twin/stage_merge_split.gd"
t = open(p).read()
old = "		if amount > LiquidConstants.SIZE_MAX_Q or (amount > LiquidConstants.SPAWN_AMOUNT_Q and count + made < SPLIT_BELOW):\n"
assert t.count(old) == 1
if which == "a":
    new = "		if amount > LiquidConstants.SIZE_MAX_Q:\n"
else:
    new = "		if amount > 4 * FixedMath.FRAC_ONE:\n"
open(p, "w").write(t.replace(old, new))
print("patched", which)
