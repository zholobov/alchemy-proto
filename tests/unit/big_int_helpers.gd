class_name BigIntHelpers
extends RefCounted
## An independent big-number model for the tests of the wide integer lines
## (exact arithmetic design 2026-10-20, 4.3 and D4; rulings R65 and R135 of
## 2026-11-12). Not a suite: no test_ prefix. A non-negative integer of
## any size is a PackedInt64Array of base-1_000_000 limbs, the lowest
## first, with no leading zero limb (0 is the empty array); the schoolbook
## product, the sum and the comparison below never form a value above
## 10^13, so nothing here can wrap, whatever GDScript's 64 bits do to the
## routine under test. floors_to answers, without dividing, whether a
## quotient is the floor of a product over a divisor: the question the
## tests put to FixedMath.mul_div_wide, CellWorld.thermal_mass_fine_of and
## the twin's SET_ENERGY partition where their operands pass 64 bits. The
## model shares no code and no method with them: decimal limbs and long
## multiplication here, binary halves and shift-and-add there.

const BASE := 1_000_000


static func of(n: int) -> PackedInt64Array:
	## The limbs of a non-negative int.
	assert(n >= 0, "BigIntHelpers.of: a negative value")
	var limbs := PackedInt64Array()
	var rest := n
	while rest > 0:
		limbs.append(rest % BASE)
		rest /= BASE
	return limbs


static func product(x: PackedInt64Array, y: PackedInt64Array) -> PackedInt64Array:
	## x * y by the schoolbook: each limb product is under 10^12 and a
	## column holds one of them, the limb already there and a carry, under
	## 10^13.
	var limbs := PackedInt64Array()
	limbs.resize(x.size() + y.size())
	for i in range(x.size()):
		var carry := 0
		for j in range(y.size()):
			var column := limbs[i + j] + x[i] * y[j] + carry
			limbs[i + j] = column % BASE
			carry = column / BASE
		limbs[i + y.size()] += carry
	return _trimmed(limbs)


static func sum(x: PackedInt64Array, y: PackedInt64Array) -> PackedInt64Array:
	## x + y, limb by limb with the carry.
	var limbs := PackedInt64Array()
	var carry := 0
	for i in range(maxi(x.size(), y.size())):
		var column := carry
		if i < x.size():
			column += x[i]
		if i < y.size():
			column += y[i]
		limbs.append(column % BASE)
		carry = column / BASE
	if carry > 0:
		limbs.append(carry)
	return limbs


static func compare(x: PackedInt64Array, y: PackedInt64Array) -> int:
	## -1, 0 or 1 as x is under, at or above y: the longer of two trimmed
	## numbers is the larger, else the highest limb that differs decides.
	if x.size() != y.size():
		return -1 if x.size() < y.size() else 1
	for i in range(x.size() - 1, -1, -1):
		if x[i] != y[i]:
			return -1 if x[i] < y[i] else 1
	return 0


static func floors_to(factors: Array[int], divisor: int, quotient: int) -> bool:
	## Whether quotient is floor(the product of the factors / divisor), for
	## non-negative factors and quotient and a positive divisor: quotient *
	## divisor <= the product < quotient * divisor + divisor, two
	## comparisons of big numbers and no division.
	if divisor <= 0 or quotient < 0:
		return false
	var whole := of(1)
	for factor in factors:
		if factor < 0:
			return false
		whole = product(whole, of(factor))
	var low := product(of(quotient), of(divisor))
	return compare(low, whole) <= 0 and compare(whole, sum(low, of(divisor))) < 0


static func _trimmed(limbs: PackedInt64Array) -> PackedInt64Array:
	## The limbs without their leading zeros.
	var size := limbs.size()
	while size > 0 and limbs[size - 1] == 0:
		size -= 1
	return limbs.slice(0, size)
