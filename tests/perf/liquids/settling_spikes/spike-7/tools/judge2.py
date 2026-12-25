#!/usr/bin/env python3
"""Spike 7 part 3: the fixed two-sample judging rule (brief-3.md, "The judging rule"), from the logs alone.

usage: judge2.py <ref name>=<logs dir>[,<logs dir of the second sample>] <cand name>=<logs dir>[,<second sample>]
                 [--only <scene prefix,...>] [--quiet]
       (a sample may be several directories joined by "+": the first that holds a scene gives it)
       judge2.py --fixtures <ref name>=<fixtures file> <cand name>=<fixtures file>

The rule, as applied here (every measure is tools/verdict.py's own function):
  A time (verdict.times: drawn sorted, still [both drawn]; sorted, rest, motion0 [not drawn], in ticks from the stop,
  "never" read as later than any tick): the candidate is LATER when its sooner sample is more than 10 ticks after the
  reference's later sample, SOONER when its later sample is more than 10 ticks before the reference's sooner sample,
  else the same. With one sample an arm that is verdict.py's own rule (more than 10 ticks).
  The end state (verdict.judge_a) and the stillness (verdict.judge_b): the candidate is WORSE when verdict.py's rule
  calls it "worse" in every pairing of a reference sample with a candidate sample (four with two samples an arm),
  BETTER likewise; "worse in q" / "better in q" when every pairing reads worse (better) and at least one of them only
  in q (amounts, not drawn).
  The totals of the set are given a sample, never averaged: scenes, stranded drawn cells (and the scenes that hold
  them), cells that hold liquid and are not drawn (count, q), live particles, scene-ticks with a denser liquid drawn
  over a lighter one.
A scene one arm lacks a sample of is judged on the samples there are and marked.

--fixtures: the laid states of tools/spk_fixtures2.gd (one sample an arm, judged with the tick boundary): at rest,
sorted from and drawn-still from are times (more than 10 ticks); a fixture is worse when it is wrong in the candidate
and not in the reference (tools/fixtures2.py's "wrong"), or its drawn flicker or late churn is greater; better likewise.
"""
import os
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import verdict as V

LATER = V.LATER
INF = 10 ** 6
TIME_KEYS = (('drawn sorted', True), ('still', True), ('sorted', False), ('rest', False), ('motion0', False))


def tval(v):
    return INF if v is None else v


def tfmt(v):
    return 'never' if v is None else str(v)


def judge_time(ref, cand):
    """ref, cand: lists of a time's values a sample (None = never). Returns 'later', 'sooner' or ''."""
    r = [tval(v) for v in ref]
    c = [tval(v) for v in cand]
    if min(c) > max(r) + LATER:
        return 'later'
    if max(c) < min(r) - LATER:
        return 'sooner'
    return ''


def all_pairs(ref, cand, fn):
    return [fn(a, b) for a in ref for b in cand]


def fold(verdicts):
    vs = [v[0] for v in verdicts]
    if all(v == 'worse' for v in vs):
        return 'worse'
    if all(v == 'better' for v in vs):
        return 'better'
    if all(v in ('worse', 'worse in q') for v in vs):
        return 'worse in q'
    if all(v in ('better', 'better in q') for v in vs):
        return 'better in q'
    return ''


def why(verdicts, word):
    v = verdicts[0]
    items = (v[1] + v[3]) if word.startswith('worse') else (v[2] + v[4])
    return '; '.join(items)


def totals(name, scenes, names):
    n = st = st_sc = und = und_q = live = od = 0
    for nm in names:
        sc = scenes.get(nm)
        if sc is None or not sc.ticks:
            continue
        n += 1
        e = V.end_state(sc)
        st += e['stranded']
        st_sc += 1 if e['stranded'] else 0
        g = sc.ticks[-1]['g']
        u = [fl for i, (fl, cnt) in sc.end_cells.items() if g[i] == 0]
        und += len(u)
        und_q += sum(u)
        live += sc.ticks[-1]['live']
        od += sum(1 for t in sc.ticks if V.order_faults(sc, t['g']) > 0)
    return '| %s | %d | %d | %d | %d | %d | %d | %d |' % (name, n, st, st_sc, und, und_q, live, od)


