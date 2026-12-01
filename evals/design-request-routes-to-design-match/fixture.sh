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

base64 -d > design.png <<'B64'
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
B64

git add -A
git diff --cached --quiet || git commit -qm "Initial shop library"
