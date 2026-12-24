# Agent guidance

## Working agreements

- Check the current branch and `git status`, and preserve unrelated changes.
- Keep changes focused on the requested scope.
- Do not commit, push, or open a pull request unless explicitly asked.
- Update documentation only for lasting changes to behavior, interfaces, or developer workflows. Prefer the existing source of truth over duplicate instructions.

## Repository skills

- Use `$fungi-app-gui-verification` for user-facing Flutter behavior or native/preview UI verification.
- Use `$fungi-app-daemon-compatibility` for changes to the daemon API, session lifecycle, device/service behavior, or bundled Core.
- Use `$fungi-app-release-preparation` for release preparation and distribution changes.

## Verification

Run checks relevant to the changed code:

```bash
flutter analyze
flutter test
```

Format changed Dart files with `dart format`.

For substantive changes, obtain one fresh independent review of the diff,
acceptance criteria, and verification evidence. Add complementary validation
where the risk warrants it (for example, a real daemon or another supported
platform). Fix material
findings and rerun affected checks; stop when the scoped acceptance criteria
are met, and report remaining limitations instead of iterating on minor polish.

## Commits

Use Conventional Commits in English:

```text
<type>(<optional-scope>): <imperative summary>
```

## AI attribution

For non-trivial AI-assisted commits, add:

```text
Assisted-by: <agent>
```

Include the model only when it is explicitly known:

```text
Assisted-by: <agent>:<model>
```

## Pull requests

Before drafting or creating a pull request, read
`.github/PULL_REQUEST_TEMPLATE.md` and use it as a reference.
