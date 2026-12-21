#!/usr/bin/env bash
# This Source Code Form is licensed MPL-2.0: http://mozilla.org/MPL/2.0
set -Eeuo pipefail #-x
SCRIPTNAME="${BASH_SOURCE[0]##*/}"
die() { echo "$SCRIPTNAME: **ERROR**: ${*:-aborting}" >&2; exit 127; }
JJAM="$(readlink -f "${BASH_SOURCE[0]%/*}")/jj-am.sh"

# Sandbox without user config
T="$(mktemp -d)" && trap "rm -rf '$T'" 0
unset "${!JJ_@}" "${!GIT_@}" EDITOR VISUAL
export HOME="$T" JJ_CONFIG="$T/jj.toml" GIT_CONFIG_NOSYSTEM=1
printf '%s\n' '[user]' 'name = "Test User"' 'email = "test@jj-am.invalid"' > "$JJ_CONFIG"

# Make a patch with git
git init -q "$T/git" && cd "$T/git"
echo one > a.txt && git add a.txt
git -c user.name=Base -c user.email=base@x.invalid commit -qm base
echo two > a.txt
git -c user.name='Ann Author' -c user.email=ann@x.invalid commit -qam 'change a' -m 'body text'
git format-patch -q -1 -o "$T" HEAD

# Apply it with jj-am.sh
jj git init "$T/jj" 2> /dev/null
cd "$T/jj"
echo one > a.txt
"$JJAM" "$T"/0001-*.patch > /dev/null 2>&1
OUT="$(jj log --no-graph -r @ -T 'author.name() ++ "|" ++ author.email() ++ "|" ++ description')"
test "$OUT" == $'Ann Author|ann@x.invalid|change a\n\nbody text' || die "unexpected commit: $OUT"
test "$(cat a.txt)" == two || die "patch not applied"
echo "  OK      $SCRIPTNAME"
