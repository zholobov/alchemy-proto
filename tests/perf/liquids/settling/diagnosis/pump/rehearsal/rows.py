"""The rehearsal's rows as a table: rows.py <dir of the boundary logs> <dir of the record's logs>.
Reads the ROW line of every width box log (a var_to_str dictionary that
parses as JSON) and prints one line a box, the record's bare row beside it."""
import glob, json, os, sys

def rows_of(d):
    out = {}
    for path in sorted(glob.glob(os.path.join(d, "width__width_*.log"))):
        errors = 0
        for line in open(path, errors="replace"):
            if line.startswith("SCRIPT ERROR") or line.startswith("ERROR"):
                errors += 1
            if line.startswith("ROW "):
                try:
                    row = json.loads(line[4:])
                except ValueError:
                    # A row that is no JSON (the vessel's, a FORM_TICK row
                    # with packed arrays) is not a box's and is left out.
                    continue
                row["_errors"] = errors
                out[row["scene"]] = row
        for row in out.values():
            if row.get("_path") is None:
                row["_path"] = path
    return out

def width_of(scene):
    p = scene.split(":")
    return int(p[2]) if p[1] == "half" else int(p[1])

new = rows_of(sys.argv[1])
old = rows_of(sys.argv[2])
order = []
for w in (16, 33, 64, 90):
    for liquid in ("Water", "Oil", "Acid", "Mercury"):
        order.append("width:%d:%s" % (w, liquid))
for w in (16, 33, 64, 90):
    order.append("width:half:%d" % w)
print("| box | bare (the record): first sleep, columns reached | with the boundary: first sleep | at rest (held 20) | ticks run | fixed | wakes | books | columns reached | above SIZE_MAX_Q | largest q | spread q | live | live_rises | live_falls | error lines | end hash |")
print("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
for scene in order:
    r = new.get(scene)
    b = old.get(scene)
    bare = "-" if b is None else "%s, %d of %d" % (b["first_sleep"], b["m"]["top_reached"], width_of(scene))
    if r is None:
        print("| %s | %s | NOT RUN |" % (scene, bare))
        continue
    m = r["m"]
    print("| %s | %s | %d | %d | %d | %d | %d | %d | %d of %d | %d | %d | %d | %d | %s | %s | %d | %d |" % (
        scene, bare, r["first_sleep"], r["rest"], r["ticks_run"], r["fixed"], r["wakes"], r["books"],
        m["top_reached"], width_of(scene), m["above_max"], m["largest_q"], m["spread_q"], m["live"],
        r.get("live_rises", "-"), r.get("live_falls", "-"), r["_errors"], r["hash"]))
