import argparse
from collections import defaultdict
import hashlib
import json
import math
from pathlib import Path
import statistics

p=argparse.ArgumentParser(description="Replay tagged evidence from the two separately hashed map builds")
p.add_argument("data",type=Path)
p.add_argument("destination",type=Path)
p.add_argument("map_a",type=Path)
p.add_argument("map_b",type=Path)
a=p.parse_args()
arms, frames, done={},defaultdict(list),set()
for ln in a.data.read_text(encoding="utf-8-sig").splitlines():
    tag, body=ln.split(" ",1)
    r=json.loads(body)
    i=r["id"]
    if tag=="[LPT_BUILD]":
        assert i not in arms
        arms[i]=r
    elif tag=="[LPT_BUILD_RAW]":
        assert 1+len(frames[i])==r["first"] and 0<len(r["seconds"])<=26
        frames[i].extend(r["seconds"])
    elif tag=="[LPT_BUILD_DONE]":
        assert i not in done and i in arms and r["build"]==arms[i]["build"]
        done.add(i)
    else:
        raise ValueError(f"Unrecognized data tag: {tag}")
assert set(arms)==set(frames)==done
timeline=sorted(arms.values(),key=lambda x:x["started"])
context=timeline[0]["context"]
assert len(timeline)==12 and all(x["context"]==context for x in timeline)
for record in timeline:
    ts=frames[record["id"]]
    assert all(v>0 and math.isfinite(v) for v in ts)
    n=len(ts)
    elapsed=math.fsum(ts)
    ms=sorted(t*1000 for t in ts)
    k=math.ceil(n*.01)
    actual=dict(frames=n,seconds=elapsed,meanFps=n/elapsed,p50Ms=ms[math.ceil(n*.5)-1],
                p95Ms=ms[math.ceil(n*.95)-1],p99Ms=ms[math.ceil(n*.99)-1],maxMs=ms[-1],
                low1Fps=1000*k/math.fsum(ms[-k:]),over33Ms=sum(t>1000/30 for t in ms),over50Ms=sum(t>50 for t in ms))
    assert record["ended"]-record["started"] >= context["seconds"]
    for key,v in actual.items():
        assert math.isclose(v,record["stats"][key],rel_tol=1e-8,abs_tol=1e-8),key
    record["stats"]=actual
pairs=[]
last_end=0
for i in range(0,len(timeline),2):
    first,second=timeline[i:i+2]
    order=first["build"][-1]+second["build"][-1]
    assert order==("AB" if (i//2)%2==0 else "BA")
    assert last_end<=first["started"]<first["ended"]<=second["started"]
    last_end=second["ended"]
    pairs.append(dict(order=order,**{x["build"][-1]:x for x in [first,second]}))
study=dict(schema="lpt/version-study/1",context=context,baseline="qa-layout-A",candidate="qa-layout-B",pairs=pairs)
writes={"two-build-study.json":study,"two-build-raw.json":dict(schema="lpt/freeze-two-build-evidence/1",context=context,
    sha256={k:hashlib.sha256(v.read_bytes()).hexdigest() for k,v in [("qa-layout-A",a.map_a),("qa-layout-B",a.map_b)]},
    records=[dict(r,frameSeconds=frames[r["id"]]) for r in timeline])}
for path,value in writes.items():
    with (a.destination/path).open("x",encoding="utf-8") as file:
        json.dump(value,file,allow_nan=False,indent=2)
deltas=[x["B"]["stats"]["p95Ms"]-x["A"]["stats"]["p95Ms"] for x in pairs]
print(json.dumps(dict(pairs=len(pairs),frames=sum(map(len,frames.values())),context=context,deltas=deltas,
                     medianDeltaP95Ms=statistics.median(deltas),interval=[min(deltas),max(deltas)],nominalCoverage=.96875),indent=2))
