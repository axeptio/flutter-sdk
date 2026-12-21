# Release Process

The Axeptio Flutter SDK has one release path:

```text
develop → master PR → GitHub Release (tag vX.Y.Z) → publish.yml → pub.dev
```

`publish.yml` runs when a `vX.Y.Z` tag is pushed. Publishing the GitHub Release creates and
pushes that tag. It never edits files: the version in `pubspec.yaml` and the `CHANGELOG.md`
entry must already be on `master` at the tag.

It publishes through pub.dev automated publishing: GitHub gives the job a short-lived OIDC
token, so no pub.dev credentials are stored in the repository. On pub.dev, `axeptio_sdk` →
Admin → Automated publishing must allow repository `axeptio/flutter-sdk` with tag pattern
`v{{version}}` and require the GitHub Actions environment `pub.dev`. pub.dev rejects runs
started any other way, such as a manual dispatch.

The upload job runs in the `pub.dev` environment. In the repository settings, that environment
must have required reviewers, so a second person approves every upload. A tag ruleset should
restrict who can create `v*` tags.

A tag push runs `publish.yml` as it is at the tagged commit, so a tag on a commit with a modified
workflow could skip its checks. Before approving the `pub.dev` deployment, the reviewer confirms:

- the run's commit is on `master`;
- the `validate` job passed;
- the version matches the GitHub Release being shipped.

## 1. Prepare the release on `develop`

1. Bump `version:` in `pubspec.yaml` to the release version, e.g. `3.1.0`.
2. Add a `## 3.1.0` heading with release notes at the top of `CHANGELOG.md`.
3. Merge through a normal PR into `develop`.

## 2. Promote `develop` → `master`

Open a PR from `develop` to `master`. Merge it once CI is green and approved.

## 3. Create the GitHub Release

1. Go to [GitHub Releases](https://github.com/axeptio/flutter-sdk/releases) → "Draft a new release".
2. Tag: `v3.1.0`, target `master`. The tag must match `pubspec.yaml` exactly.
3. Title `v3.1.0`, add release notes, click "Publish release".

Publishing the release pushes the tag, which triggers `publish.yml`. It:

- checks out the tag;
- fails if `pubspec.yaml` at the tag differs from the tag version;
- fails if the tagged commit is not on `master`;
- fails if the version already exists on pub.dev;
- fails if `CHANGELOG.md` has no `## 3.1.0` heading;
- runs `flutter analyze`, `flutter test` and `dart pub publish --dry-run`;
- waits for a reviewer to approve the `pub.dev` environment, then publishes to pub.dev;
- fails if pub.dev does not serve the version afterwards.

To retry after a transient failure, such as a pub.dev outage, re-run the failed run from
[GitHub Actions](https://github.com/axeptio/flutter-sdk/actions/workflows/publish.yml). A re-run
keeps the tag-push trigger, so pub.dev accepts it. Check pub.dev first: if the upload went
through and only the final check failed, a re-run fails because the version already exists.

## Pre-releases

Pre-release versions follow the same path with a suffixed version:

- `pubspec.yaml`: `version: 3.1.0-beta.1`, `CHANGELOG.md`: `## 3.1.0-beta.1`.
- Tag `v3.1.0-beta.1` and tick "Set as a pre-release" on the GitHub Release.

pub.dev serves pre-releases only to apps that request them, e.g. `axeptio_sdk: 3.1.0-beta.1`.

## Dry run

Run `dry-run-publish.yml` from [GitHub Actions](https://github.com/axeptio/flutter-sdk/actions)
with a `release_tag` before publishing. It runs the same version, `master`, pub.dev and
`CHANGELOG.md` checks, analysis, tests and a pub.dev dry-run, without publishing.

- If the tag exists, it checks out the tag and validates that snapshot.
- If the tag does not exist yet, it validates the selected branch.

## When publish fails

| Failure                                       | Fix                                                                   |
| --------------------------------------------- | --------------------------------------------------------------------- |
| `pubspec.yaml version X does not match tag Y` | Bump `pubspec.yaml` via `develop` → `master`, then release a new tag  |
| Release tag is not on `origin/master`         | Merge `develop` → `master`, then release a new tag targeting `master` |
| Version already exists on pub.dev             | Release a new, higher version                                         |
| No `## X.Y.Z` heading in `CHANGELOG.md`       | Add the entry via `develop` → `master`, then release a new tag        |
| Analysis or tests fail                        | Fix on `develop`, promote to `master`, release a new tag              |
| Version not on pub.dev after the upload       | Check pub.dev first; re-run only if the version is still missing      |
