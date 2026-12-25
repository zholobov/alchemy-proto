#!/usr/bin/env python3
"""Spike 7 part 3 (the controller's added item, a): the particles moving after the stop, by arm.
For each scene named: the stop, then the CRS line's count of particles with a velocity other than 0
("nonzero") at the stop and 4, 8, 12, 20, 32, 48, 64 ticks after it, the first tick from which it is 0
to the run's end ("motion 0 from", ticks after the stop), the drawn changes after the stop, and the live count.

usage: p3_moving.py <scene,scene,...> <arm>=<dir>[+<dir>...] ...
"""
import os
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import verdict as V

AT = (0, 4, 8, 12, 20, 32, 48, 64)


def main(argv):
    names = argv[1].split(',')
    arms = []
    for a in argv[2:]:
        name, _, dirs = a.partition('=')
        scenes = {}
        for d in dirs.split('+'):
            for n, sc in V.parse_dir(d).items():
                if '#' not in n and n not in scenes:
                    scenes[n] = sc
        arms.append((name, scenes))
    print('| scene | arm | stop | live at the end | moving at the stop and +' + ', +'.join(str(x) for x in AT[1:]) + ' | motion 0 from (+) | drawn-still from (+) | drawn changes after the stop |')
    print('| --- | --- | --- | --- | --- | --- | --- | --- |')
    for n in names:
        for name, scenes in arms:
            sc = scenes.get(n)
            if sc is None:
                print('| %s | %s | not run | | | | | |' % (n, name))
                continue
            stop = V.stop_of(sc)
            by = {t['t']: t['nonzero'] for t in sc.ticks}
            t = V.times(sc)
            st = V.stillness(sc)
            print('| %s | %s | %d | %d | %s | %s | %s | %d |' % (n, name, stop, sc.ticks[-1]['live'],
                  ' '.join(str(by.get(stop + x, '-')) for x in AT), 'never' if t['motion0'] is None else t['motion0'],
                  'never' if t['still'] is None else t['still'], st['changes_after_stop']))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
