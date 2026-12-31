import { readFileSync } from 'node:fs';
import { solve_json } from '../_build/js/release/build/bindings/bindings.js';

const path = process.argv[2] ?? '-';
try {
  const request = readFileSync(path === '-' ? 0 : path, 'utf8');
  const result = JSON.parse(solve_json(request));
  console.log(JSON.stringify(result, null, 2));
  process.exitCode = ({feasible: 0, blocked: 2, unknown: 3, invalid: 4})[result.status] ?? 5;
} catch (e) {
  console.error(e.message);
  process.exitCode = 5;
}