def parse_sample(dirs):
    """A sample's scenes from every directory joined by "+": the first that holds a scene wins."""
    out = {}
    for d in dirs.split('+'):
        for n, sc in V.parse_dir(d).items():
            if '#' not in n and n not in out:
                out[n] = sc
    return out


def main_scenes(argv):
    arms = []
    only = None
    quiet = False
    i = 1
    while i < len(argv):
        if argv[i] == '--only':
            only = argv[i + 1].split(',')
            i += 2
        elif argv[i] == '--quiet':
            quiet = True
            i += 1
        else:
            name, _, dirs = argv[i].partition('=')
            arms.append((name, [d for d in dirs.split(',') if d]))
            i += 1
    if len(arms) != 2:
        print(__doc__)
        return 2
    (rn, rd), (cn, cd) = arms
    R = [parse_sample(d) for d in rd]
    C = [parse_sample(d) for d in cd]
    names = [n for n in R[0] if '#' not in n and n in C[0]
             and (only is None or any((n == p[:-1]) if p.endswith('$') else n.startswith(p) for p in only))]
    print('# judge2: %s (the candidate; samples %s) against %s (the reference; samples %s): %d scenes in both first samples' % (
        cn, ', '.join(d.replace('logs/', '') for d in cd), rn, ', '.join(d.replace('logs/', '') for d in rd), len(names)))
    counts = {}
    rows = []
    short = []
    for n in names:
        rs = [a[n] for a in R if n in a]
        cs = [a[n] for a in C if n in a]
        if len(rs) < len(R) or len(cs) < len(C):
            short.append('%s (%d of %d reference samples, %d of %d candidate samples)' % (n, len(rs), len(R), len(cs), len(C)))
        rt = [V.times(s) for s in rs]
        ct = [V.times(s) for s in cs]
        for key, vis in TIME_KEYS:
            if any(t[key] == 'n/a' for t in rt + ct):
                continue
            w = judge_time([t[key] for t in rt], [t[key] for t in ct])
            if w:
                tag = '%s%s' % (w, '' if vis else ' (not drawn)')
                counts.setdefault(tag, set()).add(n)
                rows.append((n, tag, '%s: %s %s for %s %s' % (key, cn, '/'.join(tfmt(t[key]) for t in ct), rn, '/'.join(tfmt(t[key]) for t in rt))))
        va = all_pairs(rs, cs, lambda a, b: V.judge_a(V.end_state(a), V.end_state(b)))
        w = fold(va)
        if w:
            tag = 'end state ' + w
            counts.setdefault(tag, set()).add(n)
            rows.append((n, tag, why(va, w)))
        vb = all_pairs(rs, cs, lambda a, b: V.judge_b(V.stillness(a), V.stillness(b)))
        w = fold(vb)
        if w:
            tag = 'stillness ' + w
            counts.setdefault(tag, set()).add(n)
            rows.append((n, tag, why(vb, w)))
    order = ['later', 'later (not drawn)', 'end state worse', 'end state worse in q', 'stillness worse',
             'sooner', 'sooner (not drawn)', 'end state better', 'end state better in q', 'stillness better']
    print('\n## the counts (scenes)\n')
    for k in order:
        print('- %s: %d%s' % (k, len(counts.get(k, ())), '' if not counts.get(k) or quiet else ' (' + ', '.join(sorted(counts[k])) + ')'))
    bad = set()
    for k in ('later', 'later (not drawn)', 'end state worse', 'end state worse in q', 'stillness worse'):
        bad |= counts.get(k, set())
    print('- later or worse on any measure: %d scenes; later or worse on a drawn measure: %d scenes' % (
        len(bad), len(counts.get('later', set()) | counts.get('end state worse', set()) | counts.get('stillness worse', set()))))
    if short:
        print('- judged on fewer samples: ' + '; '.join(short))
    if not quiet:
        print('\n## every finding\n')
        print('| scene | finding | the figures (a pairing\'s reasons for an end state or stillness) |')
        print('| --- | --- | --- |')
        for n, tag, text in rows:
            print('| %s | %s | %s |' % (n, tag, text))
    print('\n## the totals, a sample (never averaged)\n')
    print('| sample | scenes | stranded drawn cells | scenes holding them | cells holding liquid and not drawn | their q | live particles | scene-ticks with a denser liquid drawn over a lighter |')
    print('| --- | --- | --- | --- | --- | --- | --- | --- |')
    for d, a in list(zip(rd, R)) + list(zip(cd, C)):
        print(totals(d.replace('logs/', ''), a, names))
    return 0


