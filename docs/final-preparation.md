# Final preparation checks (RC.3)

## HTML report

Manually opened the actual saved Validation report in the ChatGPT in-app browser, served temporarily over loopback. Expanded the whole-tool P95 section and confirmed the condition-summary table and six paired observations; collapsed it and confirmed the tables were hidden. On a labeled synthetic stress document with 1,000 pairs across ten groups, the browser opened the report and expanded a 100-row P95 table through the last row. A harmless HTML-looking route label appeared literally as text. The renderer is script-free, escapes interpolated fields, and carries a restrictive CSP. Malformed JSON exited 2 and created no HTML. This is a desktop browser smoke test, not multi-browser certification.

## Prior evidence and changes

The shipped place and both raw measurement files are unchanged since the frozen bundle. Verified prior evidence remains in [the engineering report](freeze-results.md). [Boundary tests](guard-sensitivity.md) are new and explicitly synthetic. The demo still requires Roblox Studio Play; the standalone Roblox Player does not have a supported capture panel and there is no mobile or second-device data. A second device is desirable for stable validation, not an automatic blocker for a clearly scoped prerelease.

## Outstanding

Two independent test place binaries are included and their reproducible build recipe is in QA. Studio started processing the local file launch on the test PC but did not present a playable window for the separate-map crossover. The paired test of two variants inside one QA place is not substituted for cross-file results. No new live threshold sensitivity or error-rate measurements are asserted.

As of candidate preparation, GitHub still requires owner authorization for write access. No public prerelease or hosted Actions run is asserted. The candidate branch must be pushed and the workflow checked at the candidate commit before any claim of hosted CI success. No application to Codex for Open Source is part of this release.
