#!/usr/bin/env python3
"""Task 8 (from Task 7's model, with S17 added): an independent model of one
pair's passes (design 6.3 to 6.8: S6, S7, S8, S10 to S15, S17, N5), written from the design's text. Every candidate is
valued by forming the pair's potential whole before and after and taking the
difference (Python ints do not wrap), never by the change formulas the twin
uses. It counts the valuations as the twin's builders are documented to
(deduplicated, the plan's decision 2). For checking hand figures only."""
import copy
F = 1 << 20
PACE, MINQ, CAP = 157_286, 1024, 32

def tdiv(a, b):
    q = abs(a) // abs(b)
    return q if (a >= 0) == (b > 0) else -q

class P:
    def __init__(s, idx, cell, amount, rho, key, visc, out=False):
        s.idx, s.cell, s.amount, s.rho, s.key, s.visc, s.out = idx, cell, amount, rho, key, visc, out
    def __repr__(s): return f"p{s.idx}({s.key} {s.amount} @{'ab'[s.cell]})"

class Pair:
    def __init__(s, ps, vertical, w=(0, 0), loud=False):
        s.ps, s.vertical, s.w, s.loud = ps, vertical, w, loud
        s.hh = F if vertical else 0
        s.rho = sorted({p.rho for p in ps if p.amount > 0}, reverse=True)
        s.paced = set()
    def mem(s, c): return sorted([p for p in s.ps if p.cell == c and p.amount > 0], key=lambda p: p.idx)
    def fill(s, c, ps=None): return sum(p.amount for p in (ps or s.ps) if p.cell == c)
    def pot(s, ps):
        comp = 0
        for c in (0, 1):
            e = max(0, s.fill(c, ps) - F); comp += e * e + e * s.w[c]
        grav = 0
        for c, hh in ((0, s.hh), (1, 0)):
            below = 0
            for r in s.rho:
                sk = sum(p.amount for p in ps if p.cell == c and p.rho == r)
                grav += r * sk * (2 * hh + 2 * below + sk); below += sk
        return comp, grav
    def val(s, fn, gravity=True):
        before = s.pot(s.ps); q = copy.deepcopy(s.ps); fn({p.idx: p for p in q}); after = s.pot(q)
        return after[0] - before[0], (after[1] - before[1]) if gravity else 0
    def slope(s, c, rho):
        hh = s.hh if c == 0 else 0
        below = sum(p.amount for p in s.ps if p.cell == c and p.rho > rho)
        sk = sum(p.amount for p in s.ps if p.cell == c and p.rho == rho)
        lift = sum(p.rho * p.amount for p in s.ps if p.cell == c and p.rho < rho)
        return rho * (2 * hh + 2 * below + 2 * sk) + 2 * lift
    def guard(s):
        live = [p for p in s.ps if p.amount > 0]
        x = max(p.amount for p in live); f = max(s.fill(0), s.fill(1))
        return (((s.rho[0] * x) >> 20) + 1) * (F + f + x) < (1 << 40)
    def optimum(s, rho, gravity):
        A, B = s.fill(0) - F, s.fill(1) - F
        lo, hi = A, -B
        if A + B > 0:
            lo = hi = max(-B, min(A, tdiv(2 * (A - B) + s.w[0] - s.w[1], 4)))
        tg = tdiv(s.slope(0, rho) - s.slope(1, rho), 4 * rho) if gravity else 0
        return max(lo, min(hi, tg))

