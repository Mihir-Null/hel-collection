#!/usr/bin/env bash
# Byte-compile hel-collection in a temporary copy, so no .elc files land
# in the checkout.
#
# Prints the compiler warnings and fails on a compilation error.  A mode
# file whose target package is not in $HEL_DEPS still compiles, with
# "not known to be defined" warnings for that package's functions.
# $HEL_DEPS, $HEL and $EMACS are as in test/run.sh.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
deps="${HEL_DEPS:-}"
if [ -z "$deps" ]; then
  for dir in "$HOME/.emacs.d/elpaca/builds" \
             "$HOME/.emacs.d/var/elpaca/builds" \
             "${XDG_CONFIG_HOME:-$HOME/.config}/emacs/elpaca/builds" \
             "${XDG_CONFIG_HOME:-$HOME/.config}/emacs/var/elpaca/builds"; do
    if [ -d "$dir" ]; then deps="$dir"; break; fi
  done
fi
hel="${HEL:-$(dirname "$root")/hel}"
emacs="${EMACS:-emacs}"

if [ ! -d "$deps/dash" ]; then
  echo "test/compile.sh: missing dependency: $deps/dash (set HEL_DEPS)" >&2
  exit 2
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cp "$root"/hel-collection.el "$tmp"/
cp -R "$root"/modes "$tmp"/

args=()
[ -d "$hel" ] && args+=(-L "$hel")
args+=(-L "$tmp")
for dir in "$deps"/*/; do
  case "$(basename "$dir")" in
    hel|hel-collection) ;;      # never the installed copies
    *) args+=(-L "${dir%/}") ;;
  esac
done

cd "$tmp"
"$emacs" -Q --batch "${args[@]}" \
  -f batch-byte-compile hel-collection.el modes/*/*.el
