# Examples

**Run the bundled shadow comparison:** open the included local place, press F5, then **Run paired lab**. Copy the twelve `[LPT_PAIR]` lines to `my-run.log`. Use `lune run tools/gate scene 0.5 my-run.log`. If the result is `inconclusive`, inspect `deltaRange.p95Ms`, repeat on the same machine and avoid reporting the median alone.

**Assess sampler impact:** pass `overhead` instead of `scene`. Use the same tolerance only if it matches your project’s frame budget. “Within budget” is not “zero cost”.

**Capture a custom camera view:** install only the manual sampler and shared modules. In Studio Play use **Run A**, make exactly one change in the test client, return to the same view, then **Run B**. Copy `[LPT]` JSON lines; compare repeated compatible pairs with `lune run tools/compare my-run.log`. Never combine different hardware or unrelated routes.


**Try the CLI without Studio:** `lune run tools/gate scene 0.5 examples/synthetic-pairs.json`. These deliberately synthetic data should return `improvement` (exit 0). They are not benchmark evidence.
