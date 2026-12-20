#!/bin/sh
# Apply this fork's DMS patch series (patches/*.patch, in file name order) to
# another DMS tree: a source checkout or an installed shell directory.
#
# Every change is rehearsed on a temporary copy of the files the series
# touches, so a series that does not fit leaves the target untouched. The
# script finds out how many patches of the series are applied already, which
# makes it safe to run again (for example after the series gained a patch).
#
# Run with --help for usage.

set -eu

me=${0##*/}
here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
patchdir=$here/patches

usage() {
	cat <<EOF
Usage: $me [--check | --revert] TARGET

Apply the DMS patch series in
  $patchdir
to TARGET, which is either
  - a DMS source tree: the repository root, containing quickshell/shell.qml, or
  - an installed DMS shell directory containing shell.qml, for example
    /usr/share/quickshell/dms (needs root) or ~/.config/quickshell/dms.

  (no option)  apply the patches that are not applied yet, in order
  --check      only report how many patches are applied and whether the
               rest would apply; changes nothing
  --revert     take the applied patches back out, newest first

A dms binary with the embedded shell (the withshell Go build tag) has no
shell directory on disk: patch a copy of quickshell/ from the same DMS
release and start DMS with 'dms run -c DIR' (or DMS_SHELL_DIR=DIR), or patch
the source tree and rebuild. Restart DMS after patching a shell directory.
EOF
	exit "$1"
}

mode=apply
case ${1:-} in
--check)
	mode=check
	shift
	;;
--revert)
	mode=revert
	shift
	;;
-h | --help)
	usage 0
	;;
-*)
	usage 2
	;;
esac
[ $# -eq 1 ] || usage 2

if ! command -v git >/dev/null 2>&1; then
	echo "$me: git is required (it applies the patches)" >&2
	exit 1
fi

if ! target=$(CDPATH='' cd -- "$1" 2>/dev/null && pwd); then
	echo "$me: $1: no such directory" >&2
	exit 1
fi

# Patches carry repository paths (quickshell/...); an installed shell
# directory is the quickshell/ directory itself, one level further in.
if [ -f "$target/quickshell/shell.qml" ]; then
	strip=1
elif [ -f "$target/shell.qml" ]; then
	strip=2
else
	echo "$me: $1 is neither a DMS source tree nor a DMS shell directory" >&2
	exit 1
fi

# The series as newline-separated file names; they contain no blanks.
series=
for file in "$patchdir"/*.patch; do
	[ -f "$file" ] || continue
	series="$series${file##*/}
"
done
count=$(printf '%s' "$series" | grep -c .) || true
if [ "$count" -eq 0 ]; then
	echo "$me: no patches in $patchdir" >&2
	exit 1
fi

nth() {
	printf '%s' "$series" | sed -n "$1p"
}

# Runs git apply inside directory $1. The ceiling keeps git from taking an
# unrelated repository above that directory as the root of the paths.
apply_in() {
	(
		cd "$1" || exit 1
		shift
		GIT_CEILING_DIRECTORIES=$(dirname -- "$PWD") git apply -p"$strip" "$@"
	)
}

# Files the series touches, relative to the target.
touched() {
	(
		cd "$patchdir"
		# shellcheck disable=SC2046 # file names contain no blanks
		sed -n -e 's#^--- a/##p' -e 's#^+++ b/##p' $(printf '%s' "$series")
	) | cut -d/ -f"$strip"- | sort -u
}

# Succeeds when patches $2..$3 (1-based, inclusive) apply to a copy of the
# target, in order for "forward" and newest first for "reverse". A failing
# forward patch is left in $failed.
simulate() {
	scratch=$(mktemp -d "${TMPDIR:-/tmp}/dms-patch.XXXXXX")
	touched | while IFS= read -r path; do
		[ -f "$target/$path" ] || continue
		mkdir -p "$scratch/$(dirname -- "$path")"
		cp -p "$target/$path" "$scratch/$path"
	done
	result=0
	if [ "$1" = reverse ]; then
		step=$3
		while [ "$step" -ge "$2" ]; do
			if ! apply_in "$scratch" --reverse "$patchdir/$(nth "$step")" 2>/dev/null; then
				result=1
				break
			fi
			step=$((step - 1))
		done
	else
		step=$2
		while [ "$step" -le "$3" ]; do
			if ! apply_in "$scratch" "$patchdir/$(nth "$step")" 2>/dev/null; then
				failed=$(nth "$step")
				result=1
				break
			fi
			step=$((step + 1))
		done
	fi
	rm -rf "$scratch"
	return "$result"
}

# How many patches, counted from the first, the target already carries.
applied_count() {
	k=$count
	while [ "$k" -gt 0 ]; do
		if simulate reverse 1 "$k"; then
			break
		fi
		k=$((k - 1))
	done
	echo "$k"
}

applied=$(applied_count)
failed=

case $mode in
check)
	echo "$applied of $count patches are applied to $target"
	if [ "$applied" -lt "$count" ]; then
		if simulate forward $((applied + 1)) "$count"; then
			echo "the remaining $((count - applied)) apply cleanly"
		else
			echo "$failed does not apply" >&2
			exit 1
		fi
	fi
	;;
apply)
	if [ "$applied" -eq "$count" ]; then
		echo "all $count patches are already applied"
		exit 0
	fi
	if ! simulate forward $((applied + 1)) "$count"; then
		echo "$me: $failed does not apply to $target; nothing was changed" >&2
		exit 1
	fi
	step=$((applied + 1))
	while [ "$step" -le "$count" ]; do
		name=$(nth "$step")
		if ! apply_in "$target" "$patchdir/$name"; then
			echo "$me: applying $name failed; run $me --revert $1 to undo the rest" >&2
			exit 1
		fi
		echo "applied $name"
		step=$((step + 1))
	done
	;;
revert)
	if [ "$applied" -eq 0 ]; then
		echo "no patches of this series are applied"
		exit 0
	fi
	step=$applied
	while [ "$step" -ge 1 ]; do
		name=$(nth "$step")
		if ! apply_in "$target" --reverse "$patchdir/$name"; then
			echo "$me: reverting $name failed" >&2
			exit 1
		fi
		echo "reverted $name"
		step=$((step - 1))
	done
	;;
esac
