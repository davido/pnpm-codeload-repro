#!/bin/bash
# Reproduce the darwin/linux pnpm-lock divergence for gerrit change 611501.
# Run on the Linux box. Requires: git, node (any recent), npx, network.
#
# Isolates pnpm from Bazel/rules_js: if plain `pnpm import` already
# diverges from the darwin-generated committed lock, the bug is pnpm's;
# the diff printed at the end is the body of the upstream report.
set -euo pipefail

PNPM_VERSION=10.34.5   # what rules_js 3.2.3 bundles (last 10.x in its table)

WORK=$(mktemp -d /tmp/pnpm-repro.XXXXXX)
echo ">>> workdir: $WORK"
cd "$WORK"
git init -q gerrit && cd gerrit
git fetch -q --depth=1 https://gerrit.googlesource.com/gerrit refs/changes/01/611501/1
git checkout -q FETCH_HEAD -- polygerrit-ui/app
cd polygerrit-ui/app
cp pnpm-lock.yaml pnpm-lock.committed.yaml

echo ">>> environment:"
uname -srm
node --version
npx -y pnpm@${PNPM_VERSION} --version

echo ">>> running plain pnpm import..."
npx -y pnpm@${PNPM_VERSION} import

echo ">>> diff committed (darwin-generated) vs linux-generated:"
if diff -u pnpm-lock.committed.yaml pnpm-lock.yaml; then
    echo "IDENTICAL: plain pnpm is deterministic across OS."
    echo "=> the divergence is introduced by the rules_js update machinery;"
    echo "   file against aspect-build/rules_js, not pnpm."
else
    echo "DIVERGED: plain pnpm import is platform-dependent."
    echo "=> file against pnpm/pnpm with the diff above; mention pnpm ${PNPM_VERSION},"
    echo "   the gitHosted schema from 10.34.1, and that macOS reproduces the"
    echo "   committed lock byte-identically with the same version."
fi
