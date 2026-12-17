# Luau Performance Toolkit v0.3.0 RC.3 — feature freeze

**Release candidate, not stable.** The Roblox place binary remains the exact RC.3 asset. This freeze bundle adds verified evidence and a narrowly scoped correctness fix in the offline HTML report. It does not change the Roblox sampler, capture format, or public benchmark API.

## What to validate before assigning a stable tag

1. Rebuild the place twice from a clean checkout and confirm the published SHA-256. Run the Luau and Python tests, check the exact embedded sources, and independently replay every raw interval in the final evidence.
2. Run six or more balanced AB/BA pairs per primary suite. Decide the P95 tolerance before testing. An exact-sign median interval entirely above the positive tolerance is a regression; an interval wholly within ±0.5 ms is within this study's tolerance, not proof of zero cost. If the interval overlaps a boundary, call it inconclusive.
3. Demonstrate a known positive control and exercise the guard on independently built, identified versions of the demo. Identical route and settings are mandatory. Geometry variants in one map are useful but do not independently validate the two-build deployment path.
4. Repeat on a second physical computer and report its engine, viewport, rendering settings, and device separately. Report Studio and standalone Roblox Player separately. RC.3 explicitly guards its two interfaces with RunService:IsStudio(), so no standalone support is claimed.
5. Review the allowlist and third-party notices, exercise the offline report, and require a passing hosted workflow on the candidate branch. Test actual player numbers only if available, without inferring adoption from the repository.

## Offline report correction

An explicit 60 FPS cap, an explicit 120 FPS cap, and an unknown cap now form separate groups and each is labeled in the HTML. Input schema remains unchanged. Stored prior HTML examples are historical output; a report built from the final capture uses the corrected renderer.

## GitHub authorization

The current connection can read the public repository, but cannot push; no changes were sent, and no stable tag was created. To authorize locally under the account that owns this repository:

1. Run `gh auth login --hostname github.com --git-protocol https --web` in your Windows terminal.
2. In GitHub's official browser flow sign in as `kirillmegs123-ctrl`, approve GitHub CLI, and complete any security prompt yourself. Do not copy passwords, tokens or confirmation codes into chat.
3. Run `gh auth status --hostname github.com`, then `gh auth setup-git --hostname github.com` if Git is not using GitHub CLI credentials.
4. If GitHub declines a workflow commit due to missing workflow permission, run `gh auth refresh --hostname github.com --scopes workflow`, approve only if desired, then recheck authorization. This does not publish anything by itself.
5. To verify the patch independently, clone the public repository, create a candidate branch, run `git apply --check --index <patch>`, then `git apply --index <patch>`. Review the staged diff and rerun checks before pushing only a candidate branch. Do not push an unvalidated stable tag.

See [GitHub CLI authorization](https://cli.github.com/manual/gh_auth_login) and [Roblox Creator Hub: places and private playtesting](https://create.roblox.com/docs/production/publishing/publish-games-and-places).
