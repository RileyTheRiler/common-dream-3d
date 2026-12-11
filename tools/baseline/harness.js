// Night Eleven baseline harness.
// Loaded after the story core from reference/night_eleven_v0.1.html (see run_baseline.ps1).
// Plays the browser build headless under three seeded policies and three rule settings,
// and writes one CSV line per run. godot/tests/replay.gd mirrors this file exactly:
// same PRNG, same seeds, same policy decisions, same order of random draws.
// Change both files together, or the comparison means nothing.

function mulberry32(a) {
  return function () {
    a |= 0; a = a + 0x6D2B79F5 | 0;
    let t = Math.imul(a ^ a >>> 15, 1 | a);
    t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
    return ((t ^ t >>> 14) >>> 0) / 4294967296;
  };
}

const H_POLICIES = ['random', 'honest', 'hider'];
const H_SETTINGS = [
  { ties: 'challenge', explode: 'chain', cap: 5 },
  { ties: 'player', explode: 'chain', cap: 5 },
  { ties: 'challenge', explode: 'once', cap: 3 }
];
const H_RUNS_PER_CELL = 3000;
const H_TOTAL = H_RUNS_PER_CELL * H_POLICIES.length * H_SETTINGS.length; // 27,000

function hSetup(policy, rp) {
  if (policy !== 'random') return { dice: Object.assign({}, DEFAULT_DICE), strengths: [] };
  const arr = SIZES.slice();
  for (let k = arr.length - 1; k > 0; k--) { const j = Math.floor(rp() * (k + 1)); const t = arr[k]; arr[k] = arr[j]; arr[j] = t; }
  const dice = {}; STATS.forEach((s, i) => { dice[s] = arr[i]; });
  const pool = Object.keys(STRENGTHS); const n = Math.floor(rp() * 3); const strengths = [];
  for (let k = 0; k < n; k++) strengths.push(pool.splice(Math.floor(rp() * pool.length), 1)[0]);
  return { dice, strengths };
}

function hChoose(policy, rp, choices) {
  const n = choices.length;
  if (policy === 'random') return Math.floor(rp() * n);
  const pickFrom = idx => idx.length ? idx[Math.floor(rp() * idx.length)] : Math.floor(rp() * n);
  const idx = [];
  if (policy === 'honest') choices.forEach((c, i) => { if (!c.secret) idx.push(i); });
  else choices.forEach((c, i) => { if (c.secret && c.held) idx.push(i); });
  return pickFrom(idx);
}

function hOption(policy, rp, opts) {
  if (policy === 'random') return Math.floor(rp() * opts.length);
  let best = 0, bv = -1e9;
  opts.forEach((o, i) => { const v = o.die + o.add.adds - o.ch; if (v > bv) { bv = v; best = i; } });
  return best;
}

function hSecretOpt(policy, rp) {
  if (policy === 'random') return rp() < 0.5;
  return policy === 'hider';
}

function hSpend(policy, rp, res, opts) {
  if (res === 'strong' || !opts.length) return null;
  if (policy === 'random') return rp() < 0.5 ? opts[Math.floor(rp() * opts.length)].k : null;
  return opts[0].k;
}

function hRun(i) {
  const setting = Math.floor(i / (H_RUNS_PER_CELL * H_POLICIES.length));
  const policy = H_POLICIES[Math.floor(i / H_RUNS_PER_CELL) % H_POLICIES.length];
  const rd = mulberry32(i * 7919 + 17), rp = mulberry32(i * 104729 + 3);
  const su = hSetup(policy, rp);
  const st = newState(su.dice, su.strengths, H_SETTINGS[setting]);
  G.start(st);
  const path = [st.node]; let steps = 0, spends = 0;
  while (!st.ending) {
    if (++steps > 400) throw new Error('step limit');
    const v = st.view;
    if (v.kind === 'choices') G.choose(st, hChoose(policy, rp, v.choices));
    else if (v.kind === 'check') {
      if (v.check.secretOpt && hSecretOpt(policy, rp)) G.chooseSecret(st);
      else {
        const r = G.roll(st, hOption(policy, rp, v.check.options), rd);
        for (let g = 0; g < 12; g++) {
          const k = hSpend(policy, rp, G.result(st, r), G.spendOptions(st, r));
          if (!k) break;
          G.spend(st, r, k, rd); spends++;
        }
        G.accept(st, r);
      }
    } else if (v.kind === 'progress') G.acceptProgress(st, G.progressRoll(st, rd));
    else throw new Error('unknown view kind ' + v.kind);
    path.push(st.node);
  }
  return { st, policy, setting, path, steps, spends };
}

