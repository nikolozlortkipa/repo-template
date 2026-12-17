#!/usr/bin/env bash
# Applies safe repository settings with the GitHub CLI. Safe to run again.
#
#   .github/scripts/setup-repo.sh [owner/repo]   (defaults to the current repo)
#
# Needs `gh` logged in as a repo admin.
set -uo pipefail

repo="${1:-$(gh repo view --json nameWithOwner -q .nameWithOwner)}"
branch=$(gh api "repos/$repo" -q .default_branch)
echo "Setting up $repo (default branch: $branch)"

failed=0
try() {
  local what="$1"; shift
  if out=$("$@" 2>&1); then echo "  ok    $what"; else echo "  skip  $what: $(echo "$out" | tail -1)"; failed=1; fi
}

# Delete merged branches; keep security features on.
try "delete branch on merge" gh api -X PATCH "repos/$repo" -F delete_branch_on_merge=true
try "secret scanning + push protection" gh api -X PATCH "repos/$repo" --input - <<'JSON'
{"security_and_analysis": {
  "secret_scanning": {"status": "enabled"},
  "secret_scanning_push_protection": {"status": "enabled"}
}}
JSON
try "Dependabot alerts" gh api -X PUT "repos/$repo/vulnerability-alerts"
try "Dependabot security updates" gh api -X PUT "repos/$repo/automated-security-fixes"
try "private vulnerability reporting" gh api -X PUT "repos/$repo/private-vulnerability-reporting"

# Workflows get a read-only token by default and can't approve PRs.
try "read-only workflow token" gh api -X PUT "repos/$repo/actions/permissions/workflow" \
  -f default_workflow_permissions=read -F can_approve_pull_request_reviews=false
# Workflows from outside contributors wait for a maintainer's approval.
try "approve workflows from outside contributors" gh api -X PUT \
  "repos/$repo/actions/permissions/fork-pr-contributor-approval" -f approval_policy=all_external_contributors

# Size labels (the PR size workflow also creates them if they're missing).
while read -r name color desc; do
  try "label size/$name" gh label create "size/$name" --repo "$repo" --color "$color" --description "$desc" --force
done <<'LABELS'
XS 3cbf00 Under 10 changed lines
S 5d9801 10-49 changed lines
M fbca04 50-199 changed lines
L ff9500 200-499 changed lines
XL e4572e 500-999 changed lines
XXL b60205 1000+ changed lines
LABELS

# Branch ruleset on the default branch: no deletion, no force push, changes go through a PR,
# and the "ci" check from GitHub Actions must pass. Repo admins can bypass in an emergency.
ruleset=$(cat <<'JSON'
{
  "name": "Protect default branch",
  "target": "branch",
  "enforcement": "active",
  "conditions": {"ref_name": {"include": ["~DEFAULT_BRANCH"], "exclude": []}},
  "bypass_actors": [{"actor_id": 5, "actor_type": "RepositoryRole", "bypass_mode": "always"}],
  "rules": [
    {"type": "deletion"},
    {"type": "non_fast_forward"},
    {"type": "pull_request", "parameters": {
      "required_approving_review_count": 0,
      "dismiss_stale_reviews_on_push": true,
      "require_code_owner_review": false,
      "require_last_push_approval": false,
      "required_review_thread_resolution": true
    }},
    {"type": "required_status_checks", "parameters": {
      "strict_required_status_checks_policy": false,
      "required_status_checks": [{"context": "ci", "integration_id": 15368}]
    }}
  ]
}
JSON
)
id=$(gh api "repos/$repo/rulesets" -q '.[] | select(.name == "Protect default branch") | .id' 2>/dev/null | head -1)
if [[ -n "$id" ]]; then
  try "branch ruleset (updated)" gh api -X PUT "repos/$repo/rulesets/$id" --input - <<<"$ruleset"
else
  try "branch ruleset (created)" gh api -X POST "repos/$repo/rulesets" --input - <<<"$ruleset"
fi

if (( failed )); then
  echo "Done. Some settings were skipped (often a plan limit on private repos); see above."
else
  echo "Done."
fi
