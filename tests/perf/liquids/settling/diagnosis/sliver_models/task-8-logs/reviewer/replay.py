#!/usr/bin/env python3
"""Task 8 reviewer: an independent replay of the implementer's sweep log.

Reads the PAIR / P / TAKE lines the twin printed (sweep_full.log.gz). For every
TAKE it applies the named candidate BY THE DESIGN'S TEXT (6.5 S7-S9, 6.6 S14,
6.7 S15, 6.8 S17), on particles this script keeps itself, and holds the value
the twin named, (dcomp, dgrav), to the pair's potential FORMED WHOLE (S6) from
the particles before and after. Nothing here uses a change formula.

For every exchange with change it re-derives, from the state alone:
  - the walk of class klass in the other cell, its m-th particle j_m, need;
  - the receiver by S17's rule (smallest of j_m's key with amount + need <=
    FRAC_ONE; the source cell's particles other than i first, then the m - 1
    that cross; ties to the first);
  - that both fills stand, j_m stays alive, and the receiver ends in the
    source cell.
It also enumerates EVERY exchange with change of the pass (the plain walk, no
deduplication) and checks that, when the twin took one, it is the first of the
least dgrav; and when the twin took another kind with dcomp 0, that no
exchange with change was strictly under it.
"""
import gzip, sys
F = 1 << 20
RHO = {8: 221_184, 4: 16_384, 2: 40_960}   # density_q >> 6: mercury, water, sand (the registry's)
NAMES = {0: 'NONE', 1: 'MOVE_AB', 2: 'MOVE_BA', 3: 'SWAP', 4: 'EXCHANGE', 5: 'SHARE', 6: 'XSHARE', 7: 'CHANGE'}

class P:
    __slots__ = ('idx', 'cell', 'sub', 'amount', 'salt')
    def __init__(s, idx, cell, sub, amount, salt): s.idx, s.cell, s.sub, s.amount, s.salt = idx, cell, sub, amount, salt
    @property
    def rho(s): return RHO[s.sub]
    @property
    def key(s): return (s.sub, s.salt)

def order(ps, c): return sorted([p for p in ps if p.cell == c and p.amount > 0], key=lambda p: p.idx)
def classes(ps): return sorted({p.rho for p in ps if p.amount > 0}, reverse=True)
def fill(ps, c): return sum(p.amount for p in ps if p.cell == c)

def potential(ps, vertical, cls=None):
    """S6, formed whole. p = 0 in the sweep's fixture, so w = 0."""
    cls = cls or classes(ps)
    comp = 0
    for c in (0, 1):
        e = max(0, fill(ps, c) - F); comp += e * e
    grav = 0
    for c in (0, 1):
        hh = F if (vertical and c == 0) else 0
        b = 0
        for r in cls:
            s = sum(p.amount for p in ps if p.cell == c and p.rho == r)
            grav += r * s * (2 * hh + 2 * b + s); b += s
    return comp, grav

def s17_all(ps, vertical):
    """Every exchange with change of the pass, in S7/S8/S17's order, plain walk.
    Returns (i, dir, klass, m_cross, j_m, receiver or None, need, dgrav)."""
    out = []
    cls = classes(ps)
    if len(cls) < 2: return out
    before_pot = potential(ps, vertical, cls)
    for side in (0, 1):
        for i in order(ps, side):
            for kc_index, kc in enumerate(cls):
                if kc == i.rho: continue
                walk, reached, before = [], 0, 0
                for j in order(ps, 1 - side):
                    if j.rho != kc: continue
                    before = reached; reached += j.amount; walk.append(j)
                    if reached >= i.amount: break
                if not walk or reached <= i.amount: continue
                jm = walk[-1]; need = i.amount - before
                assert 0 < need < jm.amount
                cands = [p for p in order(ps, side) if p.idx != i.idx] + walk[:-1]
                recv = None
                for p in cands:
                    if p.key == jm.key and p.amount + need <= F and (recv is None or p.amount < recv.amount): recv = p
                # the value by the whole potential: a_i of i's class one way, a_i of kc the other
                saved = [(p, p.cell, p.amount) for p in ps]
                i.cell = 1 - side
                for p in walk[:-1]: p.cell = side
                jm.amount -= need
                ghost = None
                if recv is not None: recv.amount += need
                else:
                    ghost = P(10**6, side, jm.sub, need, jm.salt); ps.append(ghost)
                after = potential(ps, vertical, cls)
                if ghost is not None: ps.remove(ghost)
                for p, c, a in saved: p.cell, p.amount = c, a
                assert after[0] == before_pot[0]
                out.append((i.idx, side, kc_index, len(walk) - 1, jm.idx, None if recv is None else recv.idx, need, after[1] - before_pot[1]))
    return out

