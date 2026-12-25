#!/usr/bin/env python3
"""Spike 7 part 3: write the job lines of the part's queue, in the order of their use, to a file
(tools/p3_setq.sh puts them in the queue the workers of tools/p3_worker.sh read).

usage: p3_queue.py <out file>

The arms (fifth build of the queue, 01:54: uplight fails the wells, LU is the candidate again and takes the long jobs; the lines in the order of their
need, the essentials first, and without the jobs there is no time for; the first build ran
LS = FX with loudsink, the change as first built, which was then narrowed to loudfall):
  LT = FX with loudfall (1c's change); LU = LT with lone and loudway; LTL = LT with lone;
  LUR = LU with ride (the small jobs only).
A second sample (inputs a tick later) goes to <arm>s, a run with the tick boundary to <arm>b.
The reference's runs that parts 1 and 2 did not make go to this part's own folders
(FXcs, R0cs for a second sample; R0bb, FXbb with the boundary; FXz, R0z: the hash check
after the last change, every switch of parts 2 and 3 off)."""
import sys

S7 = '/Users/zholobov/src/gd-alchemy-proto/tests/perf/liquids/settling_spikes/spike-7'
WT = '/private/tmp/claude-501/s/920716249564/scratchpad/spike5'
FX = 'flat,change,both,paceup,paydue,loudx'
F9 = 'flat,change,both,paceup,paydue'
S = {'LT': FX + ',loudfall', 'LTL': FX + ',loudfall,lone', 'LU': FX + ',loudfall,lone,loudway', 'LUR': FX + ',loudfall,lone,loudway,ride', 'LUU': FX + ',loudfall,lone,loudway,uplight', 'LUUR': FX + ',loudfall,lone,loudway,uplight,ride',
     'FXc': FX, 'R0c': '-', 'F9c': F9, 'FXz': FX, 'R0z': '-', 'R0b': '-', 'FXb': FX, 'R0': '-', 'F9': F9, 'FX': FX}
P = 'JOBS=1 RUN96_JOBS=1 CAP=2700 timeout 2800 tools/compare_arm.sh'
BARE_RING = 'b:rise:Oil b:rise:Oil@17 b:sinkrow:Mercury'
BARE_REST = 'b:dam:Oil b:dam:Water b:column b:dam:Acid b:dam:Mercury b:sink:Mercury b:fall:Mercury b:riserow:Oil b:rise:Acid'
W_RING = 'w:three w:pour2:Oil:Water w:second:Mercury'


def job(arm, jobs, shift=0, count=False, boundary=False, name=None):
    n = name or (arm + ('s' if shift == 1 else ('s%d' % shift if shift else '')) + ('b' if boundary else ''))
    env = ('SPK_SHIFT=%d ' % shift if shift else '') + ('SPK_BOUNDARY=1 ' if boundary else '') + ('SPK_COUNT=1 ' if count else '')
    return '%s%s %s "%s" %s' % (env, P, n, S[arm], jobs)


def fam(a):
    return [job(a, 'family', count=True), job(a, 'family', shift=1, count=True)]


def pours2(a):
    return [job(a, 'pours2@pour2:mw', count=True), job(a, 'pours2@pour2:wm', count=True),
            job(a, 'pours2@pour2:mw', shift=1, count=True), job(a, 'pours2@pour2:wm', shift=1, count=True)]


def pours(a):
    return [job(a, 'pours@pour:Mercury'), job(a, 'pours@pour:Water'), job(a, 'pours@pour:Mercury', shift=1), job(a, 'pours@pour:Water', shift=1)]


def small(a):
    return [job(a, 'order'), job(a, 'order', shift=1), job(a, BARE_RING, boundary=True), job(a, W_RING), job(a, W_RING, shift=1), job(a, 'pockets'),
            'timeout 900 tools/p3_fixtures.sh %s "%s" boundary' % (a, S[a])]


def cost(a):
    return 'timeout 3400 ../spike-5/tools/cost_arm.sh %s %s/logs/%scost %s/../spike-5/tools "%s" %s' % (WT, S7, a, S7, S[a], a)


q = []
q += pours2('LU')
q += [job('FXz', 'family@a5 family@fill:9/16 family@gen:2:11:13:4 pours@pour:Water'), job('R0z', 'family@a5 family@gen:2:11:13:4')]
q += [job('LU', 'order'), job('LU', 'order', shift=1), job('LU', BARE_RING, boundary=True), job('LU', 'pockets'), job('LU', W_RING), job('LU', W_RING, shift=1)]
q += [job('FXz', 'pours2@pour2:mw'), job('R0z', 'pours2@pour2:mw')]
q += [cost('LU')]
q += pours('LU')
q += [job('FXc', 'order', shift=1), job('R0c', 'order', shift=1), job('FXc', W_RING, shift=1), job('R0c', 'w:pour2:Oil:Water w:second:Mercury', shift=1),
      job('R0b', 'b:sinkrow:Mercury', boundary=True, name='R0bb'), job('FXb', 'b:sinkrow:Mercury', boundary=True, name='FXbb')]
q += [job('LUR', 'pockets'), job('LUR', BARE_RING, boundary=True), 'timeout 900 tools/p3_fixtures.sh LUR "%s" boundary' % S['LUR']]
q += [job('FXc', 'pours@pour:Mercury', shift=1), job('FXc', 'pours@pour:Water', shift=1)]
q += pours2('LT')
q += [job('LTL', BARE_RING, boundary=True)] + small('LT')
q += [job('LU', BARE_REST, boundary=True), job('R0b', BARE_REST, boundary=True, name='R0bb'), job('FXb', BARE_REST, boundary=True, name='FXbb'),
      job('LU', 'g:poured g:fill'), job('LU', 'g:wash g:laid'), job('LU', 'g:poured g:fill', shift=1), job('LU', 'g:wash g:laid', shift=1),
      job('LU', 'rows outside heap flips'), job('LU', 'w:second:Water w:idle'), job('LU', 'game'), job('LU', 'odd'), job('LU', 'deep'),
      job('FXc', 'g:poured g:fill g:wash g:laid', shift=1)]
q += fam('LTL') + [job('LTL', 'order'), job('LTL', 'order', shift=1), job('LTL', 'pockets')]
taken = set(l.split(': ', 1)[1].strip() for l in open(S7 + '/logs/P3_lists/queue.txt.taken') if ': ' in l)
keep = [l for l in q if l not in taken]
open(sys.argv[1], 'w').write('\n'.join(keep) + '\n')
print('%d lines (%d of the build already taken)' % (len(keep), len(q) - len(keep)))
