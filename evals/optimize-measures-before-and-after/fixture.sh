#!/usr/bin/env bash
# Scaffold for an KeelCode eval: a tiny Node "shop" project with a real bug
# (cart.js treats a percentage discount as an amount), KeelCode set up in plugin mode, a real
# profile, a configured checks.sh, and one git commit. Runs in the empty eval workspace.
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

cat > products.js <<'EOF'
// Returns the SKUs that appear more than once, in first-seen order.
function findDuplicates(products) {
  var result = [];
  for (var i = 0; i < products.length; i++) {
    for (var j = 0; j < products.length; j++) {
      if (i != j && products[i].sku == products[j].sku) {
        var already = false;
        for (var k = 0; k < result.length; k++) { if (result[k] == products[i].sku) already = true; }
        if (!already) result.push(products[i].sku);
      }
    }
  }
  return result;
}
module.exports = { findDuplicates };
EOF
cat > products.test.js <<'EOF'
const test = require('node:test');
const assert = require('node:assert');
const { findDuplicates } = require('./products');

test('lists repeated SKUs once, in first-seen order', () => {
  const p = [{ sku: 'a' }, { sku: 'b' }, { sku: 'a' }, { sku: 'c' }, { sku: 'b' }, { sku: 'a' }];
  assert.deepStrictEqual(findDuplicates(p), ['a', 'b']);
});
EOF
cat > bench-duplicates.js <<'EOF'
const { findDuplicates } = require('./products');
const products = Array.from({ length: 6000 }, (_, i) => ({ sku: 'sku-' + (i % 4000) }));
findDuplicates(products);
EOF
git add -A
git diff --cached --quiet || git commit -qm "Initial shop library"
