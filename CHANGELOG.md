# Changelog

## v0.3.0-rc.3 feature freeze

- Validate the exact RC.3 place and preserve raw intervals for independent replay.
- Correct the offline HTML grouping for different or unknown FPS caps; no data schema or game runtime changes.
- Document stability gates and separate observed results from untested environments.

## v0.3.0-rc.3

- Longer captures, editable warm-up, four named plans, three procedural workload densities and an in-client load survey.
- Separate active monitoring and recording-only overhead. Raw interval export with a session UUID, exact suite completion and offline frame replay. Short chunks fit the Studio log line limit.
- Nonparametric paired P95 uncertainty, practical equivalence guard and budgets for 30/60/120 FPS. Offline version-study guard validates actual crossover runs across two builds.
- Accessible offline HTML reports for schemas 2 and 3. Added local and GitHub Actions validation of stored captures.
- Fixed optional-sample analysis in the manual panel, and confined the deprecated Roblox build-version call to one compatibility module. Legacy output and tools remain available.
- Added reproducible release packaging, privacy and API documentation.

## v0.2.0-rc.1

- Fixed local demo lighting migration and measured baseline and sampler impact through live Studio Play.
- Added an offline compatibility gate, automated repeated A/B route and English documentation.

## v0.1.0

- Initial manual frame sampling and deterministic test map.
