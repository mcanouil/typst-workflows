# Changelog

All notable changes to this project will be documented in this file.

## Unreleased

## 2.10.0 (2026-12-30)

- feat: The release, publish, snapshot refresh and dependency update workflows declare the secrets they read, so a caller can pass them by name. `secrets: inherit` keeps working. (#31)
- fix: The workflows run the internal actions and checks of the commit that the caller pins. Before, a caller that pinned a fixed version, a branch or a commit still ran those of the `v2` tag. (#29)
- fix: The checks and release workflows now lint a package with a pinned commit of `typst-package-check`. Before, each run built whatever the upstream `HEAD` was at that moment. (#30)
- fix: The release workflow runs `after-bump` and `tools/package.sh` in jobs that hold no secret, and a separate job checks the bump and pushes it. (#31)
- fix: The release, publish and dependency update workflows ask for an App token with only the permissions they use, and no checkout stores it. The job that calls the dependency update workflow only needs `contents: read`. (#31)
- fix: The snapshot refresh workflow runs `command` in a job that holds no secret, and a separate job checks that the change stays under `goldens` and lands it. The calling job only needs `contents: read`. (#32)
- fix: The release and snapshot refresh workflows refuse a change to any file under `.github/`, and stop before the push. If a bump target or `after-bump` changes such a file, make that change by hand. (#33)
- fix: The release workflow now stops when the package name or version in `typst.toml` is not well formed. The name must match `^[a-z0-9][a-z0-9-]*$`, and the version must be `x.y.z`. (#33)
- fix: A re-run of the failed release jobs replaces the artefacts of the earlier attempt, so the upload does not stop on an artefact that already exists. (#33)
- fix: The docs workflow no longer sets `GH_TOKEN` while it renders and packages the site. A docs script that calls `gh` now finds no token. (#34)
- fix: A release note or file name cannot add an output to the dependency update step, because each multi-line value now ends with a random delimiter. (#34)
- fix: The downloads from `quarto.org` and `packages.typst.org` now time out and retry, so a stalled server cannot hold a job. (#34)
- fix: The release workflow lints the archive in a new `verify` job that holds no secret, and submits it to Typst Universe only when its SHA-256 matches the linted one. The approval of the `typst-universe` environment now comes after the lint. (#36)
- fix: The Typst Universe submission uses one App token for the package repository and one for the fork, and keeps the fork token out of the remote URL. (#36)
- fix: The Typst Universe submission refuses an archive that holds anything other than regular files and folders under `<name>-<version>/`. It also refuses a `.git` folder. (#36)
- fix: The release workflow stops when `universe-fork` is not the name of one repository. An empty value would give an App token for every repository of the installation. (#36)
- fix: The App token for the fork asks for `contents: write` only, so the App needs no `Workflows` permission. When an upstream commit touches `.github/workflows`, sync the fork by hand. (#39)
- perf: The docs workflow now clones only the commit that each site renders. A docs script or `tools/package.sh` that reads the history needs the new `full-history: true` input. (#35)

## 2.9.1 (2026-11-24)

- fix: The Pages deploy now waits until its artefact shows up in the artefact list, so it no longer fails when that list lags behind the upload. (#26)

## 2.9.0 (2026-11-23)

- feat: Add the `quarto-version` input to the docs workflow. It defaults to `auto`, which installs the Quarto pre-release when an extension of the site needs a version newer than the latest stable one.

## 2.8.1 (2026-11-20)

- fix: A re-run of the docs workflow deploys again, because each attempt names its Pages artefact after the attempt number. Before, the artefacts of failed attempts made the deploy fail. (#24)

## 2.8.0 (2026-11-19)

- fix: The Typst Universe pull request links the changelog of the package, in place of the pasted section whose references pointed to typst/packages. The `notes` input of `universe-submit` becomes `changelog`. (#23)

## 2.7.0 (2026-10-21)

- feat: The draft GitHub Release of a package puts its changelog section under a `## Changelog` heading and adds the notes that GitHub generates, with the merged pull requests and the Full Changelog link. The Typst Universe pull request keeps the bare section. (#22)

## 2.6.0 (2026-10-21)

- feat: Add the `main-as-latest` input to the docs workflow. It renders the site root from the default branch under the latest tag's version, so a docs-only change needs no release. (#21)

## 2.5.2 (2026-10-21)

- fix: The `days` input of the lock-closed workflow is a string, so a caller can pass a dispatched number input to it. (#20)

## 2.5.1 (2026-10-21)

- fix: The lock-closed workflow asks for no repository permission at the top level, so a caller that grants only issues and pull requests can call it. (#19)

## 2.5.0 (2026-10-21)

- feat: Add the lock-closed reusable workflow, which locks closed issues and pull requests after a number of days with no activity. (#18)

## 2.4.1 (2026-10-20)

- refactor: Call the update-draft script directly, and pass the targets input straight to both bump steps. (#17)

## 2.4.0 (2026-10-19)

- refactor: Write typst.toml and CITATION.cff through the release-actions presets; callers list only their extra files. (#16)

## 2.3.1 (2026-10-19)

- refactor: Move the update of an existing draft into the update-draft action, with tests. (#15)

## 2.3.0 (2026-10-18)

- feat: Add the snapshot-refresh reusable workflow, which regenerates the visual goldens and lands them. (#14)
- feat: Add the dependency-update reusable workflow, which follows Typst and the listed packages and opens one pull request. (#14)

## 2.2.0 (2026-10-17)

- refactor: Rely on release-actions v1.3.0 for the App check and `after-bump`, and drop the steps that did this in the workflows. (#13)
- feat: The release commit now includes the files that `after-bump` creates, except files that `.gitignore` matches. Before, it included only tracked files. (#13)

## 2.1.0 (2026-10-17)

- refactor: Get tokens from the release-actions `token` action and push the version with its `land` action.
  The release commit is now `ci: release X [skip ci]`. (#12)
- refactor: Remove the `setup-git-user` action, which no workflow uses any more.
  The release-actions `token` action sets the same identity. (#12)

## 2.0.1 (2026-10-16)

- fix: The Typst Universe job fills the Typst package cache before it lints the archive, so a package with dependencies no longer fails there. (#9)

## 2.0.0 (2026-10-15)

- feat!: The Release workflow takes a `targets` input and bumps the version with mcanouil/release-actions, so a package no longer provides `tools/bump-version.sh`. (#8)
- feat!: Remove the `release-notes` action; use `mcanouil/release-actions/notes` instead. (#8)
- feat: The Release workflow takes an `after-bump` command, run after the bump and before the commit. (#8)

## 1.3.0 (2026-10-15)

- feat: Release notes now come from the changelog. (#7)

## 1.2.0 (2026-10-15)

- feat: Add the release and Typst Universe actions. (#4)
- feat: Add the reusable release and publish workflows. (#5)

## 1.1.0 (2026-10-14)

- feat: Add the reusable docs workflow. (#2)

## 1.0.0 (2026-10-14)

- feat: Initial release.
