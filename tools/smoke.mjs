import {spawnSync} from 'node:child_process';
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const read = name => readFileSync('examples/' + name + '.json','utf8');
const limited = JSON.stringify({...JSON.parse(read('swap')),limit:1});
for (const [raw,exit,verdict,capacity] of [
  [read('swap'),0,'feasible',0], [read('bridge'),0,'feasible',2],
  [read('fragmented'),2,'blocked',0], [limited,3,'unknown',0],
  ['{}',4,'invalid',0]
]) {
  const wasm=spawnSync('moon',['run','cmd/plan','--target','wasm','--',raw],{encoding:'utf8'});
  const js=spawnSync(process.execPath,['tools/plan.mjs'],{input:raw,encoding:'utf8'});
  for (const app of [wasm,js]) assert.equal(app.status,exit,app.stderr);
  const r=JSON.parse(wasm.stdout);
  assert.deepEqual(r,JSON.parse(js.stdout));
  assert.equal(r.status,verdict);
  assert.equal(r.swing,capacity);
  if (verdict === 'feasible' && !capacity) assert.deepEqual(r.steps.map(s=>s.service), ['A','B']);
  if (verdict === 'blocked') assert.equal(r.dead_end.blockers[0].shortage.east, 2);
}
console.log('5 CLI comparisons passed across Wasm and JS');