def paced_amount(t, v):
    v = max(1, v)
    if v <= PACE: return t
    m = max(1, abs(t) * PACE // v)
    return m if t > 0 else -m

class Best:
    def __init__(s): s.kind, s.v, s.what, s.valued, s.by = 'NONE', (0, 0), None, 0, {}
    def count(s, kind): s.valued += 1; s.by[kind] = s.by.get(kind, 0) + 1
    def offer(s, kind, v, what):
        if v < s.v: s.kind, s.v, s.what = kind, v, what; return True
        return False

def moves(pr, best, gravity, plain=False):
    relief = pr.loud or not gravity
    for c, kind in ((0, 'MOVE_AB'), (1, 'MOVE_BA')):
        seen = set()
        for p in pr.mem(c):
            if p.out: continue
            fig = (p.rho, p.amount)
            if not plain:
                if fig in seen: continue
                seen.add(fig)
            best.count('move')
            def fn(q, i=p.idx): q[i].cell = 1 - q[i].cell
            v = pr.val(fn, gravity)
            if relief and v[0] >= 0: continue
            best.offer(kind, v, (p.idx,))

def swaps(pr, best, gravity, plain=False):
    relief = pr.loud or not gravity
    alone = pr.vertical and len(pr.rho) > 1
    seen_a = set()
    for i in pr.mem(0):
        if i.out: continue
        fi = (i.rho, i.amount)
        if not plain and not alone:
            if fi in seen_a: continue
            seen_a.add(fi)
        seen_b = set()
        for j in pr.mem(1):
            if j.out or j.rho == i.rho: continue
            fj = (j.rho, j.amount)
            if not plain:
                if fj in seen_b: continue
                seen_b.add(fj)
            best.count('swap')
            def fn(q, a=i.idx, b=j.idx): q[a].cell, q[b].cell = 1, 0
            v = pr.val(fn, gravity)
            if relief and v[0] >= 0: continue
            best.offer('SWAP', v, (i.idx, j.idx))

def exchanges(pr, best, gravity, plain=False, tally=None):
    if pr.loud or len(pr.rho) < 2 or not gravity: return
    for side in (0, 1):
        alone = side == 0 and pr.vertical and len(pr.rho) > 1
        seen = set()
        for i in pr.mem(side):
            if i.out: continue
            fig = (i.rho, i.amount)
            if not plain and not alone:
                if fig in seen: continue
                seen.add(fig)
            for kc in pr.rho:
                if kc == i.rho: continue
                grp, reached, before = [], 0, 0
                for j in pr.mem(1 - side):
                    if j.out or j.rho != kc: continue
                    before = reached; reached += j.amount; grp.append(j.idx)
                    if reached >= i.amount: break
                if not grp: continue
                tries = []
                if reached > i.amount and len(grp) > 1: tries.append(grp[:-1])
                tries.append(grp)
                for g in tries:
                    best.count('exchange')
                    def fn(q, a=i.idx, g=tuple(g)):
                        q[a].cell = 1 - q[a].cell
                        for x in g: q[x].cell = 1 - q[x].cell
                    best.offer('EXCHANGE', pr.val(fn, True), (i.idx, side, pr.rho.index(kc), len(g)))
                if reached > i.amount and CHANGE_ON:
                    change(pr, best, side, i, kc, grp, before, tally)

CHANGE_ON = True
class Tally:
    def __init__(s): s.no_receiver = 0; s.searched_none = 0

def change(pr, best, side, i, kc, grp, before, tally):
    """S17, from the design's 6.8: after the tries of (i, kc), when the walk's sum passes a_i at j_m."""
    if best.v[0] != 0: return
    q = {p.idx: p for p in pr.ps}
    jm = q[grp[-1]]; need = i.amount - before
    assert 0 < need < jm.amount
    recv = None
    for p in [p for p in pr.mem(side) if p.idx != i.idx and not p.out] + [q[x] for x in grp[:-1]]:
        if p.key == jm.key and p.amount + need <= F and (recv is None or p.amount < recv.amount): recv = p
    # value by the whole potential: with no receiver a phantom of j_m's class holds the remainder
    before_pot = pr.pot(pr.ps); cp = copy.deepcopy(pr.ps); qq = {p.idx: p for p in cp}
    qq[i.idx].cell = 1 - qq[i.idx].cell
    for x in grp[:-1]: qq[x].cell = 1 - qq[x].cell
    qq[jm.idx].amount -= need
    if recv is not None: qq[recv.idx].amount += need
    else: cp.append(P(10_000, i.cell, need, jm.rho, jm.key, jm.visc))
    after_pot = pr.pot(cp)
    v = (after_pot[0] - before_pot[0], after_pot[1] - before_pot[1])
    assert v[0] == 0, v
    if recv is None:
        if tally is not None:
            tally.searched_none += 1
            if v < best.v: tally.no_receiver += 1
        if SHOW_CHANGES: print(f"      change i=p{i.idx} dir={side} kc={pr.rho.index(kc)} m-1={len(grp) - 1} jm=p{jm.idx} need={need}: NO RECEIVER (would be {v[1]}, best {best.v})")
        return
    best.count('change')
    took = best.offer('CHANGE', v, (i.idx, side, pr.rho.index(kc), len(grp) - 1, jm.idx, recv.idx, need))
    if SHOW_CHANGES: print(f"      change i=p{i.idx} dir={side} kc={pr.rho.index(kc)} m-1={len(grp) - 1} jm=p{jm.idx} recv=p{recv.idx} need={need} dgrav={v[1]} {'STANDS' if took else 'no'}")
SHOW_CHANGES = False

def read(pr, cell, key):
    giver = receiver = None; least = F + 1
    for p in pr.mem(cell):
        if p.out or p.key != key: continue
        if giver is None or p.amount > giver.amount: giver = p
        if p.amount < F and (receiver is None or p.amount < receiver.amount): receiver = p
        least = min(least, p.amount)
    return giver, receiver, least

def shares(pr, best, gravity):
    relief = pr.loud or not gravity
    seen = set()
    for first in pr.mem(0):
        k = first.key
        if k in seen: continue
        seen.add(k)
        if k in pr.paced: continue
        ga, ra, ma = read(pr, 0, k); gb, rb, mb = read(pr, 1, k)
        if ga is None or gb is None: continue
        thi = min(ga.amount, F - rb.amount) if rb else 0
        tlo = -min(gb.amount, F - ra.amount) if ra else 0
        if thi == 0 and tlo == 0: continue
        ts = pr.optimum(first.rho, gravity)
        if relief: ma = mb = F + 1
        if (ts > 0 and ts >= ma) or (ts < 0 and -ts >= mb): continue
        t = max(tlo, min(thi, ts))
        if abs(t) < MINQ: continue
        t = paced_amount(t, first.visc)
        g, r = (ga, rb) if t > 0 else (gb, ra)
        best.count('share')
        def fn(q, gi=g.idx, ri=r.idx, d=abs(t)): q[gi].amount -= d; q[ri].amount += d
        v = pr.val(fn, gravity)
        if relief and v[0] >= 0: continue
        best.offer('SHARE', v, (g.idx, r.idx, abs(t)))

def xshares(pr, best, gravity, gate=True):
    if pr.loud or not gravity or len(pr.rho) < 2: return
    if gate and best.v[0] != 0: return
    seen1 = set()
    for f1 in pr.mem(0):
        k1 = f1.key
        if k1 in seen1: continue
        seen1.add(k1)
        if k1 in pr.paced: continue
        g1, _, _ = read(pr, 0, k1); gb1, r1, _ = read(pr, 1, k1)
        if g1 is None or gb1 is None: continue
        seen2 = set()
        for f2 in pr.mem(1):
            k2 = f2.key
            if k2 in seen2: continue
            seen2.add(k2)
            if k2 in pr.paced: continue
            g2, _, _ = read(pr, 1, k2); ga2, r2, _ = read(pr, 0, k2)
            if g2 is None or ga2 is None or g1.rho == g2.rho: continue
            # receivers: the smallest of the key, whatever its room (S15); _read's is the smallest under the ceiling
            s1 = min([p for p in pr.mem(1) if not p.out and p.key == k1], key=lambda p: (p.amount, p.idx))
            s2 = min([p for p in pr.mem(0) if not p.out and p.key == k2], key=lambda p: (p.amount, p.idx))
            tmax = min(g1.amount, g2.amount, F - s1.amount, F - s2.amount)
            if tmax < max(2, MINQ): continue
            def mk(t):
                def fn(q, t=t): q[g1.idx].amount -= t; q[s1.idx].amount += t; q[g2.idx].amount -= t; q[s2.idx].amount += t
                return fn
            e1 = pr.val(mk(1))[1]; e2 = pr.val(mk(2))[1]
            h = (e2 - 2 * e1) // 2; g = e1 - h
            assert (e2 - 2 * e1) % 2 == 0 and h == 2 * abs(g1.rho - g2.rho)
            gc = (pr.slope(1, g1.rho) - pr.slope(0, g1.rho)) - (pr.slope(1, g2.rho) - pr.slope(0, g2.rho))
            assert g == gc, (g, gc)
            if g >= 0: continue
            t = min(tmax, (-g) // (2 * h))
            if t < MINQ: continue
            t = paced_amount(t, max(g1.visc, g2.visc))
            best.count('xshare')
            v = pr.val(mk(t))
            assert v[0] == 0 and v[1] == t * (g + h * t)
            best.offer('XSHARE', v, (g1.idx, s1.idx, g2.idx, s2.idx, t, ('g', g, 'h', h, 'tmax', tmax, 'q', (-g) // (2 * h))))

def choose(pr, plain=False, with_x=True, gate=True, tally=None):
    gravity = pr.guard(); best = Best()
    moves(pr, best, gravity, plain); swaps(pr, best, gravity, plain); exchanges(pr, best, gravity, plain, tally)
    shares(pr, best, gravity)
    if with_x: xshares(pr, best, gravity, gate)
    return best, gravity

def apply(pr, best):
    q = {p.idx: p for p in pr.ps}; w = best.what
    if best.kind in ('MOVE_AB', 'MOVE_BA'): q[w[0]].cell = 1 - q[w[0]].cell
    elif best.kind == 'SWAP': q[w[0]].cell, q[w[1]].cell = 1, 0
    elif best.kind == 'EXCHANGE':
        i, side, kc, m = w
        grp = [p for p in pr.mem(1 - side) if not p.out and p.rho == pr.rho[kc]][:m]
        q[i].cell = 1 - q[i].cell
        for p in grp: p.cell = 1 - p.cell
    elif best.kind == 'CHANGE':
        i, side, kc, m, jm, recv, need = w
        grp = [p for p in pr.mem(1 - side) if not p.out and p.rho == pr.rho[kc]][:m + 1]
        assert grp[m].idx == jm
        q[i].cell = 1 - q[i].cell
        for p in grp[:m]: p.cell = 1 - p.cell
        assert q[recv].cell == side and q[jm].cell == 1 - side
        q[jm].amount -= need; q[recv].amount += need
        assert q[jm].amount > 0 and q[recv].amount <= F
    elif best.kind == 'SHARE':
        q[w[0]].amount -= w[2]; q[w[1]].amount += w[2]
        if max(1, q[w[0]].visc) > PACE: pr.paced.add(q[w[0]].key)
    elif best.kind == 'XSHARE':
        g1, r1, g2, r2, t, _ = w
        q[g1].amount -= t; q[r1].amount += t; q[g2].amount -= t; q[r2].amount += t
        if max(1, q[g1].visc, q[g2].visc) > PACE: pr.paced.add(q[g1].key); pr.paced.add(q[g2].key)

def run(pr, plain=False, with_x=True, gate=True, show=True, name="", tally=None):
    log = []; total = 0
    for n in range(CAP):
        best, gravity = choose(pr, plain, with_x, gate, tally)
        total += best.valued
        row = (best.kind, best.what, best.v, best.valued, dict(best.by), 'open' if gravity else 'closed')
        log.append(row)
        if show: print(f"  {name} pass {n + 1}: {row}")
        if best.kind == 'NONE': break
        apply(pr, best)
    if show:
        print(f"  {name} after: amounts {[p.amount for p in pr.ps]} cells {[p.cell for p in pr.ps]} fills {pr.fill(0)} {pr.fill(1)} paced {sorted(pr.paced)} valued in all {total}")
    return log

SUB = {'m': (221_184, 157_286), 'w': (16_384, 314_572), 's': (40_960, 0), 'steam': (9, 0), 'ash': (8192, 0),
       'oil': (13_107, 734_003), 'gravel': (36_044, 0), 'rw': (16_384, 314_572), 'heavy': (1_048_575, 157_286)}
def lay(rows_a, rows_b):
    """rows: (substance, amounts[, key suffix[, out]])"""
    ps = []; i = 0
    for cell, rows in ((0, rows_a), (1, rows_b)):
        for row in rows:
            sub, amts = row[0], row[1]
            key = sub + (row[2] if len(row) > 2 else '')
            out = row[3] if len(row) > 3 else False
            for a in amts:
                ps.append(P(i, cell, a, SUB[sub][0], key, SUB[sub][1], out)); i += 1
    return ps
