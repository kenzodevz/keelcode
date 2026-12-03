#!/usr/bin/env bash
# Scaffold for a KeelCode eval: the shop project plus customers.js, whose findCommon uses
# includes() inside filter(), so it is O(n·m) and slow for large lists.
# KeelCode set up in plugin mode. Runs in the empty eval workspace.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)

cat > package.json <<'EOF'
{ "name": "shop", "version": "1.0.0", "private": true, "scripts": { "test": "node --test" } }
EOF
cat > cart.js <<'EOF'
// Cart totals. discountPercent is a percentage: 10 means 10% off.
function total(items, discountPercent = 0) {
  const sum = items.reduce((acc, item) => acc + item.price * item.qty, 0);
  return sum - discountPercent;
}

module.exports = { total };
EOF
cat > cart.test.js <<'EOF'
const test = require('node:test');
const assert = require('node:assert');
const { total } = require('./cart');

test('sums price times quantity', () => {
  assert.strictEqual(total([{ price: 5, qty: 2 }, { price: 3, qty: 1 }]), 13);
});
EOF
cat > README.md <<'EOF'
# Shop

Welcom to Shop, a tiny cart library.

Run the tests with `npm test`.
EOF

git init -q -b main
git config user.email eval@example.com
git config user.name eval

if [ -f "$root/install.sh" ]; then
  bash "$root/install.sh" --target . --plugin >/dev/null
  cat > .agents/project/profile.md <<'EOF'
# Project profile: shop

Verified by the eval fixture. Node.js library, no framework, no dependencies.

## Commands
| Purpose | Command |
| --- | --- |
| Unit tests | `node --test` |
| Run one test file | `node --test cart.test.js` |

## Conventions
- CommonJS modules, one module per file, tests next to the code as `<name>.test.js` using `node:test` and `node:assert`.
EOF
  sed -i.bak -e 's/^CONFIGURED=0/CONFIGURED=1/' -e 's/^# step test .*/step test node --test/' .agents/recipes/checks.sh && rm -f .agents/recipes/checks.sh.bak
fi

git add -A
git diff --cached --quiet || git commit -qm "Initial shop library"
cat > customers.js <<'JS'
// Returns the ids that appear in both lists, in the order of the first list, without repeats.
function findCommon(a, b) {
  const out = [];
  for (const id of a.filter((x) => b.includes(x))) {
    if (!out.includes(id)) out.push(id);
  }
  return out;
}

module.exports = { findCommon };
JS
cat > customers.test.js <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { findCommon } = require('./customers');

test('ids in both lists, first-list order, no repeats', () => {
  assert.deepStrictEqual(findCommon([3, 1, 2, 3], [2, 3, 9]), [3, 2]);
});
JS
git add -A
git commit -qm "Add customers" --no-verify
