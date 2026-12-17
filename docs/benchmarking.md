# Benchmark protocol

Run on a desktop in Studio Play. Save the build hash, Studio version, test device, resolution, quality and frame limiter with your experiment notes. The public JSON intentionally contains no device serial, place ID, user ID, source file path, or account details. Do not mix hardware or engine versions, and prefer fixed graphics quality over Automatic. A device FPS cap can mask improvements; Studio output is not standalone or mobile evidence.

- Six paired trials per suite; positions use the same seeded scene and scripted route. Alternating AB/BA means each variant goes first three times.
- Each condition warms up for 1.5 s, then collects at least 5 s including the frame that crosses the boundary. The first interval is discarded. Do not interact with Studio or measure from an unfocused window.
- **Scene:** A enables global shadows; B disables them. The observer and its camera work stay identical. This is a sample workload, not advice to disable shadows.
- **Overhead:** shadows are off in both conditions. A is route plus minimal observer; B adds the actual capture buffer and callback. It estimates incremental frame-pacing impact of sample recording, not an isolated CPU-cost measurement, nor the impact of the regular panel, context guards, metrics sorting, or exports.
- The sampler records `RunService.PreRender` intervals, not GPU render time. At 60 FPS a five-second sample contains about 300 frames: P99 is sensitive to very few frames. Use the spread and do additional sessions before trusting a small effect.
- For six pairs, five must individually exceed, undershoot, or stay within the P95 budget in the same direction for a decisive result. The rule requires balanced AB/BA order and six or more pairs. The offline gate rejects mismatched capture metadata, duplicate pair indices, incomplete records, and out-of-order percentiles. It does not detect changes to OS load, thermals, or an external limiter.
- For your own Studio project, add the modules in `src/shared` under `ReplicatedStorage/LPT` and the manual sampler under `StarterPlayerScripts`. **Do not copy the demo scripts to a real project.** The automated paired lab is a reference implementation: adapt its route and variant hooks to your scenario. If iterating by hand, use `tools/compare` for legacy schema-1 summaries; these are not input to the controlled regression gate.

### Studio troubleshooting

Open a local place using the interactive Studio file picker. Some automation or headless shells can launch a detached process without a usable window. If an older demo opens a Lighting Technology Migration dialog, use the newer build rather than saving the older demo over it. If both panels are missing, confirm you started Play, wait for the local client tab, and inspect Studio Output for `[LPT]`.
