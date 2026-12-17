# repo-template

A starting point for any GitHub repository, whatever the language. It sets up safe defaults and
an easy way to contribute, for people and for coding agents.

## What's included

| | |
| --- | --- |
| **CI** | `.github/workflows/ci.yml` runs `.github/scripts/ci.sh` on every PR and push to `main`. It finds the stack (Node/Bun, Python, Go, Rust, or a Makefile) and runs lint, typecheck, test and build where they exist. |
| **Size labels** | Every PR gets `size/XS` to `size/XXL` from its changed lines, lockfiles excluded. Fork PRs too: the label is applied by a `workflow_run` job that never runs PR code. |
| **Simple templates** | Bug and feature issue templates and a PR template: what changed, plus screenshots for new UI or before/after for changed UI. No task lists. |
| **Agent guides** | `AGENTS.md` (Codex and others) and `CLAUDE.md` (Claude Code, imports AGENTS.md): how to contribute, when to add tests, how to share screenshots through a gist. |
| **Safety** | `SECURITY.md`, `CODEOWNERS`, Dependabot for Actions, actions pinned to commit SHAs, read-only workflow tokens, and `setup-repo.sh` for repository settings. |

`setup-repo.sh` turns on: a ruleset for the default branch (PRs required, `ci` check must pass,
no force push or deletion, admins can bypass), secret scanning with push protection, Dependabot
alerts and security updates, private vulnerability reporting, read-only workflow tokens,
maintainer approval for workflows from outside contributors, auto-delete of merged branches, and
the size labels.

## New repository

```sh
gh repo create my-project --public --template nikolozlortkipa/repo-template --clone
cd my-project
.github/scripts/setup-repo.sh
```

Then replace this README, fill in "This project" in `AGENTS.md`, and check `.github/CODEOWNERS`.

## Existing repository

From the repository's root:

```sh
curl -fsSL https://raw.githubusercontent.com/nikolozlortkipa/repo-template/main/.github/scripts/sync-template.sh | bash
.github/scripts/setup-repo.sh
```

Existing files are kept. To pull later template changes, run
`.github/scripts/sync-template.sh --force` and review the diff before committing.

## Run the checks locally

```sh
.github/scripts/ci.sh            # with what's already installed
.github/scripts/ci.sh --install  # install dependencies first, like CI
```