function hSummary(st) {
  const b = Object.keys(PEOPLE).map(k => st.bonds[k]).join('/');
  const told = Object.keys(st.told).filter(k => st.told[k]).sort().join('+');
  return [st.spirit, st.vow, st.momentum, st.tokens, st.bennies, b, told || '-', st.frags.join('+') || '-', st.rolls.length].join(' ');
}

// ---------- SHA-256 of UTF-8 text (sync, so headless dump-dom sees the result) ----------
function hSha256(str) {
  const bytes = new TextEncoder().encode(str);
  const K = [], H0 = [];
  for (let n = 2, c = 0; c < 64; n++) {
    let prime = true; for (let f = 2; f * f <= n; f++) if (n % f === 0) { prime = false; break; }
    if (!prime) continue;
    if (c < 8) H0[c] = (Math.pow(n, 1 / 2) * 4294967296) | 0;
    K[c++] = (Math.pow(n, 1 / 3) * 4294967296) | 0;
  }
  const l = bytes.length, size = ((l + 9 + 63) >> 6) << 6;
  const m = new Uint8Array(size); m.set(bytes); m[l] = 0x80;
  const dv = new DataView(m.buffer);
  dv.setUint32(size - 4, (l * 8) >>> 0); dv.setUint32(size - 8, Math.floor(l * 8 / 4294967296));
  const w = new Int32Array(64); const h = H0.slice();
  for (let off = 0; off < size; off += 64) {
    for (let i = 0; i < 16; i++) w[i] = dv.getInt32(off + i * 4);
    for (let i = 16; i < 64; i++) {
      const a = w[i - 15], b = w[i - 2];
      const s0 = (a >>> 7 | a << 25) ^ (a >>> 18 | a << 14) ^ (a >>> 3);
      const s1 = (b >>> 17 | b << 15) ^ (b >>> 19 | b << 13) ^ (b >>> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) | 0;
    }
    let A = h[0], B = h[1], C = h[2], Dd = h[3], E = h[4], F = h[5], Gg = h[6], Hh = h[7];
    for (let i = 0; i < 64; i++) {
      const S1 = (E >>> 6 | E << 26) ^ (E >>> 11 | E << 21) ^ (E >>> 25 | E << 7);
      const t1 = (Hh + S1 + ((E & F) ^ (~E & Gg)) + K[i] + w[i]) | 0;
      const S0 = (A >>> 2 | A << 30) ^ (A >>> 13 | A << 19) ^ (A >>> 22 | A << 10);
      const t2 = (S0 + ((A & B) ^ (A & C) ^ (B & C))) | 0;
      Hh = Gg; Gg = F; F = E; E = (Dd + t1) | 0; Dd = C; C = B; B = A; A = (t1 + t2) | 0;
    }
    h[0] = (h[0] + A) | 0; h[1] = (h[1] + B) | 0; h[2] = (h[2] + C) | 0; h[3] = (h[3] + Dd) | 0;
    h[4] = (h[4] + E) | 0; h[5] = (h[5] + F) | 0; h[6] = (h[6] + Gg) | 0; h[7] = (h[7] + Hh) | 0;
  }
  return h.map(x => (x >>> 0).toString(16).padStart(8, '0')).join('');
}

function hMain() {
  const out = [];
  const q = new URLSearchParams(location.search);
  if (q.has('run')) {
    const i = +q.get('run'); const r = hRun(i);
    out.push('# run ' + i + ' policy ' + r.policy + ' setting ' + r.setting + ' ending ' + r.st.ending);
    out.push('# path ' + r.path.join('>'));
    out.push('# summary ' + hSummary(r.st));
    out.push(r.st.transcript.join('\n'));
    return out.join('\n');
  }
  out.push('# selftest abc ' + hSha256('abc'));
  out.push('# selftest mid ' + hSha256('Day 11 · 6:00 p.m. — café'));
  out.push('run,policy,setting,ending,steps,spends,summary,sha256');
  let errors = 0;
  for (let i = 0; i < H_TOTAL; i++) {
    try {
      const r = hRun(i);
      out.push([i, r.policy, r.setting, r.st.ending, r.steps, r.spends, hSummary(r.st), hSha256(r.st.transcript.join('\n'))].join(','));
    } catch (e) { errors++; out.push([i, '', '', 'ERROR', 0, 0, String(e.message).replace(/[,\n]/g, ' '), ''].join(',')); }
  }
  out.push('# errors ' + errors);
  return out.join('\n');
}

document.getElementById('out').textContent = hMain();
