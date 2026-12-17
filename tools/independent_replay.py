"""Independently replay published raw frame data; optionally create Version Guard inputs from QA timestamps."""
import argparse
from collections import defaultdict
import json
import math
from pathlib import Path
import statistics

p = argparse.ArgumentParser(description=__doc__)
p.add_argument("capture", type=Path)
p.add_argument("--qa-timing", type=Path)
p.add_argument("--guard-dir", type=Path)
a = p.parse_args()
d = json.loads(a.capture.read_text(encoding="utf-8-sig"))
timing = {}
if a.qa_timing:
    for line in a.qa_timing.read_text(encoding="utf-8-sig").splitlines():
        record = json.loads(line.split("[LPT_QA_TIME] ", 1)[1])
        if record["session"] == d["complete"]["session"]:
            key = record["run"], record["index"]
            assert key not in timing
            timing[key] = record["timing"]
raw = defaultdict(list)
for chunk in d["raw"]:
    assert chunk["session"] == d["complete"]["session"]
    dest = raw[chunk["run"], chunk["index"], chunk["part"]]
    assert chunk["first"] == 1 + len(dest)
    assert 0 < len(chunk["seconds"]) <= 26
    dest.extend(chunk["seconds"])
series, studies = defaultdict(list), defaultdict(list)
seen = set()
total = 0
for row in d["rows"]:
    key = row["run"], row["index"]
    assert key not in seen and row["session"] == d["complete"]["session"]
    seen.add(key)
    pair, arms = row["pair"], {}
    for side in "AB":
        x = raw.pop((*key, side))
        assert x and all(math.isfinite(v) and v > 0 for v in x)
        ms = sorted(v * 1000 for v in x)
        n, elapsed = len(ms), math.fsum(x)
        k = math.ceil(n * .01)
        actual = dict(frames=n, seconds=elapsed, meanFps=n / elapsed,
                      p50Ms=ms[math.ceil(n * .50)-1], p95Ms=ms[math.ceil(n * .95)-1],
                      p99Ms=ms[math.ceil(n * .99)-1], maxMs=ms[-1],
                      low1Fps=1000 * k / math.fsum(ms[-k:]),
                      over33Ms=sum(v > 1000/30 for v in ms), over50Ms=sum(v > 50 for v in ms))
        for field, value in actual.items():
            assert math.isclose(value, pair[side][field], rel_tol=1e-8, abs_tol=1e-8), (key, side, field)
        arms[side] = actual
        total += n
    series[key[0]].append((arms, pair["order"]))
    if a.qa_timing:
        stamps = timing.pop(key)
        prefix = ("baseline", "bounded-24ms-prerender") if key[0] == "control" else ("layout-medium", "layout-heavy")
        context = {k: row[k] for k in ("engine", "viewport", "quality", "route", "studio", "seconds", "warmup")}
        context.update(device="Windows desktop / Core i5-13400F / RTX 4060", load="Same foreground policy; OS load not instrumented", fpsCap="unknown")
        record = {"order":pair["order"]}
        for side, build in zip("AB", prefix):
            record[side] = dict(id=f"{row['session']}:{key[1]}:{side}", build=build,
                                context=context, stats=arms[side], **stamps[side])
        studies[key[0]].append(record)
assert not raw and not timing and len(seen) == d["complete"]["pairs"]
for name, pairs in studies.items():
    first = pairs[0]
    study = dict(schema="lpt/version-study/1", context=first["A"]["context"],
                 baseline=first["A"]["build"], candidate=first["B"]["build"], pairs=pairs)
    with (a.guard_dir / f"guard-{name}.json").open("x", encoding="utf-8") as file:
        json.dump(study, file, allow_nan=False, indent=2)
result = {}
for name, records in series.items():
    pairs = [arms for arms, _ in records]
    deltas = sorted(p["B"]["p95Ms"] - p["A"]["p95Ms"] for p in pairs)
    n = len(deltas)
    ab = sum(order == "AB" for _, order in records)
    n_ci, coverage = None, None
    for rank in range(1, n // 2 + 1):
        exact_coverage = 1 - 2 * sum(math.comb(n, j) for j in range(rank)) / 2**n
        if exact_coverage < .95:
            break
        n_ci, coverage = [deltas[rank-1], deltas[n-rank]], exact_coverage
    decision = "inconclusive"
    if n >= 6 and ab * 2 == n and n_ci:
        if n_ci[0] > .5:
            decision = "regression"
        elif n_ci[1] < -.5:
            decision = "improvement"
        elif -.5 <= n_ci[0] and n_ci[1] <= .5:
            decision = "within_budget"
    metrics = ["meanFps", "p50Ms", "p95Ms", "p99Ms"]
    result[name] = dict(pairs=len(pairs), frameIntervals=sum(p[s]["frames"] for p in pairs for s in "AB"),
        A={m:statistics.median(p["A"][m] for p in pairs) for m in metrics},
        B={m:statistics.median(p["B"][m] for p in pairs) for m in metrics},
        P95Deltas=[p["B"]["p95Ms"]-p["A"]["p95Ms"] for p in pairs], medianP95DeltaMs=statistics.median(deltas), interval=n_ci, nominalCoverage=coverage, verdict=decision)
print(json.dumps(dict(profile=d["complete"]["profile"], frames=total, results=result), indent=2))
