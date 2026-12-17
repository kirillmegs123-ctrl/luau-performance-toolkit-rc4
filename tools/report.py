"""Generate a local, dependency-free HTML report from a Toolkit schema-2 or schema-3 JSON array."""
import argparse
import html
import json
import math
from pathlib import Path
import statistics
from uuid import UUID

METRICS = ("meanFps", "p50Ms", "p95Ms", "p99Ms")
LIMIT = 5 * 1024 * 1024

def number(value):
    return type(value) in (float, int) and math.isfinite(value)

def load(path):
    with open(path, "rb") as file:
        raw = file.read(LIMIT + 1)
    if len(raw) > LIMIT:
        raise ValueError("input exceeds 5 MiB")
    rows = json.loads(raw)
    if not isinstance(rows, list) or not 1 <= len(rows) <= 1000:
        raise ValueError("expected 1–1000 paired records")
    groups = {}
    seen = set()
    sessions = {}
    for rec in rows:
        try:
            schema = rec["schema"]
            suites = {2: ("scene", "overhead"), 3: ("whole", "sampler", "scene", "light-heavy", "medium-heavy", "background")}
            if type(schema) is not int or schema not in suites or rec["run"] not in suites[schema] or type(rec["studio"]) is not bool:
                raise ValueError("unsupported schema or suite")
            key = tuple(rec[k] for k in ("run", "route", "engine", "quality"))
            if not all(isinstance(s, str) and 1 <= len(s) <= 128 for s in key):
                raise ValueError("invalid metadata")
            viewport = tuple(rec["viewport"])
            if len(viewport) != 2 or not all(type(v) is int and 1 <= v <= 32768 for v in viewport):
                raise ValueError("invalid viewport")
            if not number(rec["seconds"]) or not 1 <= rec["seconds"] <= 120 or not number(rec["warmup"]) or not 0 <= rec["warmup"] <= 120:
                raise ValueError("invalid capture window")
            key += (viewport, rec["studio"], rec["seconds"], rec["warmup"])
            session, profile, expected = "", "", None
            if schema == 3:
                session, profile, expected = rec["session"], rec["profile"], rec["expected"]
                if not isinstance(session, str) or str(UUID(session)) != session.lower():
                    raise ValueError("invalid session GUID")
                session = session.lower()
                if not isinstance(profile, str) or not 1 <= len(profile) <= 128 or type(expected) is not int or not 1 <= expected <= 100:
                    raise ValueError("invalid profile or expected pair count")
            device = rec.get("device", "")
            if not isinstance(device, str) or len(device) > 128:
                raise ValueError("invalid device label")
            cap = rec.get("fpsCap")
            if cap is not None and (type(cap) is not int or not 15 <= cap <= 1000):
                raise ValueError("invalid FPS cap")
            key += (schema, session, profile, device, cap, expected)
            if schema == 3:
                context = key[1:]
                if sessions.setdefault(session, context) != context:
                    raise ValueError("inconsistent context or expected count in schema-3 session")
            i, pair = rec["index"], rec["pair"]
            if type(i) is not int or not 1 <= i <= 100 or (key, i) in seen or pair["order"] not in ("AB", "BA"):
                raise ValueError("invalid order or repeated index; use one session per input")
            for side in ("A", "B"):
                s = pair[side]
                if not all(number(s[m]) and 0 < s[m] < 1e6 for m in METRICS):
                    raise ValueError("invalid metrics")
                if not s["p50Ms"] <= s["p95Ms"] <= s["p99Ms"]:
                    raise ValueError("out-of-order percentiles")
            seen.add((key, i))
            groups.setdefault(key, []).append((i, pair))
        except (KeyError, TypeError, OverflowError) as e:
            raise ValueError("invalid paired record") from e
    for key, pairs in groups.items():
        expected = key[-1] if key[-1] is not None else len(pairs)
        if sorted(i for i, _ in pairs) != list(range(1, expected + 1)):
            raise ValueError("missing pair index")
    return groups

def render(groups):
    output = ["""<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'">
<title>Toolkit paired frame metrics</title><style>
body{font-family:system-ui;max-width:70rem;margin:auto;padding:1rem;background:#101b28;color:#edf5ff} summary{cursor:pointer;background:#253750;padding:.75rem;border-radius:.5rem}section{margin:1rem 0}table{border-collapse:collapse;margin:1rem 0;width:100%}td,th{padding:.35rem;text-align:right;border-bottom:1px solid #536985}td:first-child,th:first-child{text-align:left}.scroll{overflow:auto}caption{text-align:left;font-weight:bold}
</style><main><h1>Toolkit paired frame metrics</h1>
<p>Expand each condition group to inspect the paired results. Groups are not pooled. A and B columns are medians across condition runs; the Δ column is the median of the individual B − A changes.</p>
<p>Positive frame-time Δ is slower; positive FPS Δ is faster. PreRender intervals are not CPU/GPU timings. This report is descriptive, not a significance test.</p>"""]
    for key, pairs in groups.items():
        suite, route, engine, quality, (w, h), studio, seconds, warmup, schema, session, profile, device, cap, _ = key
        meta = f"{suite} · {route} · {w}×{h} · {'Studio' if studio else 'client'} · {engine} · {quality} · {seconds}s / {warmup}s warmup"
        if schema == 3:
            meta += f" · profile: {profile} · session: {session}"
        meta += f" · Schema {schema} · device: {device or 'not supplied'}; FPS cap: {cap if cap is not None else 'not supplied'}"
        output.append(f"<section><details open><summary>{html.escape(meta)} · {len(pairs)} pairs</summary>")
        for m in METRICS:
            a = [p["A"][m] for _, p in pairs]
            b = [p["B"][m] for _, p in pairs]
            d = [y - x for x, y in zip(a, b)]
            vals = [statistics.median(a), statistics.median(b), statistics.median(d), min(d), max(d)]
            output.append(f"<details><summary>{m}: paired median Δ {vals[2]:+.3f}</summary><div class='scroll'><table><caption>Condition summaries</caption><thead><tr><th>A</th><th>B</th><th>Median Δ</th><th>Min Δ</th><th>Max Δ</th></tr></thead><tbody><tr>")
            output.extend(f"<td>{v:.3f}</td>" for v in vals)
            output.append("</tr></tbody></table><table><caption>Individual pairs</caption><thead><tr><th>Pair</th><th>Order</th><th>A</th><th>B</th><th>B − A</th></tr></thead><tbody>")
            for i, p in sorted(pairs):
                x, y = p["A"][m], p["B"][m]
                output.append(f"<tr><td>{i}</td><td>{p['order']}</td><td>{x:.3f}</td><td>{y:.3f}</td><td>{y-x:+.3f}</td></tr>")
            output.append("</tbody></table></div></details>")
        output.append("</details></section>")
    return "\n".join(output) + "</main></html>\n"

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path, nargs="?")
    parser.add_argument("--check", action="store_true", help="validate only (supply no output)")
    args = parser.parse_args()
    if args.check == (args.output is not None):
        parser.error("provide either --check or a new output file")
    try:
        groups = load(args.input)
        if args.output is not None:
            payload = render(groups).encode("utf-8")
            with args.output.open("xb") as file:
                file.write(payload)
    except (OSError, ValueError, RecursionError) as error:
        parser.exit(2, f"report: {error}\n")

if __name__ == "__main__":
    main()
