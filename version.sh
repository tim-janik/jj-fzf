#!/usr/bin/env bash
# Dedicated to the Public Domain under the Unlicense: https://unlicense.org/UNLICENSE
set -Eeuo pipefail
export LC_ALL=C	# affects [a-z]

# .gitattributes: /version.sh export-subst text eol=lf
DESCRIBE='$Format:%(describe:match=v[0-9]*,exclude=*[!a-zA-Z0-9.-]*) %ci$'

# Unless hardcoded, use git fallback
! [[ "$DESCRIBE" =~ \$ ]] ||
  DESCRIBE=$(git -C "$(dirname "$0")" log -1 --format="${DESCRIBE:8:-1}" 2>/dev/null) ||
  DESCRIBE=" `date "+%Y-%m-%d %H:%M:%S %z"`"
# Split version and date
V=${DESCRIBE%% *} && D=${DESCRIBE#* }

# Strip ^v, ensure V, use +g<hash>
V=$(sed -E 's/^v//; s/-([0-9]+)-g([a-f0-9]+)$/-\1+g\2/' <<<"${V:-v0.0.0}")	# 1.2.3-45+g6789abc

# Packaging formats
while test $# -ne 0 ; do
  case "$1" in
    --deb|-deb|--rpm|-rpm)	# RPM and .deb sort like sort -V, so:	1.2.3~rc4.45+g6789abc
      V=$(sed -E 's/-([a-zA-Z])/~\1/; s/-([0-9]+\+)/.\1/' <<<"$V")
      ;;
    --docker|-docker)	# Docker tags cannot contain + so use:	1.2.3-rc4-45-g6789abc
      V=${V/+/-}
      ;;
    --go|-go|--npm|-npm)	# SemVer handling, which allows no .post suffixes
      # Given MAJOR.MINOR.MICRO[-PATCH+g<hash>] (no -rcN), semver packaging formats need
      # to increment MICRO and add -0. to express *after* .MICRO and *before* .MICRO+1
      if [[ $V =~ ^([0-9]+\.[0-9]+)\.([0-9]+)-([0-9]+\+g[a-f0-9]+)$ ]]; then	# 1.2.3-45+g6789abc
        V="${BASH_REMATCH[1]}.$((10#${BASH_REMATCH[2]} + 1))-0.${BASH_REMATCH[3]}"	# 1.2.4-0.45+g6789abc
      elif [[ $V =~ ^(.*)-([0-9]+\+g[a-f0-9]+)$ ]]; then
        # Turn -PATCH+g<hash> into .PATCH+g<hash>
        V="${BASH_REMATCH[1]}.${BASH_REMATCH[2]}"		# 1.2.3-rc4.45+g6789abc
      fi
      ;;
    --pypi|-pypi)	# Note, pip treats 1.2.3-45 as 1.2.3.post45
      # But PyPi cannot handle +g<hash>
      V="${V/+*/}"
      ;;
    -V)
      D="" ;;
    -D)
      V="" ;;
    --bake|-bake)	# Print this script with version $2 (default: current) and the date hardcoded
      V=${2:-$V}
      [[ $V =~ ^[0-9][a-zA-Z0-9.+_-]*$ ]] || { echo "$0: --bake requires a version without a leading v" >&2; exit 1; }
      sed "s|^DESCRIBE=.*|DESCRIBE='$V $D'|" "$0"
      exit 0 ;;
    *)	echo "$0: unknown option: $1" >&2 ;;
  esac
  shift
done

echo "$V${V:+${D:+ }}$D"
exit 0
