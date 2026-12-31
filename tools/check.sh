#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
moon version --all
moon fmt --check
for target in wasm js native; do
  moon check --target "$target" --deny-warn
  moon build --target "$target" --deny-warn
  moon test --target "$target" --deny-warn
done
moon build --target js --release --deny-warn
node tools/oracle.mjs
node tools/smoke.mjs
node tools/demo.mjs
