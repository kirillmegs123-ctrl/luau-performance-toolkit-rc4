# Contributing

Issues that report different performance on two versions are most useful with a small, shareable scene, unchanged graphics and viewport within a session, a clear A/B hypothesis, and sanitized paired metrics. Run the same route at least twice and link only material you are free to share.

## Before opening a pull request

1. Keep test scenes procedural or use assets you wrote and can redistribute under MIT.
2. Run the five commands in the README and test the actual place through Studio Play if changing runtime behavior.
3. For a metric change, include a small synthetic example with a known answer and document the expected result.
4. For a measurement-method change, show a live same-route A/B and a sampler-on/off control. Document device, viewport, Studio version, graphics, warm-up, sample duration and any frame cap.
5. Keep account information, full logs, access tokens, published place links, copyrighted models and private project source out of patches.

## Release checklist

- Build the local place from the exact candidate source and verify the embedded scripts.
- Test opening and playing the built artifact; run both paired suites.
- Reanalyze captured results offline. Report differences or uncertainty, not just average FPS.
- Run a second real session and preferably verify on different hardware before labeling the build stable.
- Review licensing, source and the artifact file list, then review changes in a branch before tagging a release.
