# pnpm branch-lockfile merge reinstates a removed dependency

`pnpm install --merge-git-branch-lockfiles` merges branch lockfiles by taking the
union of their keys, so the merge has no way to express a deletion. If a
dependency is removed from `package.json` after a branch lockfile was written,
the merge reinstates that dependency. `--frozen-lockfile` then compares the
merged lockfile against `package.json`, finds an entry that `package.json` does
not declare, and aborts with `ERR_PNPM_OUTDATED_LOCKFILE`.

This repository holds a single self-contained reproduction. It uses two small
public packages and a synthetic one-package workspace. It needs no git history
and no committed lockfile.

## Exit codes are inverted

The script fails on purpose. Read the exit code as follows **before** you run it:

| Exit code | Meaning |
| --------- | ------------------------------------------------------ |
| `1`       | The defect **reproduced**. This is the expected result. |
| `0`       | The defect did **not** reproduce.                       |

The last line of output states which of the two happened, so you do not have to
read the exit code to interpret the run.

## Run it

Run this in an empty directory, with `pnpm` on your `PATH`. The script creates a
subdirectory named `repro` and works inside it.

```bash
./repro.sh
```

## What you should see while the defect is present

Step 3 is the control and succeeds. Step 4 differs from step 3 only by the
`--merge-git-branch-lockfiles` flag, and fails:

```
### step 3 (control): frozen install without merging -- expected to succeed
...
### step 3 succeeded, as expected
### step 4: frozen install with merging -- expected to fail
[ERR_PNPM_OUTDATED_LOCKFILE] Cannot install with "frozen-lockfile" because
pnpm-lock.yaml is not up to date with <ROOT>/package.json

  Failure reason:
  specifiers in the lockfile don't match specifiers in package.json:
* 1 dependencies were removed: is-positive@3.1.0

REPRODUCED: step 4 failed with exit 1 (expected ERR_PNPM_OUTDATED_LOCKFILE).
```

The script exits `1`.

## What you should see once the defect is fixed

Step 4 succeeds, exactly as step 3 does, and the script prints:

```
NOT REPRODUCED: step 4 succeeded. The defect may be fixed in this pnpm version.
```

The script exits `0`.

## Verified against

| Component | Version                                    |
| --------- | ------------------------------------------ |
| pnpm      | `11.22.0` (latest stable), and `10.30.0`  |
| Node.js   | `22.22.3`                                  |
| OS        | macOS                                      |

## Note on the `node_modules` reset

Steps 3 and 4 each delete `node_modules` before they run. This is deliberate. A
frozen install reports `Already up to date` and skips its own validation when a
previous install in the same directory left a matching `node_modules` behind,
which masks the failure. Starting both steps from no `node_modules` means both
actually run the check, and the only difference between them is the
`--merge-git-branch-lockfiles` flag.
