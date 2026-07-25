#!/bin/bash
# Demonstrates: `pnpm import` output for git-hosted tarballs depends on the
# local store state. Two imports on the SAME machine with the SAME pnpm
# version and SAME inputs produce DIFFERENT lockfiles:
#
#   cold store  -> resolution gains  integrity: sha512-...
#   warm store  -> integrity is omitted (and stripped if present)
#
# Requires: node + npx, network.
set -euo pipefail

PNPM_VERSION=${PNPM_VERSION:-10.34.5}

echo ">>> environment:"
uname -srm
node --version
npx -y pnpm@${PNPM_VERSION} --version

run_import() { # $1 = HOME to use, $2 = output file
    rm -rf node_modules pnpm-lock.yaml
    HOME="$1" XDG_DATA_HOME="$1/.data" XDG_CACHE_HOME="$1/.cache" \
        XDG_STATE_HOME="$1/.state" npx -y pnpm@${PNPM_VERSION} import
    cp pnpm-lock.yaml "$2"
}

COLD_HOME=$(mktemp -d)
echo ">>> import #1: COLD store ($COLD_HOME)"
run_import "$COLD_HOME" pnpm-lock.cold.yaml

echo ">>> import #2: WARM store (same HOME again, store now populated)"
run_import "$COLD_HOME" pnpm-lock.warm.yaml

echo ">>> diff cold vs warm (same machine, same pnpm ${PNPM_VERSION}):"
if diff -u pnpm-lock.cold.yaml pnpm-lock.warm.yaml; then
    echo "IDENTICAL (bug not reproduced)"
else
    echo ""
    echo "DIVERGED: lockfile content depends on store temperature."
fi
