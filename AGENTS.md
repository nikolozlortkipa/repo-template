# Agent guide

Read this before changing anything in this repository. It covers how to contribute here.

## This project

<!-- Fill this in for each project: what it is, how to run it, and anything an agent must not touch. -->

- Basic checks: `.github/scripts/ci.sh`. CI runs the same script on every PR.

## Workflow

- Branch off `main`. Never push to `main` directly; every change goes through a pull request.
- Keep each PR to one change. Unrelated fixes go in their own PR.
- Commit messages: a short imperative subject ("Add login page", "Fix crash on empty list").
- Run `.github/scripts/ci.sh` before you push, and fix what fails. Don't skip, disable or
  weaken a check, test or workflow to get a PR through.

## Tests

- When you add something a test can cover, add or update tests in the same PR. That includes
  new logic, a new function, endpoint or command, or a bug fix (add a test that would have caught it).
- Use the test setup the project already has. Add a test framework only if there is none and the
  change needs one.
- Copy, styling and config-only changes usually don't need tests.
- If you change behavior that existing tests cover, update those tests rather than deleting them.

## Pull requests

Use `.github/pull_request_template.md`. Keep the body short and simple:

- **What changed**: what is new or different, in plain words. Don't explain what each file or
  function does; the diff shows that.
- **Screenshots**: if you added UI, include a screenshot. If you changed UI, include before
  and after screenshots. Leave the section out if the UI didn't change.
- No task lists or checklists (`- [ ]`) in PR or issue bodies.
- Link the issue it fixes with `Closes #123` when there is one.
- Size labels (`size/XS` to `size/XXL`) are added automatically. Don't add them yourself.

### Screenshots when you can't attach images

The GitHub API and `gh` CLI can't attach images to a PR. One option is a gist (just a
suggestion; any stable image URL works). `gh gist create` rejects binary files, so create the
gist with a text file and push the images with git:

```sh
echo "Screenshots for PR" > README.md
url=$(gh gist create README.md | tail -1)          # https://gist.github.com/<user>/<id>
git clone "$url.git" /tmp/shots && cp before.png after.png /tmp/shots/
git -C /tmp/shots add . && git -C /tmp/shots commit -m "Add screenshots" && git -C /tmp/shots push
gh api "gists/${url##*/}" --jq '.files[] | .raw_url'   # use these URLs in the PR body
```

Then use `![after](<raw_url>)` in the PR body.

## Issues

Use the templates in `.github/ISSUE_TEMPLATE/`. Say what is wrong or what should change, and
why. Add a screenshot when it's something visible. No task lists.

## Safety

- Never commit secrets, tokens, `.env` files or credentials. Use the CI secret store or a local
  untracked file.
- Don't change `.github/workflows/`, branch rules or repository settings unless the task asks for it.
- In workflows, never check out or run PR code in a job that has write permissions or secrets
  (`pull_request_target`, `workflow_run`).
- Pin third-party GitHub Actions to a full commit SHA.
- Add a dependency only when it is needed, and prefer well-maintained ones.
