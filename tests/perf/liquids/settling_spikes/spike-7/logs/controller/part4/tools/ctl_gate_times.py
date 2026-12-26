"""The drawn stillness and rest of named scenes in arm folders, by the judge's own measures.

usage: python3 -B ctl_gate_times.py <tools dir> <scene> name=dir [name=dir ...]
Prints, per arm: stop, the tick from which the picture is still (the last drawn change),
the judge's quiet tick, the CRSR line's rest and first_sleep, each also as ticks after the stop.
"""
import sys

tools = sys.argv[1]
scene = sys.argv[2]
sys.path.insert(0, tools)
import verdict  # noqa: E402

print("| arm | stop | picture still from | after stop | quiet from | rest | first asleep |")
print("| --- | --- | --- | --- | --- | --- | --- |")
for spec in sys.argv[3:]:
    name, d = spec.split("=", 1)
    scenes = verdict.parse_dir(d)
    sc = scenes.get(scene)
    if sc is None:
        print("| %s | scene not in %s |" % (name, d))
        continue
    stop = verdict.stop_of(sc)
    st = verdict.stillness(sc)
    tm = verdict.times(sc)
    print("| %s | %s | %s | %s | %s |" % (name, stop, st, tm, ""))
