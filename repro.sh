#!/usr/bin/env bash
#
# Reproduction: merging git branch lockfiles reinstates a removed dependency,
# which makes --frozen-lockfile fail.
#
# Exit code convention (note that it is inverted):
#   exit 1  -> the defect REPRODUCED (step 4 failed, which is the point)
#   exit 0  -> the defect did NOT reproduce (step 4 unexpectedly succeeded)
#
# Steps 1-3 are setup and a control. They must all succeed. Step 4 is the
# failing case and is expected to abort with ERR_PNPM_OUTDATED_LOCKFILE.

set -e

mkdir repro && cd repro

cat > package.json <<'EOF'
{
  "name": "repro-merge-deletion",
  "version": "1.0.0",
  "private": true,
  "dependencies": {
    "is-number": "7.0.0",
    "is-positive": "3.1.0"
  }
}
EOF

printf 'packages: []\n' > pnpm-workspace.yaml

# 1. Create a branch lockfile while both dependencies exist.
echo '### step 1: create the branch lockfile (both dependencies present)'
pnpm install --lockfile-only
cp pnpm-lock.yaml pnpm-lock.some-branch.yaml

# 2. Remove is-positive from package.json, then refresh the main lockfile.
echo '### step 2: remove is-positive, refresh the main lockfile'
cat > package.json <<'EOF'
{
  "name": "repro-merge-deletion",
  "version": "1.0.0",
  "private": true,
  "dependencies": {
    "is-number": "7.0.0"
  }
}
EOF
rm pnpm-lock.yaml
pnpm install --lockfile-only

# A frozen install reports "Already up to date" and skips its own check when a
# previous install in this directory left a matching node_modules behind. Steps
# 3 and 4 each start from no node_modules so that both actually run the check
# and differ only by the --merge-git-branch-lockfiles flag.

# 3. A frozen install succeeds when branch lockfiles are not merged.
echo '### step 3 (control): frozen install without merging -- expected to succeed'
rm -rf node_modules
pnpm install --frozen-lockfile
echo '### step 3 succeeded, as expected'

# 4. The same frozen install fails when branch lockfiles are merged.
echo '### step 4: frozen install with merging -- expected to fail'
rm -rf node_modules
set +e
pnpm install --merge-git-branch-lockfiles --frozen-lockfile
step4=$?
set -e

echo
if [ "$step4" -ne 0 ]; then
  echo "REPRODUCED: step 4 failed with exit ${step4} (expected ERR_PNPM_OUTDATED_LOCKFILE)."
  exit 1
fi
echo 'NOT REPRODUCED: step 4 succeeded. The defect may be fixed in this pnpm version.'
exit 0
