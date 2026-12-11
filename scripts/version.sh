#!/usr/bin/env bash
# The one place the version rule lives.
#
# Sourced by scripts/release.sh and scripts/changelog.sh, and run by
# .github/workflows/release.yml. Run directly:
#
#   version.sh validate X.Y.Z   exit 0 when the version is valid
#   version.sh branch           print the default branch of origin
#
# A version is X.Y.Z with an optional prerelease suffix: 2.8.0, 2.8.0-rc.1.
# The Makefile owns the build number derivation.

# The version core, so a heading pattern can wrap it in brackets.
VERSION_CORE_RE='[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?'
VERSION_RE="^${VERSION_CORE_RE}$"

# Print the default branch of origin: the remote HEAD, then main, then master.
default_branch() {
	local branch candidate
	branch="$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || true)"
	branch="${branch#origin/}"
	if [[ -z "$branch" ]]; then
		for candidate in main master; do
			if git rev-parse -q --verify "refs/remotes/origin/$candidate" >/dev/null; then
				branch="$candidate"
				break
			fi
		done
	fi
	[[ -n "$branch" ]] || return 1
	printf '%s\n' "$branch"
}

# Succeeds when version $1 is above version $2, prerelease rules as semver.
semver_gt() {
	local a="$1" b="$2" a_core b_core a_pre b_pre
	a_core="${a%%-*}"
	b_core="${b%%-*}"
	a_pre=""
	b_pre=""
	[[ "$a" == *-* ]] && a_pre="${a#*-}"
	[[ "$b" == *-* ]] && b_pre="${b#*-}"

	local IFS=.
	local -a a_parts b_parts
	read -r -a a_parts <<<"$a_core"
	read -r -a b_parts <<<"$b_core"
	local i
	for i in 0 1 2; do
		if ((10#${a_parts[$i]:-0} > 10#${b_parts[$i]:-0})); then return 0; fi
		if ((10#${a_parts[$i]:-0} < 10#${b_parts[$i]:-0})); then return 1; fi
	done
	[[ -z "$a_pre" && -n "$b_pre" ]] && return 0
	[[ -n "$a_pre" && -z "$b_pre" ]] && return 1
	[[ -z "$a_pre" && -z "$b_pre" ]] && return 1
	# Compare prerelease identifiers one by one, per semver: numeric
	# identifiers compare numerically, alphanumeric ones lexically,
	# numeric sorts below alphanumeric, and a shorter list sorts below
	# a longer one when every shared identifier is equal.
	local -a a_ids b_ids
	read -r -a a_ids <<<"$a_pre"
	read -r -a b_ids <<<"$b_pre"
	local j a_id b_id
	for ((j = 0; j < ${#a_ids[@]} || j < ${#b_ids[@]}; j++)); do
		if [[ $j -ge ${#a_ids[@]} ]]; then return 1; fi
		if [[ $j -ge ${#b_ids[@]} ]]; then return 0; fi
		a_id="${a_ids[$j]}"
		b_id="${b_ids[$j]}"
		if [[ "$a_id" == "$b_id" ]]; then continue; fi
		if [[ "$a_id" =~ ^[0-9]+$ && "$b_id" =~ ^[0-9]+$ ]]; then
			if ((10#$a_id > 10#$b_id)); then return 0; fi
			if ((10#$a_id < 10#$b_id)); then return 1; fi
			continue
		fi
		if [[ "$a_id" =~ ^[0-9]+$ ]]; then return 1; fi
		if [[ "$b_id" =~ ^[0-9]+$ ]]; then return 0; fi
		if LC_ALL=C test "$a_id" \> "$b_id"; then return 0; fi
		return 1
	done
	return 1
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
	case "${1:-}" in
	validate)
		version="${2:-}"
		[[ -n "$version" && "$version" =~ $VERSION_RE ]] || {
			echo "error: the version \"$version\" is not X.Y.Z with an optional prerelease suffix" >&2
			exit 1
		}
		;;
	branch)
		default_branch || {
			echo "error: the default branch is unknown; run git fetch origin first" >&2
			exit 1
		}
		;;
	*)
		echo "usage: $(basename "$0") validate X.Y.Z | branch" >&2
		exit 2
		;;
	esac
fi
