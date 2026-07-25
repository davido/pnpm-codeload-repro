# pnpm import: git-hosted tarball lockfile depends on store state

`pnpm import` is not deterministic for git-hosted tarball dependencies
(`codeload.github.com`, `gitHosted: true`): with the same pnpm version
and the same inputs, the emitted `pnpm-lock.yaml` differs depending on
whether the tarball is already in the local content-addressable store.

| store state | resolution for codeload tarballs                  |
|-------------|---------------------------------------------------|
| cold        | `{gitHosted: true, integrity: sha512-..., tarball: ...}` |
| warm        | `{gitHosted: true, tarball: ...}` (integrity stripped)   |

Run `./import.sh`: it performs two imports back to back in the same
fresh `HOME` — the first (cold) and the second (warm, store populated
by the first) produce different lockfiles on the same machine.

Observed with pnpm 10.34.5 on macOS x86_64 (node 24) and Linux x86_64
(node 18). `linux-repro.sh` reproduces the same divergence against the
Gerrit Code Review repository, where it breaks CI (Bazel rules_js
`update_pnpm_lock` re-imports on every cold CI checkout).

Related pnpm issues: #12001, #12067, #12136 (integrity add/remove
churn on install/update); this reproducer isolates the `import` +
store-state case.
