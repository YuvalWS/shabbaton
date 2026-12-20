# Groups watches whose layout is identical, so the layout tests need run on one of each.
# Usage: python3 device_groups.py [--exact] device [device ...]
#   -> one line per group: the representative first, then the others. The first device given leads the first group.
# Same screen size and the same Western ("ww") system fonts that the Shabbat face draws with:
# extra tiny, tiny, small, medium and the big number font of the clock. A font file is named
# FNT_<WATCH>_<typeface and size>; the watch part is dropped, so equal typeface and size match.
# --exact compares every font of every language set instead (more groups).
import json, os, re, sys

USED = {"xtiny", "tiny", "small", "medium", "numberThaiHot"}
args = [a for a in sys.argv[1:] if a != "--exact"]
exact = "--exact" in sys.argv
base = os.path.expanduser("~/.Garmin/ConnectIQ/Devices")


def normal(font):
    f = dict(font)
    if not exact:
        f["filename"] = re.sub(r"^FNT_[A-Z0-9]+?_", "FNT_", f["filename"])
    return f


groups = {}
for d in args:
    compiler = json.load(open(f"{base}/{d}/compiler.json"))
    sim = json.load(open(f"{base}/{d}/simulator.json"))
    if exact:
        fonts = [[fs["fontSet"], sorted(json.dumps(normal(f), sort_keys=True) for f in fs["fonts"])] for fs in sim["fonts"]]
    else:
        ww = [fs for fs in sim["fonts"] if fs["fontSet"] == "ww"][0]
        fonts = sorted(json.dumps(normal(f), sort_keys=True) for f in ww["fonts"] if f["name"] in USED)
    signature = json.dumps([compiler["resolution"], fonts], sort_keys=True)
    groups.setdefault(signature, []).append(d)
for members in groups.values():
    print(*members)
