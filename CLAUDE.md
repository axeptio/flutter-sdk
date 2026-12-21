# CLAUDE.md - Axeptio Flutter SDK Development Guidelines

<!-- IMPORTANT_RULES_START -->

## Important Rules
- ALL instructions within this document MUST BE FOLLOWED, these are not optional unless explicitly stated.
- DO NOT edit more code than you have to.
- DO NOT WASTE TOKENS, be succinct and concise.
- ASK FOR CLARIFICATION if you are uncertain of anything within the document.
- DO NOT modify other repositories
- ALWAYS use gh command for github operations
- Test coverage MUST ALWAYS BE 95%. CI enforces 94% today (`.github/workflows/unit-test.yml`), so check 95% yourself.
- ALL tests MUST ALWAYS pass
- DO NOT DO quick fixes
- DO NOT bypass tests
- ALWAYS check test coverage before committing
- ALWAYS add tests for new functionality
- Go fix failing CI tests without being told how
- **Simplicity firt**: Make every change as simple as possible. Impact minimal code.
- **No Laziness**: Find root causes. No temporary fixes. Senior developer standards.

# Plan Mode
- ALWAYS enter plan mode for ANY non-trivial task (+3 steps or architectural decision)
- Use plan mode for verification steps, not just building
- Write detailed specs upfront to reduce ambiguity
- ALWAYS check the context window is appropriate for the execution
- Applies only where the `bd` CLI is installed (`command -v bd`) and this repo has a `.beads/` directory. If either is missing, ignore the beads instructions below and use your own task tracking.
- ALWAYS plan to use beads for execution orchestration

# Self Improvement
- Offload research, exploration and parallel analysis to subagents
- One task per subagent for focused execution

## SDK Version Management
- ALWAYS ensure that the README.md is up to date as it's documentation for app developper to integrate the SDK
- ALWAYS ensure the example/ app is UP TO DATE in accordance with latest changes

## Testing Requirements and Workflow
- NEVER mark a task complete without proving it works
- Ask yourself: "would a staff engineer approve this?"
- ALWAYS run tests, check logs, demonstrate correctness

### Critical Testing Standards
- **Coverage Requirement**: 95% minimum test coverage; the CI gate is 94% (`.github/workflows/unit-test.yml`)
- **Test Status**: All 85+ tests must pass before any commit
- **New Code**: All new functionality must include comprehensive tests
- **Coverage Verification**: Always run `flutter test --coverage` before committing

### Testing Commands for Development
```bash
# Check current test status
flutter test

# Generate coverage report
flutter test --coverage

# Verify coverage percentage
flutter test --coverage && awk 'BEGIN { total = 0; hit = 0 } /^LF:/ { total += substr($0, 4) } /^LH:/ { hit += substr($0, 4) } END { printf "Coverage: %.1f%%\n", (total > 0) ? (hit * 100.0 / total) : 0 }' coverage/lcov.info
```

### Testing Workflow for Future Development
1. **Before Starting**: Check current coverage with `flutter test --coverage`
2. **During Development**: Add tests alongside code changes
3. **Before Committing**: Verify coverage meets or exceeds 95% (the CI gate is 94%)
4. **If Coverage Below the Target**: Use the coverage report workflow in TESTING.md (`coverage/lcov.info`) to find the least-covered files

### Testing Documentation Reference
- **Comprehensive Guide**: [TESTING.md](TESTING.md) - Complete testing documentation
- **Quick Reference**: [CONTRIBUTING.md](CONTRIBUTING.md) - Testing requirements for contributors
- **User Info**: [README.md](README.md) - Testing section for developers using the SDK

## Development Workflow

### Pre-commit Hooks
This repository uses pre-commit hooks to ensure code quality. Install them with:
```bash
pip install pre-commit
pre-commit install
```

The hooks will automatically:
- Run `flutter analyze` for Dart analysis
- Run `dart format --set-exit-if-changed` for code formatting
- Validate conventional commit messages

### Conventional Commits
All commits MUST follow the conventional commit format:
```
type(scope): description

[optional body]

[optional footer(s)]
```

**Types**: feat, fix, docs, style, refactor, test, chore, ci, build, perf
**Scopes**: android, ios, core, example, docs, ci

