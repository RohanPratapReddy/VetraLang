// Prints {unit: {name: [type, value]}} for JavaScript and Node constants read from this Node.
// usage: node tools/port_consts/jsconst.js < want.json
const want = JSON.parse(require('fs').readFileSync(0, 'utf8'));
const os = require('os');
const out = {};
// units and values that describe this machine or process are not constants of the runtime
const VOLATILE = /^(process|node:process|node:os)(\.|$)/;
const LOCAL = [os.homedir(), os.hostname(), process.cwd(), '/usr/'].filter((x) => x.length > 3);
function root(unit) {
  const parts = unit.split('.');
  let v;
  if (parts[0].startsWith('node:')) v = require(parts[0]);
  else v = globalThis[parts[0]];
  for (const p of parts.slice(1)) v = v[p];
  return v;
}
for (const [unit, names] of Object.entries(want)) {
  if (VOLATILE.test(unit)) continue;
  for (const name of names) {
    try {
      let v = root(unit);
      for (const p of name.split('.')) v = v[p];
      let e = null;
      if (typeof v === 'boolean') e = ['bool', v];
      else if (typeof v === 'bigint') e = ['int', v.toString()];
      else if (typeof v === 'number') e = Number.isInteger(v) && Math.abs(v) <= Number.MAX_SAFE_INTEGER ? ['int', String(v)] : ['float', v];
      else if (typeof v === 'string' && !LOCAL.some((x) => v.includes(x))) e = ['str', v];
      if (e && !(e[0] === 'float' && !Number.isFinite(v))) (out[unit] ||= {})[name] = e;
    } catch (_) { /* not present on this runtime */ }
  }
}
process.stdout.write(JSON.stringify(out), () => process.exit(0));
