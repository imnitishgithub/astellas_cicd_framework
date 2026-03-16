#!/usr/bin/env bash
set -euo pipefail

# Validates that the current release tag follows calver format and is newer
# than the latest existing release tag in the same namespace.
#
# Usage:
#   validate_release_tag.sh <source_branch> [project_path]
#
# Examples:
#   validate_release_tag.sh refs/tags/release/20260301.1
#   validate_release_tag.sh refs/tags/release/alpha/20260301.1 alpha

source_branch="${1:-}"
project_path="${2:-}"

if [[ -z "${source_branch}" ]]; then
  echo "ERROR: source_branch argument is required." >&2
  exit 1
fi

# Strip refs/tags/ prefix
tag="${source_branch#refs/tags/}"

# Extract the calver portion (last segment after final /)
calver="${tag##*/}"

# ── Format validation ──────────────────────────────────────────────────
# Expected: YYYYMMDD.N where N >= 1
if [[ ! "${calver}" =~ ^([0-9]{8})\.([0-9]+)$ ]]; then
  echo "##vso[task.logissue type=error]Invalid tag format: ${tag}. Expected release/YYYYMMDD.N (e.g. release/20260301.1)"
  exit 1
fi

tag_date="${BASH_REMATCH[1]}"
tag_seq="${BASH_REMATCH[2]}"

# Validate date components
year="${tag_date:0:4}"
month="${tag_date:4:2}"
day="${tag_date:6:2}"

if (( month < 1 || month > 12 )); then
  echo "##vso[task.logissue type=error]Invalid month ${month} in tag ${tag}"
  exit 1
fi

if (( day < 1 || day > 31 )); then
  echo "##vso[task.logissue type=error]Invalid day ${day} in tag ${tag}"
  exit 1
fi

# Validate sequence is >= 1
if (( tag_seq < 1 )); then
  echo "##vso[task.logissue type=error]Sequence number must be >= 1, got ${tag_seq} in tag ${tag}"
  exit 1
fi

echo "Tag format valid: date=${year}-${month}-${day} seq=${tag_seq}"

# ── Ordering validation ────────────────────────────────────────────────
# Determine the tag prefix to scope comparison (handles multi-project)
#   release/20260301.1       → prefix = release
#   release/alpha/20260301.1 → prefix = release/alpha
prefix="${tag%/*}"

# Find the latest existing tag at the correct depth under the prefix.
# git's glob * matches across / boundaries, so we filter to direct children only.
# --sort=-version:refname handles numeric sorting (e.g. .10 > .9)
latest_tag="$(git tag --list "${prefix}/*" --sort=-version:refname | while IFS= read -r t; do
  suffix="${t#"${prefix}/"}"
  # Skip nested tags (e.g. release/alpha/... when prefix is release)
  [[ "${suffix}" == */* ]] && continue
  echo "${t}"
  break
done)"

if [[ -z "${latest_tag}" || "${latest_tag}" == "${tag}" ]]; then
  echo "First release under ${prefix}/ — ordering check skipped."
  exit 0
fi

latest_calver="${latest_tag##*/}"

if [[ ! "${latest_calver}" =~ ^([0-9]{8})\.([0-9]+)$ ]]; then
  echo "WARNING: Latest existing tag ${latest_tag} does not follow calver format — skipping ordering check." >&2
  exit 0
fi

latest_date="${BASH_REMATCH[1]}"
latest_seq="${BASH_REMATCH[2]}"

if (( tag_date > latest_date )); then
  echo "Ordering valid: ${tag} is newer than ${latest_tag} (newer date)."
elif (( tag_date == latest_date && tag_seq > latest_seq )); then
  echo "Ordering valid: ${tag} is newer than ${latest_tag} (same date, higher sequence)."
else
  echo "##vso[task.logissue type=error]Tag ${tag} is not newer than existing ${latest_tag}. Use a date >= ${latest_date} with a higher sequence number."
  exit 1
fi