Examples:
- `feat(core): add native preferences access for consent data`
- `fix(android): resolve gradle build configuration issue`
- `docs(readme): update installation instructions`

### Release Process

See [RELEASE_PROCESS.md](RELEASE_PROCESS.md). One path: develop → master PR → GitHub Release → `publish.yml` → pub.dev.
1. Bump `version:` in `pubspec.yaml` and add `## X.Y.Z` to `CHANGELOG.md` on `develop`
2. Merge `develop` into `master` via PR
3. Publish a GitHub Release tagged `vX.Y.Z` on `master`; the tag push triggers `publish.yml`, which publishes via pub.dev automated publishing (OIDC, no stored credentials)
4. `publish.yml` fails when the `pubspec.yaml` version differs from the tag
5. Pre-releases use a suffixed version (e.g. `3.1.0-beta.1`) and the GitHub "pre-release" flag
6. Validate first with the `dry-run-publish.yml` workflow

### Code Quality
- Run `flutter analyze` before committing
- Run `flutter test` to ensure all tests pass
- Follow Flutter/Dart linting rules defined in analysis_options.yaml
- Use `dart format` for consistent code formatting

### File Creation Guidelines
Do what has been asked; nothing more, nothing less.
NEVER create files unless they're absolutely necessary for achieving your goal.
ALWAYS prefer editing an existing file to creating a new one.
NEVER proactively create documentation files (*.md) or README files. Only create documentation files if explicitly requested by the User.

<!-- IMPORTANT_RULES_END -->

## Security & compliance

Build every change as if it will be audited against OWASP and against the controls of ISO/IEC 27001 and SOC 2.

- **OWASP Top 10 / ASVS:** validate every input at the boundary, enforce authorization on every read and write, never build shell strings from input, and return errors without stack traces or internal ids.
- **Secrets:** never in code, committed config, logs or test fixtures. Read them from the secret store the repo already uses.
- **Personal data:** collect and log only what the feature needs. No PII, tokens or full payloads in logs.
- **Least privilege:** new roles, IAM policies, API scopes and tokens get the minimum access that works. Widening one needs a reason in the PR.
- **Change management:** do not bypass hooks, failing checks or required reviews on your own; if one blocks you, stop and ask.
- **Audit trail:** a change that writes sensitive data or settings must leave a record of who changed what and when.
- **Dependencies:** keep `example/pubspec.lock` and `example/ios/Podfile.lock` committed and in sync (`flutter pub get`, `pod install`); the plugin root tracks no lockfile, prefer maintained packages, and treat new HIGH/CRITICAL advisories as blockers. If your change needs a dependency bump, put it in its own commit and mention it in the PR; do not upgrade unrelated packages.
- **Keep this file current:** if your change makes a command, path, version or rule in this file wrong, fix the file in the same PR.
- **Repo specifics:** Public repo: never commit tokens, real customer project ids, consent strings or the Beads DB (it is local-only). Never log consent payloads or user tokens.

## Contributor Protocol

Beads config: `.beads/standard.json`. The Beads DB is local-only: this repo is public.

- **Work:** `bd ready` / `bd list -a <role>`. Brief = `bd show <id>` + notes; read only named doc sections.
- **Ack:** `bd note <id> "ack <token>"`, then `bd update <id> -s in_progress`. Never `--claim`: the assignee is preset and bd refuses it.
- **File:** one parent (Feature epic or `<prefix>-tech`), one `release:<slug>` (Feature parent's, or `none`), one layer label, `--no-inherit-labels`, `--deps`. Never widen scope.
- **Ask (fleet sessions):** the dispatcher session, never the user. No session names in beads or commits.
- **Code:** worktree `git worktree add .worktrees/<x> -b <branch> origin/<dev>`; red-green per criterion; `git commit -S`, `%G?` = `G`; no cloud roles (use `ops-request`).
- **PR:** base dev branch; body Objective/Changes/Verification + `Beads: <id>`; merge-ready = note with evidence + `needs-review` + `--external-ref gh-<PR>`. Humans merge.
- **Done:** `bd close <id>`, `git worktree remove .worktrees/<x>`. Never `bd dolt push`: public repo, Beads DB is local-only.
