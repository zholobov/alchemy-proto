#!/usr/bin/env python3
"""Spike 7: verdict.py's per-scene verdicts (its --json) counted by set.
usage: by_set.py <verdict json>"""
import json, sys
js = json.load(open(sys.argv[1]))
FAMILY = ('fill:', 'a1', 'a3', 'a5', 'a6', 'a7', 'a8', 'gen:')
def setof(n):
    if n == 'a1w' or n.startswith(('lay:', 't3:', 'thin:')):
        return 'outside'
    if n.startswith(FAMILY):
        return 'family'
    return {'b': 'bare twins (E)', 'w': 'sandbox (E)', 'g': '96x72 game'}.get(n.split(':')[0], n.split(':')[0])
sets = {}
for n, d in js.items():
    if n == '_vals':
        continue
    for L in 'ABCD':
        if L in d:
            c = sets.setdefault(setof(n), {}).setdefault(L, {})
            c[d[L][0]] = c.get(d[L][0], 0) + 1
print('| set | A | B | C | D |')
print('| --- | --- | --- | --- | --- |')
for s, v in sorted(sets.items()):
    print('| %s | %s |' % (s, ' | '.join(', '.join('%s %d' % kv for kv in sorted(v.get(L, {}).items())) or '-' for L in 'ABCD')))
