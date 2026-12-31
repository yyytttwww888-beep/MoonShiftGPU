// Independent breadth-first enumeration. Rebuild occupancy at each state
// from placements rather than applying the planner's resource deltas.
import assert from 'node:assert/strict';
import {solve_json} from '../_build/js/release/build/bindings/bindings.js';

function reachable(q, capacity) {
  const slots = q.services.flatMap(s => s.old_nodes.map(node => ({node, s})));
  const queue = [slots.map(() => null)];
  const visited = new Set();
  for (const pos of queue) {
    const id = JSON.stringify(pos);
    if (visited.has(id)) continue;
    visited.add(id);
    const pending = new Set();
    const left = new Map(q.nodes.map(n => [n.name, n.gpus - n.reserved]));
    left.set('@swing', capacity);
    slots.forEach(({node, s}, i) => {
      const here = pos[i] ?? node;
      if (!pos[i] || here === '@swing') pending.add(s.name);
      left.set(here, left.get(here) - (pos[i] ? s.new_gpu : s.old_gpu));
    });
    if (pending.size === 0) return true;
    slots.forEach(({s}, i) => {
      if (pos[i] && pos[i] !== '@swing') return;
      if (s.after.some(name => pending.has(name))) return;
      for (const [target, space] of left) {
        if (target === '@swing' ? !s.staging || pos[i] : !s.eligible.includes(target)) continue;
        if (space < s.new_gpu) continue;
        const next = pos.slice();
        next[i] = target;
        queue.push(next);
      }
    });
  }
  return false;
}

let cases = 0;
function check(q) {
  const report = JSON.parse(solve_json(JSON.stringify(q)));
  let expected = -1;
  for (let k = 0; k <= q.max_swing; k++) {
    if (reachable(q,k)) {expected=k;break;}
  }
  assert.equal(report.status, expected < 0 ? 'blocked' : 'feasible', JSON.stringify({q, report}));
  if (expected >= 0) assert.equal(report.swing, expected, JSON.stringify({q,report}));
  cases++;
}
const nodes = ['x','y'].map(name => ({name, gpus:4, reserved:0}));
const service = (name, node, before, after) => ({
  name, old_nodes:[node], old_gpu:before, new_gpu:after,
  eligible:['x','y'], after:[], staging:true
});
const summary = [0,0,0];
for (let a=1; a<=4; a++) for(let b=1; b<=4; b++)
for (let x=1; x<=4; x++) for(let y=1; y<=4; y++) {
  const A=service('A','x',a,x), B=service('B','y',b,y);
  const base={nodes,services:[A,B],limit:50000,max_swing:0};
  const ab={...base,services:[A,{...B,after:['A']}]};
  const ba={...base,services:[{...A,after:['B']},B]};
  summary[Number(reachable(ab,0))+Number(reachable(ba,0))]++;
  for (const q of [base,ab,ba]) {
    check(q);
    check({...q,max_swing:4});
  }
}
assert.deepEqual(summary,[94,90,72]);
console.log('Two services, 256 demand tuples. Neither / one / both orders:', summary);
let seed = 20261231;
function rand(n) { seed=(Math.imul(seed,1664525)+1013904223)>>>0; return Math.floor(seed/4294967296*n); }
for(let k=0;k<500;k++){
  const A=service('A','x',1,1+rand(4)), B=service('B','y',1,1+rand(4));
  const C=service('C','z',1,1+rand(4));
  A.old_nodes.push(rand(2)?'x':'y');
  const services=[A,B,C];
  for (const s of services) {
    s.eligible=['x','y','z'].filter(()=>rand(2));
    if (!s.eligible.length) s.eligible=['x'];
    s.staging=Boolean(rand(2));
  }
  if(rand(2)) B.after=['A'];
  if(rand(2)) C.after=['B'];
  check({nodes:['x','y','z'].map(name=>({name,gpus:4,reserved:rand(3)})),
    services,limit:50000,max_swing:4});
}
console.log('Independent BFS comparisons passed:', cases);