def apply(ps, kind, f, vertical):
    """The candidate applied by the design's text. Returns a list of faults."""
    i, j, d, klass, m, giver, receiver, giver_back, receiver_back, amount = f
    q = {p.idx: p for p in ps}; faults = []
    cls = classes(ps)
    if kind in (1, 2):
        if q[i].cell != (0 if kind == 1 else 1): faults.append('move from the wrong cell')
        q[i].cell = 1 - q[i].cell
    elif kind == 3:
        if q[i].cell != 0 or q[j].cell != 1 or q[i].rho == q[j].rho: faults.append('swap premises')
        q[i].cell, q[j].cell = 1, 0
    elif kind in (4, 7):
        if q[i].cell != d: faults.append('single particle not on its side')
        group = [p for p in order(ps, 1 - d) if p.rho == cls[klass]]
        if kind == 7:
            if len(group) < m + 1 or group[m].idx != giver: faults.append('giver is not the walk\'s next particle')
            before = sum(p.amount for p in group[:m])
            if amount != q[i].amount - before: faults.append('need is not a_i less the first m - 1')
            if not (0 < amount < q[giver].amount): faults.append('need out of 1..amount[j_m]-1')
            if sum(p.amount for p in group[:m + 1]) <= q[i].amount: faults.append('the walk did not pass a_i at j_m')
            if m > 0 and sum(p.amount for p in group[:m]) >= q[i].amount: faults.append('the walk reached a_i before j_m')
            if q[receiver].key != q[giver].key: faults.append('receiver of another key')
        fa, fb = fill(ps, 0), fill(ps, 1)
        q[i].cell = 1 - d
        for p in group[:m]: p.cell = d
        if kind == 7:
            if q[giver].cell != 1 - d or q[receiver].cell != d: faults.append('giver/receiver side')
            q[giver].amount -= amount; q[receiver].amount += amount
            if q[giver].amount <= 0: faults.append('giver dead')
            if q[receiver].amount > F: faults.append('receiver over a cell')
            if (fill(ps, 0), fill(ps, 1)) != (fa, fb): faults.append('a fill did not stand')
    elif kind == 5:
        if q[giver].key != q[receiver].key or q[giver].cell == q[receiver].cell: faults.append('share premises')
        q[giver].amount -= amount; q[receiver].amount += amount
    elif kind == 6:
        q[giver].amount -= amount; q[receiver].amount += amount
        q[giver_back].amount -= amount; q[receiver_back].amount += amount
    return faults

def main(path, show_pair=None):
    op = gzip.open if path.endswith('.gz') else open
    pairs = passes = bad = 0; by = {}
    change_checked = change_first_least = 0; other_checked = 0; ties = 0
    capped = []; searched_none = 0
    ps = None; n = None; vertical = False; taken_in_pair = 0; dead = False
    for line in op(path, 'rt'):
        w = line.split()
        if not w: continue
        if w[0] == 'PAIR':
            n = int(w[1]); vertical = w[2] == 'V'; ps = []; pairs += 1; taken_in_pair = 0; dead = False
        elif w[0] == 'P':
            i, cell, sub, amount, salt = map(int, w[1:6]); ps.append(P(i, cell, sub, amount, salt))
        elif w[0] == 'TAKE' and not dead:
            v = list(map(int, w[1:])); kind = v[0]; named = (v[11], v[12]); passes += 1
            by[NAMES[kind]] = by.get(NAMES[kind], 0) + 1
            allc = s17_all(ps, vertical)
            searched_none += sum(1 for c in allc if c[5] is None)
            with_recv = [c for c in allc if c[5] is not None]
            least = min((c[7] for c in with_recv), default=None)
            if kind == 7:
                change_checked += 1
                first = next(c for c in with_recv if c[7] == least)
                mine = (first[0], first[1], first[2], first[3], first[4], first[5], first[6], first[7])
                twin = (v[1], v[3], v[4], v[5], v[6], v[7], v[10], v[12])
                if mine == twin: change_first_least += 1
                else:
                    bad += 1; print(f'BAD pair {n}: the twin\'s exchange with change {twin} is not the first of the least {mine}')
            elif named[0] == 0 and kind != 0:
                other_checked += 1
                if least is not None and least < named[1]:
                    bad += 1; print(f'BAD pair {n}: {NAMES[kind]} {named} taken though an exchange with change is worth {least}')
                elif least is not None and least == named[1]: ties += 1
            elif kind == 0:
                if least is not None and least < 0:
                    bad += 1; print(f'BAD pair {n}: NONE though an exchange with change is worth {least}')
            if kind == 0:
                continue
            before = potential(ps, vertical)
            cls_before = classes(ps)
            faults = apply(ps, kind, v[1:11], vertical)
            after = potential(ps, vertical, cls_before)
            diff = (after[0] - before[0], after[1] - before[1])
            taken_in_pair += 1
            if show_pair == n:
                print(f'  pair {n} take {taken_in_pair:2d} {NAMES[kind]:8s} named {named} whole {diff} fills {fill(ps,0)} {fill(ps,1)} ' +
                      ('i=%d dir=%d klass=%d m=%d giver=%d receiver=%d need=%d' % (v[1], v[3], v[4], v[5], v[6], v[7], v[10]) if kind == 7 else ''))
            if diff != named: faults.append(f'value named {named} but the potential formed whole changed by {diff}')
            if not diff < (0, 0): faults.append('not a strict descent')
            if classes(ps) != cls_before: faults.append('the classes changed in a pair (R184)')
            if faults:
                bad += 1; print(f'BAD pair {n} take {taken_in_pair} {NAMES[kind]}: {faults}'); dead = True
            if taken_in_pair == 32: capped.append(n)
    print(f'REPLAY pairs {pairs} passes {passes} by kind {by}')
    print(f'  exchanges with change taken {change_checked}, each the first of the least of all the pass\'s (plain walk) {change_first_least}')
    print(f'  other kinds taken at dcomp 0: {other_checked}, none with an exchange with change strictly under; exact ties with one {ties}')
    print(f'  searches that found no receiver (the literal count) {searched_none}')
    print(f'  pairs that took a candidate in all 32 passes {capped}')
    print(f'  bad {bad}')
    return bad

if __name__ == '__main__':
    sys.exit(1 if main(sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else None) else 0)
