// Recompute the arithmetic of tests\toolbox_compare.mjs:645-662 maxError for the
// "same-sign infinity" case. Arithmetic only: no runner, no parity run.
// Output is ASCII-only on purpose so the anchor file has no encoding ambiguity.
import { writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const tol = 1e-8;
const dr = Infinity - Infinity;          // :654  tl.re - ml.re  (Inf - Inf)
const di = 0;                            // :655
let abs = 0;                             // :651
abs = Math.max(abs, Math.hypot(dr, di)); // :656
const scale = Math.hypot(Infinity, 0);   // :657  ml side is Inf
const rel = scale > 0 ? abs / scale : abs; // :660
const failed = !(abs <= tol || rel <= tol); // :773 direction

const lines = [
  'PROBE=toolbox_compare.mjs maxError same-sign infinity',
  'SITE=maxError 645-662 ; judge at 773',
  'DR=' + String(dr),
  'ABS=' + String(abs),
  'SCALE=' + String(scale),
  'REL=' + String(rel),
  'ABS_LE_TOL=' + String(abs <= tol),
  'REL_LE_TOL=' + String(rel <= tol),
  'FAILED_AT_773=' + String(failed),
  'COUNTERFACTUAL_ABS_GT_TOL=' + String(abs > tol) + ' (NaN would silently PASS on this direction)',
];
const dir = dirname(fileURLToPath(import.meta.url));
const outPath = join(dir, 'probe_maxerror_inf.out.txt');
writeFileSync(outPath, lines.join('\n') + '\n', 'utf8');
process.stdout.write(lines.join('\n') + '\n');
