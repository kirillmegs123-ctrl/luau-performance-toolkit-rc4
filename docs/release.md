# Building and releasing

1. Check out the exact candidate. Install upstream Rojo 7.7.1 and Lune 0.11.0; this package ships neither executable. Ensure no local logs, assets or credentials are staged.
2. Run `rojo build -o dist/FrameTimeLab-v0.3.0-rc.3.rbxl`, compare its SHA-256 with the build manifest, and use `lune run tests/verify_place` to validate all embedded sources.
3. Use `python3 tools/package.py <new-output.zip>` to package the checked-in manifest. It sorts entries, strips platform metadata, and fixes ZIP timestamps, producing the same bytes from the same file bytes with the same Python ZIP implementation. The script prints a SHA-256 digest.
4. Validate the patch on a clean clone and review the diff before pushing. Use your own `gh auth login --hostname github.com --git-protocol https --web` and authorize in GitHub's browser. Never paste passwords or access tokens into a chat. Alternatively, grant the approved GitHub App access only to this repository if it asks for Contents write. Do not widen unrelated repository access.
5. On a clean clone, `git switch -c release/v0.3.0-rc.3`, `git apply --index /path/to/luau-performance-toolkit-v0.3.0-rc.3.patch`, review the diff, commit, and push that branch. Keep main and stable tags untouched until CI and the validation matrix are reviewed.
6. Treat GitHub Actions as verification of code and saved datasets, not automated live Roblox testing. Test the built artifact independently before assigning a stable tag.

See [the official GitHub CLI authorization documentation](https://cli.github.com/manual/gh_auth_login).

Publishing the supplied GitHub Actions file may require additional permission. A GitHub App needs repository Contents: write and Workflows: write for the selected Toolkit repository. If GitHub CLI reports that workflow files are blocked, run gh auth refresh --hostname github.com --scopes workflow, review the official browser authorization, and retry. Never share credentials. See https://docs.github.com/en/rest/repos/contents and https://cli.github.com/manual/gh_auth_refresh.