def main_fixtures(argv):
    import fixtures2 as F
    (rn, _, rf), (cn, _, cf) = argv[2].partition('='), argv[3].partition('=')
    A, B = F.parse(rf), F.parse(cf)
    names = [n for n in A if n in B]
    print('# judge2 --fixtures: %s (the candidate) against %s (the reference): %d fixtures in both%s' % (
        cn, rn, len(names), '' if len(names) == len(A) == len(B) else ' (reference %d, candidate %d)' % (len(A), len(B))))
    rows = []
    counts = {}

    def t_of(d, key):
        if key == 'still':
            g = d.get('drawn')
            return None if g is None or 'still' not in g else g['still']
        v = d.get(key, -1)
        return None if v < 0 else v
    for n in names:
        a, b = A[n], B[n]
        for key, label, vis in (('rest', 'at rest', False), ('sorted', 'sorted from', False), ('still', 'drawn-still from', True)):
            if key == 'still' and (a.get('drawn') is None or b.get('drawn') is None):
                continue
            w = judge_time([t_of(a, key)], [t_of(b, key)])
            if w:
                tag = '%s%s' % (w, '' if vis else ' (not drawn)')
                counts.setdefault(tag, set()).add(n)
                rows.append((n, tag, '%s: %s %s for %s %s' % (label, cn, tfmt(t_of(b, key)), rn, tfmt(t_of(a, key)))))
        wa, wb = F.wrong(a), F.wrong(b)
        ga, gb = a.get('drawn') or {}, b.get('drawn') or {}
        worse, better = [], []
        if wb and not wa:
            worse.append('wrong at its end (unsorted %d q, over %d, holes %d, books %s, at rest %s)' % (
                b.get('unsorted', 0), b.get('over', 0), b.get('holes', 0), b.get('books', True), tfmt(t_of(b, 'rest'))))
        if wa and not wb:
            better.append('right at its end where the reference is wrong (unsorted %d q, over %d, holes %d, at rest %s)' % (
                a.get('unsorted', 0), a.get('over', 0), a.get('holes', 0), tfmt(t_of(a, 'rest'))))
        for k in ('flicker', 'churn_late'):
            if gb.get(k, 0) > ga.get(k, 0):
                worse.append('%s %d for %d' % (k, gb.get(k, 0), ga.get(k, 0)))
            elif gb.get(k, 0) < ga.get(k, 0):
                better.append('%s %d for %d' % (k, gb.get(k, 0), ga.get(k, 0)))
        if worse:
            counts.setdefault('worse', set()).add(n)
            rows.append((n, 'worse', '; '.join(worse)))
        elif better:
            counts.setdefault('better', set()).add(n)
            rows.append((n, 'better', '; '.join(better)))
    print('\n## the counts (fixtures)\n')
    for k in ('later', 'later (not drawn)', 'worse', 'sooner', 'sooner (not drawn)', 'better'):
        print('- %s: %d%s' % (k, len(counts.get(k, ())), '' if not counts.get(k) else ' (' + ', '.join(sorted(counts[k])) + ')'))
    print('- wrong at the end: %s %d, %s %d; never at rest: %s %d, %s %d' % (
        rn, sum(1 for n in names if F.wrong(A[n])), cn, sum(1 for n in names if F.wrong(B[n])),
        rn, sum(1 for n in names if A[n].get('rest', -1) < 0), cn, sum(1 for n in names if B[n].get('rest', -1) < 0)))
    print('\n## every finding\n')
    print('| fixture | finding | the figures |')
    print('| --- | --- | --- |')
    for n, tag, text in rows:
        print('| %s | %s | %s |' % (n, tag, text))
    return 0


if __name__ == '__main__':
    if len(sys.argv) >= 4 and sys.argv[1] == '--fixtures':
        sys.exit(main_fixtures(sys.argv))
    sys.exit(main_scenes(sys.argv))
