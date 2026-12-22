#!/bin/bash
# Read-only overview of the user's own GitHub and GitLab repositories.
# Works with macOS bash 3.2. Needs gh, glab (both logged in) and jq.
set -u -o pipefail

tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
since=$(date -v-12m +%Y-%m-%d 2>/dev/null || date -d '12 months ago' +%Y-%m-%d)
fail() { echo "!! INCOMPLETE: $1"; }

GH_USER=$(gh api user --jq .login) || { fail "GitHub login"; GH_USER=""; }

gh_prs() { # $1 = extra search qualifier
  gh api graphql -f q="is:pr is:open archived:false user:$GH_USER $1" -f query='
    query($q:String!){search(query:$q,type:ISSUE,first:100){issueCount nodes{... on PullRequest{
      url title isDraft mergeable author{login} reviewThreads(first:50){nodes{isResolved}}
      commits(last:1){nodes{commit{statusCheckRollup{state}}}}}}}}' --jq '.data.search
    | (if .issueCount > 100 then "!! INCOMPLETE: \(.issueCount) PRs, first 100 shown" else empty end),
      (.nodes[] | [(.commits.nodes[0].commit.statusCheckRollup.state // "NONE"), .mergeable,
        "threads=\([.reviewThreads.nodes[] | select(.isResolved | not)] | length)",
        (if .isDraft then "draft" else "-" end), .author.login, .title, .url] | @tsv)'
}

# Latest run of every workflow on the default branch; prints only the failed ones.
gh_runs() {
  gh api "repos/$1/actions/runs?branch=$2&per_page=50" --jq '[.workflow_runs[]
    | select(.event != "pull_request")] | group_by(.workflow_id)[] | max_by(.created_at)
    | select(.conclusion == "failure" or .conclusion == "timed_out" or .conclusion == "startup_failure")
    | [.repository.full_name, .name, .created_at[:10], .html_url] | @tsv' 2>/dev/null \
    || echo "!! INCOMPLETE: runs of $1"
}

gl_project() { # id, path, default branch
  set -o pipefail # not inherited by the bash that xargs starts
  glab api "projects/$1/merge_requests?state=opened&per_page=100" 2>/dev/null </dev/null \
    | jq -r '.[] | ["MR", .detailed_merge_status, .author.username, .title, .web_url] | @tsv' \
    || echo "!! INCOMPLETE: merge requests of $2"
  glab api "projects/$1/pipelines?ref=$3&per_page=1" 2>/dev/null </dev/null \
    | jq -r '.[] | select(.status == "failed") | ["FAILED", .updated_at[:10], .web_url] | @tsv' \
    || echo "!! INCOMPLETE: pipelines of $2"
}
export -f gh_runs gl_project

if [ -n "$GH_USER" ]; then
  echo "## GitHub: open PRs (CI, mergeable, unresolved threads, draft, author, title, url)"
  gh_prs "" || fail "GitHub PRs"
  gh_prs "fork:only" || fail "GitHub PRs in forks"

  echo; echo "## GitHub: failed latest run on the default branch"
  # Old forks are only bookmarks; forks pushed in the last 12 months are active work.
  if gh repo list "$GH_USER" --limit 300 --no-archived --json nameWithOwner,defaultBranchRef,isFork,pushedAt \
    --jq '.[] | select(.defaultBranchRef.name != "")
      | select((.isFork | not) or (.pushedAt > "'"$since"'")) | "\(.nameWithOwner) \(.defaultBranchRef.name)"' >"$tmp/gh"; then
    xargs -P 6 -L 1 bash -c 'gh_runs "$0" "$1"' <"$tmp/gh"
  else fail "GitHub repository list"; fi

  echo; echo "## GitHub: open Dependabot alerts (repositories with alerts enabled)"
  gh api graphql --paginate -f query='query($endCursor:String){viewer{repositories(first:100,after:$endCursor,
    ownerAffiliations:OWNER,isArchived:false){pageInfo{hasNextPage endCursor} nodes{nameWithOwner
    vulnerabilityAlerts(first:100,states:OPEN){totalCount nodes{securityVulnerability{severity}}}}}}}' \
    --jq '.data.viewer.repositories.nodes[] | select(.vulnerabilityAlerts.totalCount > 0)
      | [.nameWithOwner, .vulnerabilityAlerts.totalCount, ([.vulnerabilityAlerts.nodes[].securityVulnerability.severity]
      | group_by(.) | map("\(.[0])=\(length)") | join(" "))] | @tsv' || fail "Dependabot alerts"

  echo; echo "## GitHub: open issues"
  gh search issues --owner "$GH_USER" --state open --limit 100 --json title,url \
    --jq '.[] | [.title, .url] | @tsv' || fail "GitHub issues"
fi

echo; echo "## GitLab: open MRs and failed default-branch pipelines (owned projects active in the last 12 months)"
if glab api "projects?owned=true&archived=false&per_page=100&order_by=last_activity_at&last_activity_after=${since}T00:00:00Z" \
  | jq -r '.[] | select(.default_branch != null) | "\(.id) \(.path_with_namespace) \(.default_branch)"' >"$tmp/gl"; then
  xargs -P 6 -L 1 bash -c 'gl_project "$0" "$1" "$2"' <"$tmp/gl"
else fail "GitLab projects"; fi
