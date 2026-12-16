#!/usr/bin/env bash
# Lists the external skills of .bundle.yaml whose upstream path changed in the
# last DAYS days (default 7), as markdown on stdout. Prints nothing when none
# changed. Needs gh (with GH_TOKEN) and yq.
set -euo pipefail

days="${DAYS:-7}"
bundle_file="${1:-.bundle.yaml}"
since="$(date -u -d "-${days} days" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null ||
  date -u -v "-${days}d" +%Y-%m-%dT%H:%M:%SZ)"

skill_sources() {
  yq -r '.bundles[].skills[] | select(.url) | .url + " " + .path' "$bundle_file" | sort -u
}

repo_changed() {
  local repo="$1" count
  count="$(gh api "repos/${repo}/commits?since=${since}&per_page=1" --jq 'length')" || return 2
  [[ "$count" -gt 0 ]]
}

# Prints one table row for the skill at path, or nothing if it did not change.
path_row() {
  local repo="$1" path="$2" shas count latest
  if ! shas="$(gh api --paginate "repos/${repo}/commits?path=${path}&since=${since}&per_page=100" \
    --jq '.[].sha')"; then
    echo "| \`${path##*/}\` | :warning: could not fetch the commits of \`${path}\` | | |"
    return
  fi
  [[ -z "$shas" ]] && return
  count="$(wc -l <<<"$shas" | tr -d ' ')"
  latest="$(head -n 1 <<<"$shas")"
  echo "| \`${path##*/}\` | ${count} | [\`${latest:0:7}\`](https://github.com/${repo}/commit/${latest}) |" \
    "[history](https://github.com/${repo}/commits/HEAD/${path}) |"
}

repo_section() {
  local repo="$1"
  shift
  local rows="" path
  for path in "$@"; do
    rows+="$(path_row "$repo" "$path")"$'\n'
  done
  rows="$(sed '/^$/d' <<<"$rows")"
  [[ -z "$rows" ]] && return
  printf '### [%s](https://github.com/%s)\n\n' "$repo" "$repo"
  printf '| Skill | Commits | Latest | Changes |\n|-------|---------|--------|---------|\n'
  printf '%s\n\n' "$rows"
}

report_body() {
  local repo current="" paths=() path
  while read -r repo path; do
    if [[ "$repo" != "$current" && -n "$current" ]]; then
      repo_section_if_changed "$current" "${paths[@]}"
      paths=()
    fi
    current="$repo"
    paths+=("$path")
  done < <(skill_sources)
  [[ -n "$current" ]] && repo_section_if_changed "$current" "${paths[@]}"
  return 0
}

repo_section_if_changed() {
  local repo="$1" status=0
  repo_changed "$repo" || status=$?
  # shellcheck disable=SC2016 # markdown backticks, not an expansion
  case "$status" in
    0) repo_section "$@" ;;
    2) printf '### %s\n\n:warning: Could not fetch the commits of `%s`.\n\n' "$repo" "$repo" ;;
  esac
}

body="$(report_body)"
[[ -z "$body" ]] && exit 0

cat <<EOF
## Upstream changes to bundle skills

Bundle skills are not pinned, so these changes already reach users. Review them, for example with the
\`skill-scanner\` skill, and remove a skill from its bundle if a change is unwanted. Window: the last ${days} days,
since ${since}.

${body}
EOF
