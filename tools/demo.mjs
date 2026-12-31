import {readFileSync, writeFileSync} from 'node:fs';
import {homedir} from 'node:os';
const read = file=>readFileSync(file,'utf8');
const engine = read('_build/js/release/build/bindings/bindings.js');
const examples = ['swap','bridge','fragmented','fleet'].map(n=>read('examples/'+n+'.json'));
const legal = read('LICENSE')+'\nMoonBit core (Apache-2.0)\n'+read((process.env.MOON_HOME||homedir()+'/.moon')+'/lib/core/NOTICE');
const match = engine.match(/export\s*\{\s*(\w+)\s+as\s+solve_json\s*\}/);
if (!match) throw Error('Unsupported ES module output. Check exported symbols.');
const embedded = engine.replace(match[0], 'const solve_json = '+match[1]+';');
const result=read('web/template.html').replace('/*ENGINE*/',()=>embedded.replace(/<\/script/gi,'<\\/script'))
  .replace('/*EXAMPLES*/',()=>JSON.stringify(examples).replaceAll('<','\\u003c'))
  .replace('<!--NOTICE-->',()=>legal.replaceAll('&','&amp;').replaceAll('<','&lt;'));
writeFileSync('_build/MoonShiftGPU.html',result);
console.log('Built _build/MoonShiftGPU.html');
