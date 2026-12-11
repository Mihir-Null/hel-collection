#!/usr/bin/env bash
# Run the hel-collection smoke tests in batch.
#
# Target packages and dependencies are taken from an Elpaca builds
# directory given by $HEL_DEPS; every package found there is put on the
# load path and its autoloads are loaded.  Mode files whose target package
# is not installed are skipped.  $HEL and $HEL_VUI name source checkouts
# of Hel and vui.el that take precedence over the ones in $HEL_DEPS.
# Extra arguments are passed to Emacs, e.g.:
#   test/run.sh --eval '(setq ert-batch-backtrace-right-margin 200)'
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
deps="${HEL_DEPS:-/home/user/_.emacs.d/var/elpaca/builds}"
hel="${HEL:-/home/user/hel}"
vui="${HEL_VUI:-}"
emacs="${EMACS:-emacs}"

# First, so the checkouts shadow the installed packages.
args=()
[ -d "$hel" ] && args+=(-L "$hel")
args+=(-L "$root")
[ -n "$vui" ] && [ -d "$vui" ] && args+=(-L "$vui")

if [ ! -d "$deps/dash" ]; then
  echo "test/run.sh: missing dependency: $deps/dash (set HEL_DEPS)" >&2
  exit 2
fi
for dir in "$deps"/*/; do
  case "$(basename "$dir")" in
    hel|hel-collection) ;;      # never the installed copies
    *) args+=(-L "${dir%/}") ;;
  esac
done

cd "$root"
HEL_DEPS="$deps" exec "$emacs" -Q --batch "${args[@]}" \
  -l test/hel-collection-test.el "$@" -f ert-run-tests-batch-and-exit
