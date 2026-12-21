#!/usr/bin/env bash
# This Source Code Form is licensed MPL-2.0: http://mozilla.org/MPL/2.0
set -Eeuo pipefail #-x

# File hash *before* editing
PREHASH="$(sha256sum "$1" 2>/dev/null)"

# Determine original editor like jj does, ui.editor can be a string or an array
test -n "${JJFZF_EDITOR-}" && export JJ_EDITOR="$JJFZF_EDITOR" || unset JJ_EDITOR
EDITOR_CMD="$(jj --no-pager --ignore-working-copy config get ui.editor)"
if [[ "$EDITOR_CMD" == \[* ]] ; then
  mapfile -t -d '' EDITOR_ARGS < <(jj --no-pager --ignore-working-copy config list ui.editor -T 'value.as_string_list().join("\0")')
else
  read -r -a EDITOR_ARGS <<< "$EDITOR_CMD"
fi

# Edit files
ERR=0
"${EDITOR_ARGS[@]}" "$@" || ERR=$?

# Report "no-edit" as error
if test $ERR == 0 ; then
  POSTHASH="$(sha256sum "$1" 2>/dev/null)"
  test "$PREHASH" == "$POSTHASH" &&
    ERR=1
fi

exit $ERR
