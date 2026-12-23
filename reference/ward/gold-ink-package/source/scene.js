// The ward, its neon and the city across the water. Units are metres, y is up, the water surface is y = 0, -z is towards the city.
// buildWard(style) returns meshes plus every light the ward throws.
import * as THREE from 'three';
import { PALETTE } from './look.js';

export const R = {
  wall: 0,
  glass: 1,
  lit: 2,
  metal: 3,
  wood: 4,
  cloth: 5,
  leaf: 6,
  person: 7,
  lamp: 8,
  cable: 9,
  tug: 10,
  tank: 11,
  city: 12,
  sheet: 13,
  deep: 14,
  panel: 15,
  ad: 16,
  strip: 17,
  crowd: 18,
  white: 19,
  neon: 20,
  garden: 21,
};

const V = (x, y, z) => new THREE.Vector3(x, y, z);
function rng(s) {
  return () => {
    s |= 0;
    s = (s + 0x6d2b79f5) | 0;
    let t = Math.imul(s ^ (s >>> 15), 1 | s);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

class Mesher {
  constructor(st) {
    this.st = st;
    this.p = [];
    this.n = [];
    this.c = [];
    this.a = [];
    this.u = [];
    this.ix = [];
    this.st0 = [new THREE.Matrix4()];
    this.id = 1;
    this.r = rng(77);
    this.lamps = [];
    this.glows = [];
    this.pal = {};
    for (const k in PALETTE) this.pal[k] = new THREE.Color(PALETTE[k]);
  }
  get m() {
    return this.st0[this.st0.length - 1];
  }
  push(x = 0, y = 0, z = 0, ry = 0, rx = 0, rz = 0) {
    const m = new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(rx, ry, rz, 'YXZ')).setPosition(x, y, z);
    this.st0.push(this.m.clone().multiply(m));
    return this;
  }
  pop() {
    this.st0.pop();
    return this;
  }
  begin(col, role, o = {}) {
    this.cc = this.pal[col] || new THREE.Color(col);
    this.role = role;
    this.id = (this.id % 1900) + 1;
    this.rnd = this.r();
    if (o.rnd != null) this.rnd = o.rnd;
    this.sw = o.sway || 0;
    this.b0 = this.p.length / 3;
    this.thin = !!this.st.thin && !this.isTug && role === R.cable;
  }
  v(p, n, u, v, du = 1, dv = 1, sway = this.sw) {
    const q = p.clone().applyMatrix4(this.m),
      k = n.clone().transformDirection(this.m);
    this.p.push(q.x, q.y, q.z);
    this.n.push(k.x, k.y, k.z);
    this.c.push(this.cc.r, this.cc.g, this.cc.b);
    this.a.push(this.role, this.thin ? -this.id : this.id, this.rnd, sway);
    this.u.push(u, v, du, dv);
    return this.p.length / 3 - 1;
  }
  quad(a, b, c, d) {
    this.ix.push(a, b, c, a, c, d);
  }
  // axis aligned box about its centre; o: rx,ry,rz rotation, role, soft
  box(x, y, z, w, h, d, col, role = R.wall, o = {}) {
    const T = this.st.thick || 1;
    if (!o.exact) {
      const mn = 0.035 * T;
      w = Math.max(w, mn * 2);
      h = Math.max(h, mn * 2);
      d = Math.max(d, mn * 2);
    }
    this.push(x, y, z, o.ry || 0, o.rx || 0, (o.rz || 0) + (o.exact ? 0 : (this.r() - 0.5) * (this.st.tilt || 0)));
    this.begin(col, role, o);
    if (
      this.st.thin &&
      !this.isTug &&
      role !== R.person &&
      role !== R.lit &&
      role !== R.cloth &&
      [w, h, d].sort((a, b) => a - b)[1] < 0.2
    )
      this.thin = true;
    const H = [w / 2, h / 2, d / 2];
    const F = [
      [0, 1, 2, 1],
      [0, 1, 2, -1],
      [2, 1, 0, 1],
      [2, 1, 0, -1],
      [0, 2, 1, 1],
      [0, 2, 1, -1],
    ];
    const cj = this.st.jit && !o.exact ? this.st.jit * Math.min(1, Math.min(w, h, d) * 3) : 0;
    const jr = [];
    if (cj) for (let i = 0; i < 8; i++) jr.push(V((this.r() - 0.5) * cj, (this.r() - 0.5) * cj, (this.r() - 0.5) * cj));
    for (const [i, j, k, s] of F) {
      const flip = (i === 2 && s > 0) || (i === 0 && j === 1 && s < 0) || (j === 2 && s < 0) ? -1 : 1; // keep u running to the right as seen from outside
      const gu = [-H[i], H[i]],
        gv = [-H[j], H[j]],
        base = this.p.length / 3;
      for (const vv of gv)
        for (const uu of gu) {
          const p = [0, 0, 0];
          p[i] = uu * flip;
          p[j] = vv;
          p[k] = s * H[k];
          const n = [0, 0, 0];
          n[k] = s;
          let P = V(...p),
            N = V(...n);
          if (cj) {
            P.add(jr[(P.x > 0) + 2 * (P.y > 0) + 4 * (P.z > 0)]);
          }
          this.v(P, N, uu + H[i], vv + H[j], w === 0 ? 1 : 2 * H[i], 2 * H[j]);
        }
      const nu = gu.length;
      for (let b = 0; b < gv.length - 1; b++)
        for (let a = 0; a < nu - 1; a++) {
          const q = base + b * nu + a;
          this.quad(q, q + 1, q + nu + 1, q + nu);
        }
    }
    if (role === R.lit) this.glow(0, 0, d / 2 + 0.7, 'namber', 0.55 * Math.min(1.6, w * h), this.rnd);
    this.pop();
    return this;
  }
  glow(x, y, z, col, power, thr) {
    const q = V(x, y, z).applyMatrix4(this.m);
    if (q.y > 0.1 && q.z > -60) {
      const c = this.pal[col];
      this.glows.push([q.x, q.y, q.z, c.r, c.g, c.b, power, thr]);
    }
  }
  tube(a, b, r1, r2, col, role = R.metal, o = {}) {
    // cylinder from a to b
    const d = b.clone().sub(a),
      L = d.length() || 1e-3;
    d.divideScalar(L);
    const t = Math.abs(d.y) > 0.95 ? V(1, 0, 0) : V(0, 1, 0),
      e = t.clone().cross(d).normalize(),
      f = d.clone().cross(e);
    const seg = o.seg || 6,
      base0 = this.p.length / 3;
    if (!o.keep) {
      this.begin(col, role, o);
      if (this.st.thin && !this.isTug && role !== R.person && Math.max(r1, r2) < 0.11) this.thin = true;
    }
    const T = o.exact || this.thin ? 1 : this.st.thick || 1,
      circ = Math.max(r1, r2) * 6.283;
    for (let k = 0; k < 2; k++)
      for (let i = 0; i <= seg; i++) {
        const g = (i / seg) * 6.2832,
          n = e.clone().multiplyScalar(Math.cos(g)).addScaledVector(f, Math.sin(g)),
          r = (k ? r2 : r1) * T;
        this.v(
          (k ? b : a).clone().addScaledVector(n, r),
          n
            .clone()
            .addScaledVector(d, (r1 - r2) / L)
            .normalize(),
          (i / seg) * circ,
          k * L,
          circ,
          L,
        );
      }
    const s = seg + 1;
    for (let i = 0; i < seg; i++) this.quad(base0 + i, base0 + i + 1, base0 + s + i + 1, base0 + s + i);
    if (!o.open && Math.max(r1, r2) > 0.05)
      for (let k = 0; k < 2; k++) {
        const r = (k ? r2 : r1) * T;
        if (r < 0.01) continue;
        const n = d.clone().multiplyScalar(k ? 1 : -1),
          c = this.v(k ? b : a, n, r, r, 2 * r, 2 * r);
        let pr = -1;
        for (let i = 0; i <= seg; i++) {
          const g = (i / seg) * 6.2832;
          const q = this.v(
            (k ? b : a)
              .clone()
              .addScaledVector(e, Math.cos(g) * r)
              .addScaledVector(f, Math.sin(g) * r),
            n,
            r + Math.cos(g) * r,
            r + Math.sin(g) * r,
            2 * r,
            2 * r,
          );
          if (pr >= 0) k ? this.ix.push(c, pr, q) : this.ix.push(c, q, pr);
          pr = q;
        }
      }
    return this;
  }
  cyl(x, y, z, r1, r2, h, col, role, o) {
    return this.tube(V(x, y, z), V(x, y + h, z), r1, r2, col, role, o);
  }
  ball(x, y, z, rx, ry, rz, col, role = R.leaf, o = {}) {
    const S = o.seg || 7,
      Q = o.seg ? Math.max(4, o.seg - 2) : 5,
      lum = o.lump || 0;
    if (!o.keep) this.begin(col, role, o);
    const b = this.p.length / 3;
    const s1 = this.r() * 9;
    for (let j = 0; j <= Q; j++)
      for (let i = 0; i <= S; i++) {
        const t = (j / Q) * Math.PI,
          g = (i / S) * 6.2832;
        const n = V(Math.sin(t) * Math.cos(g), Math.cos(t), Math.sin(t) * Math.sin(g));
        const k = 1 + lum * Math.sin(n.x * 5 + s1) * Math.sin(n.y * 6 + s1 * 2) * Math.cos(n.z * 5 + s1);
        this.v(
          V(x + n.x * rx * k, y + n.y * ry * k, z + n.z * rz * k),
          n,
          (i / S) * rx * 6,
          (j / Q) * ry * 3,
          rx * 6,
          ry * 3,
        );
      }
    for (let j = 0; j < Q; j++)
      for (let i = 0; i < S; i++) {
        const q = b + j * (S + 1) + i;
        this.quad(q, q + 1, q + S + 2, q + S + 1);
      }
    return this;
  }
  cable(a, b, sag, r = 0.03, col = 'cable', n = 12) {
    const A = a.clone().applyMatrix4(this.m);
    r = Math.max(r, (22 - A.z) * 0.0009) * (this.st.cable || 1);
    let p = a;
    this.begin(col, R.cable);
    for (let i = 1; i <= n; i++) {
      const t = i / n,
        q = a.clone().lerp(b, t);
      q.y -= sag * 4 * t * (1 - t);
      this.tube(p, q, r, r, col, R.cable, { seg: 3, keep: 1, open: 1 });
      p = q;
    }
    return this;
  }
  at(a, b, sag, t) {
    const q = a.clone().lerp(b, t);
    q.y -= sag * 4 * t * (1 - t);
    return q;
  }
  // hanging cloth: top edge at (x,y,z), local x is width
  cloth(x, y, z, w, h, col, o = {}) {
    this.push(x, y, z, o.ry || 0);
    this.begin(col, R.cloth);
    const nx = 4,
      ny = 4;
    const pts = (ox, oy, ww, hh) => {
      {
        const b = this.p.length / 3;
        for (let j = 0; j <= ny; j++)
          for (let i = 0; i <= nx; i++) {
            const vv = j / ny,
              uu = i / nx;
            const px = ox + (uu - 0.5) * ww * (1 - 0.06 * vv),
              fold = Math.sin(uu * 9 + this.rnd * 9) * 0.05 * (0.3 + vv);
            this.v(
              V(px, oy - vv * hh, fold),
              V(Math.cos(uu * 9 + this.rnd * 9) * -0.4, 0, 1).normalize(),
              uu * ww,
              vv * hh,
              ww,
              hh,
              (vv * hh - oy) * (o.sway ?? 1),
            );
          }
        for (let j = 0; j < ny; j++)
          for (let i = 0; i < nx; i++) {
            const q = b + j * (nx + 1) + i;
            this.quad(q, q + nx + 1, q + nx + 2, q + 1);
          }
      }
    };
    const k = o.kind || 'sheet';
    if (k === 'shirt') {
      pts(0, 0, w * 0.62, h);
      pts(-w * 0.4, -0.02, w * 0.3, h * 0.45);
      pts(w * 0.4, -0.02, w * 0.3, h * 0.45);
    } else if (k === 'trousers') {
      pts(0, 0, w * 0.6, h * 0.3);
      pts(-w * 0.17, -h * 0.28, w * 0.25, h * 0.72);
      pts(w * 0.17, -h * 0.28, w * 0.25, h * 0.72);
    } else pts(0, 0, w, h);
    this.pop();
    return this;
  }
  washing(a, b, sag, n, seed, skip) {
    const r = rng(seed),
      cs = ['cloth1', 'cloth2', 'cloth3', 'cloth4', 'cloth5', 'cloth1', 'cloth3', 'cloth1'];
    this.cable(a, b, sag, 0.015, 'rope', 10);
    const L = a.distanceTo(b),
      ry = -Math.atan2(b.z - a.z, b.x - a.x);
    for (let i = 0; i < n; i++) {
      const t = (i + 0.5 + (r() - 0.5) * 0.35) / n;
      if (skip && t > skip[0] && t < skip[1]) continue;
      const q = this.at(a, b, sag, t),
        k = r(),
        kind = k < 0.36 ? 'shirt' : k < 0.55 ? 'trousers' : 'sheet';
      const w = kind === 'sheet' ? Math.min((L / n) * 0.82, 0.7 + r() * 0.8) : 0.75 + r() * 0.25,
        h = kind === 'sheet' ? 0.7 + r() * 0.8 : kind === 'shirt' ? 0.8 : 1.05;
      this.cloth(q.x, q.y - 0.02, q.z, w, h, cs[(r() * cs.length) | 0], { kind, ry });
    }
  }
  lamp(x, y, z, s = 0.13, col = 'lamp', power = 1) {
    this.ball(x, y, z, s, s * 1.2, s, col, R.lamp, { seg: 6 });
    const q = V(x, y, z).applyMatrix4(this.m);
    this.lamps.push([q.x, q.y, q.z, power]);
    this.glow(x, y, z, col, power * 1.5, this.rnd);
  }
  plant(x, y, z, s, seed = 1) {
    const r = rng(seed * 91 + 7),
      n = this.st.leafy || 4;
    for (let i = 0; i < n; i++)
      this.ball(
        x + (r() - 0.5) * s * 1.1,
        y + s * (0.25 + r() * 0.6),
        z + (r() - 0.5) * s * 0.8,
        s * (0.25 + r() * 0.25),
        s * (0.25 + r() * 0.3),
        s * (0.25 + r() * 0.25),
        r() < 0.5 ? 'leaf1' : 'leaf2',
        R.leaf,
        { lump: 0.35, seg: 6, sway: 0.12 },
      );
  }
  pot(x, y, z, s, seed) {
    this.cyl(x, y, z, s * 0.28, s * 0.36, s * 0.55, 'pot', R.tank, { seg: 7 });
    this.plant(x, y + s * 0.5, z, s, seed);
  }
  geometry() {
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(this.p), 3));
    g.setAttribute('normal', new THREE.BufferAttribute(new Float32Array(this.n), 3));
    g.setAttribute('color', new THREE.BufferAttribute(new Float32Array(this.c), 3));
    g.setAttribute('aux', new THREE.BufferAttribute(new Float32Array(this.a), 4));
    g.setAttribute('luv', new THREE.BufferAttribute(new Float32Array(this.u), 4));
    g.setIndex(new THREE.BufferAttribute(new Uint32Array(this.ix), 1));
    g.computeBoundingSphere();
    return g;
  }
  person(j, col) {
    // j: joints. limbs are tapered tubes with round ends
    const k = this.st.fat || 1,
      limb = (a, b, r1, r2, c) => {
        this.tube(a, b, r1 * k, r2 * k, c, R.person, { seg: 7, exact: 1 });
        this.ball(b.x, b.y, b.z, r2 * k, r2 * k, r2 * k, c, R.person, { seg: 6 });
      };
    const { hip, neck, head, lk, lf, rk, rf, le, lh, re, rh } = j;
    const s = neck.clone().lerp(hip, 0.12);
    limb(hip, lk, 0.1, 0.075, col.trous);
    limb(lk, lf, 0.075, 0.055, col.trous);
    limb(hip, rk, 0.1, 0.075, col.trous);
    limb(rk, rf, 0.075, 0.055, col.trous);
    for (const f of [lf, rf])
      this.box(f.x + (j.face || 1) * 0.05, f.y, f.z, 0.27 * k, 0.12 * k, 0.13 * k, 'rubber', R.person, { exact: 1 });
    this.tube(hip.clone().add(V(0, -0.2, 0)), s, 0.21 * k, 0.16 * k, col.coat, R.person, { seg: 8, exact: 1 });
    this.ball(s.x, s.y, s.z, 0.17 * k, 0.1 * k, 0.17 * k, col.coat, R.person, { seg: 7 });
    limb(s, le, 0.075, 0.06, col.coat);
    limb(le, lh, 0.06, 0.045, col.coat);
    limb(s, re, 0.075, 0.06, col.coat);
    limb(re, rh, 0.06, 0.045, col.coat);
    for (const h of [lh, rh]) this.ball(h.x, h.y, h.z, 0.06 * k, 0.06 * k, 0.06 * k, 'skin', R.person, { seg: 6 });
    this.tube(neck, head, 0.055 * k, 0.055 * k, 'skin', R.person, { seg: 6, exact: 1 });
    this.ball(head.x, head.y, head.z, 0.125 * k, 0.15 * k, 0.125 * k, 'skin', R.person, { seg: 8 });
    if (col.hat) {
      this.cyl(head.x, head.y + 0.05 * k, head.z, 0.24 * k, 0.03, 0.17 * k, col.hat, R.person, { seg: 9, exact: 1 });
    } else {
      this.ball(head.x - (j.face || 1) * 0.03, head.y + 0.05, head.z, 0.14 * k, 0.13 * k, 0.14 * k, 'hair', R.person, {
        seg: 7,
      });
      this.ball(head.x - (j.face || 1) * 0.15, head.y + 0.1, head.z, 0.07 * k, 0.07 * k, 0.07 * k, 'hair', R.person, {
        seg: 6,
      });
    }
  }
}

// ---- pieces -----------------------------------------------------------------
const FL = 3,
  F0 = -0.9; // storey height; floor k sits at 3k-.9 so the water cuts through a storey
let shopN = 0;
function facade(b, W, k0, k1, wall, seed, plan = {}, o = {}) {
  const r = rng(seed),
    nb = Math.round(W / 3),
    bw = W / nb,
    D = b.st.det ?? 1;
  for (let k = k0; k <= k1; k++) {
    const y = k * FL + F0,
      under = y + 2.4 < 0;
    b.box(W / 2, y, 0.06, W, 0.22, 0.3, 'slab', R.wall, { exact: 1 });
    for (let i = 0; i < nb; i++) {
      const x = (i + 0.5) * bw,
        q = r(),
        key = k + ',' + i;
      b.push(x, y, 0);
      if (under || k === 0) {
        // drowned storeys: plain windows, a few still lit
        const lit = o.lit && o.lit.includes(key);
        b.box(0, 1.45, 0.03, 1.7, 1.5, 0.12, 'frame', R.wall, { exact: 1 });
        b.box(0, 1.45, 0.08, 1.45, 1.25, 0.08, lit ? 'lit' : 'glass', lit ? R.lit : R.glass, { exact: 1 });
        if (q < 0.3) b.box(0.1, 0.4, 0.5, 2, 0.12, 1.1, 'slab', R.wall);
        b.pop();
        continue;
      }
      let kind =
        plan[key] ||
        (q < 0.24
          ? 'win'
          : q < 0.4
            ? 'garden'
            : q < 0.54
              ? 'cage'
              : q < 0.64
                ? 'tank'
                : q < 0.78
                  ? 'wash'
                  : q < 0.88
                    ? 'patch'
                    : 'shop');
      const lit = (plan[key] || '') === 'shop' || r() < (o.glow ?? 0.42);
      const win = (h = 1.3, w = 1.4, yy = 1.5) => {
        b.box(0, yy, 0.04, w + 0.28, h + 0.28, 0.16, 'frame', R.wood, {});
        b.box(0, yy, 0.1, w, h, 0.1, lit ? 'lit' : 'glass', lit ? R.lit : R.glass, { exact: 1 });
        b.box(0, yy, 0.17, 0.07, h, 0.05, 'frame', R.wood);
        if (D > 0.5) b.box(0, yy + 0.2, 0.17, w, 0.06, 0.05, 'frame', R.wood);
      };
      const rail = (w, d, c = 'steel') => {
        for (const s of [-1, 1]) b.box((s * w) / 2, 0.55, d, 0.06, 1, 0.06, c, R.metal);
        b.box(0, 1.03, d, w, 0.07, 0.07, c, R.metal);
        if (D > 0.4) {
          const n = 5;
          for (let e = 1; e < n; e++) b.box(-w / 2 + (w * e) / n, 0.55, d, 0.035, 1, 0.035, c, R.metal);
        }
        for (const s of [-1, 1]) b.box((s * w) / 2, 1.03, d / 2, 0.06, 0.06, d, c, R.metal);
      };
      const slab = (w, d) => {
        b.box(0, 0.02, d / 2, w, 0.16, d, 'slab', R.wall);
        b.tube(V(-w * 0.35, -0.55, 0.05), V(-w * 0.35, -0.05, d * 0.8), 0.04, 0.04, 'rust');
        b.tube(V(w * 0.35, -0.55, 0.05), V(w * 0.35, -0.05, d * 0.8), 0.04, 0.04, 'rust');
      };
      if (kind === 'win') {
        win();
        b.box(0, 0.72, 0.22, 1.8, 0.1, 0.4, 'slab', R.wall);
        if (r() < 0.6 * D) {
          b.box(0.95, 0.95, 0.4, 0.75, 0.55, 0.55, 'tank2', R.metal);
          b.box(0.95, 0.95, 0.69, 0.4, 0.4, 0.04, 'steel', R.metal);
        }
        if (r() < 0.5) for (let e = 0; e < 3; e++) b.pot(-0.5 + e * 0.42, 0.77, 0.28, 0.36, seed + i * 9 + e + k);
        if (r() < 0.4) b.box(-1.05, 1.5, 0.22, 0.5, 1.35, 0.06, r() < 0.5 ? 'sheet1' : 'cabin2', R.wood, { ry: -0.5 });
      }
      if (kind === 'garden') {
        win(2, 1.1, 1.15);
        slab(2.6, 1.4);
        rail(2.5, 1.35, 'steel');
        for (let e = 0; e < 4; e++) b.pot(-0.95 + e * 0.62, 0.1, 1.05, 0.75 + r() * 0.35, seed + e * 3 + k * 7 + i);
        b.plant(-1, 0.9, 1.45, 0.7, seed + k);
        b.plant(0.9, -0.5, 1.45, 0.6, seed + k + 5);
        if (r() < 0.6) b.tube(V(1.1, 0.1, 0.9), V(1.1, 2.3, 0.9), 0.03, 0.03, 'wood', R.wood);
        if (r() < 0.7) b.plant(1.1, 1.5, 0.9, 0.8, seed + k + 9);
      }
      if (kind === 'cage') {
        const d = 1.3 + r() * 0.5,
          c = ['sheet1', 'sheet2', 'sheet3'][(r() * 3) | 0];
        b.box(0, 1.3, d / 2, 2.5, 2.4, d, c, R.sheet);
        b.box(0, 0.62, d + 0.04, 2.45, 0.95, 0.07, ['sheet2', 'sheet3', 'tarp1'][(r() * 3) | 0], R.sheet);
        b.box(-0.05, 1.72, d + 0.03, 2, 0.95, 0.1, 'frame', R.wood);
        b.box(-0.05, 1.72, d + 0.08, 1.8, 0.78, 0.06, lit ? 'lit' : 'glass', lit ? R.lit : R.glass, { exact: 1 });
        for (let e = -1; e < 2; e++) b.box(e * 0.45 - 0.05, 1.72, d + 0.13, 0.05, 0.8, 0.04, 'frame', R.wood);
        b.box(0, 2.6, d / 2 + 0.15, 2.8, 0.09, d + 0.5, 'rust', R.sheet, { rx: 0.1 });
        for (const s of [-1, 1]) b.tube(V(s, -0.6, 0.05), V(s, 0.1, d * 0.9), 0.05, 0.05, 'rust');
        if (r() < 0.5) b.pot(0.8, 2.68, d * 0.6, 0.6, k + i);
      }
      if (kind === 'tank') {
        slab(2.4, 1.3);
        rail(2.3, 1.25, 'rust');
        win(1.2, 0.9, 1.6);
        b.cyl(0.55, 0.1, 0.75, 0.5, 0.5, 1.35, r() < 0.6 ? 'tank' : 'tank2', R.tank, { seg: 10 });
        b.cyl(0.55, 1.45, 0.75, 0.52, 0.16, 0.18, 'tank2', R.tank, { seg: 10 });
        b.tube(V(0.55, 1.2, 0.3), V(0.55, 3, 0.1), 0.045, 0.045, 'tank2');
        b.box(-0.7, 0.4, 0.8, 0.7, 0.6, 0.6, 'wood', R.wood);
        if (D > 0.4) b.box(-0.7, 0.85, 0.8, 0.5, 0.3, 0.4, 'sheet2', R.wood);
      }
      if (kind === 'wash') {
        win(1.2, 1.2, 1.5);
        for (const s of [-1, 1]) b.tube(V(s * 1.2, 2.1, 0), V(s * 1.2, 2.25, 1.3), 0.03, 0.03, 'steel');
        b.washing(V(-1.2, 2.24, 1.25), V(1.2, 2.24, 1.25), 0.06, 3, seed + k * 13 + i);
        if (r() < 0.5) b.washing(V(-1.2, 2.18, 0.75), V(1.2, 2.18, 0.75), 0.05, 3, seed + k * 17 + i + 4);
        slab(2.3, 0.7);
      }
      if (kind === 'patch') {
        b.box(-0.5, 1.4, 0.12, 1.5, 2.1, 0.08, 'sheet1', R.sheet, { rz: 0.03 });
        b.box(0.75, 1.2, 0.16, 1.1, 1.6, 0.08, 'sheet2', R.sheet, { rz: -0.04 });
        b.box(0.2, 2.2, 0.2, 1.3, 0.7, 0.07, 'sheet3', R.sheet);
        if (r() < 0.7)
          b.box(-0.5, 1.5, 0.18, 0.7, 0.7, 0.06, lit ? 'lit' : 'glass', lit ? R.lit : R.glass, { exact: 1 });
      }
      if (kind === 'door') {
        // a window used as the front door
        b.box(0, 1.15, 0.05, 1.35, 2.25, 0.2, 'frame', R.wood);
        b.box(0, 1.1, 0.12, 1.05, 2, 0.12, 'lit', R.lit, { exact: 1 });
        b.box(-0.88, 1.08, 0.42, 0.95, 2, 0.07, ['cabin2', 'cloth2', 'tarp2'][(r() * 3) | 0], R.wood, { ry: -0.9 });
        b.box(0, 2.42, 0.5, 1.9, 0.08, 1.1, 'tarp1', R.sheet, { rx: 0.25 });
        b.box(0, 0.1, 0.45, 1.3, 0.2, 0.7, 'wood', R.wood);
        b.pot(1, 0.05, 0.45, 0.7, k * 3 + i);
        b.lamp(0.75, 2.1, 0.4, 0.11);
        b.cloth(0.28, 2.1, 0.24, 0.5, 1.6, 'cloth2', { sway: 0.4 });
      }
      if (kind === 'shop') {
        slab(2.8, 1.6);
        win(1.7, 2, 1.45);
        b.box(0, 0.6, 1.45, 2.6, 0.95, 0.35, 'wood', R.wood);
        b.box(0, 1.1, 1.45, 2.7, 0.08, 0.6, 'wood2', R.wood);
        for (let e = 0; e < 5; e++) {
          b.box(-1 + e * 0.5, 1.28, 1.45, 0.38, 0.26, 0.4, ['cloth4', 'cloth2', 'leaf2', 'cloth1', 'tarp2'][e], R.tank);
        }
        for (let e = 0; e < (D > 0.4 ? 6 : 4); e++)
          b.box(
            (e - (D > 0.4 ? 2.5 : 1.5)) * (D > 0.4 ? 0.5 : 0.75),
            2.42,
            1.25,
            D > 0.4 ? 0.48 : 0.7,
            0.06,
            1.7,
            e % 2 ? 'cloth1' : 'tarp2',
            R.cloth,
            { rx: 0.32 },
          );
        for (const s of [-1, 1]) b.box(s * 1.3, 1.3, 1.5, 0.07, 2.3, 0.07, 'wood2', R.wood);
        b.lamp(-0.7, 1.95, 1.6, 0.14, 'lamp', 1.6);
        b.lamp(0.75, 1.9, 1.6, 0.12);
        if (y < 20) {
          const w = ['BREAD', 'TEA', 'KEYS', 'SOUP', 'RICE', 'TOOLS', 'FISH', 'ICE'][shopN % 8],
            h = 0.62;
          b.box(0, 3.0, 1.98, 2.7, 0.86, 0.07, 'nboard', R.wood);
          neonText(b, w, -w.length * h * 0.42 + 0.06, 2.7, 2.06, h, ['nred', 'namber', 'npink', 'njade'][shopN % 4], {
            dead: shopN % 3 === 1 ? [w.length - 1] : [],
            flick: shopN % 3 === 2 ? [1] : [],
          });
          shopN++;
        }
        for (let e = 0; e < 3; e++)
          b.tube(
            V(-0.2 + e * 0.25, 2.1, 1.7),
            V(-0.2 + e * 0.25, 1.75, 1.7),
            0.05,
            0.03,
            ['cloth2', 'leaf1', 'cloth4'][e],
            R.tank,
          );
      }
      b.pop();
    }
  }
  // riser pipes and cable bundles, running down into the water
  for (let i = 1; i < nb; i++)
    if (r() < 0.75) {
      const x = i * bw + (r() - 0.5) * 0.2;
      b.tube(V(x, k0 * FL, 0.16), V(x, k1 * FL + 2.4, 0.16), 0.07, 0.07, r() < 0.5 ? 'rust' : 'steel');
      if (D > 0.4 && r() < 0.7)
        b.tube(V(x + 0.2, -3, 0.14), V(x + 0.2, k1 * FL + 1.8, 0.14), 0.04, 0.04, 'cable', R.cable);
    }
}
function roof(b, W, D, y, seed, o = {}) {
  const r = rng(seed);
  b.box(W / 2, y + 0.35, -0.12, W, 0.7, 0.24, 'slab', R.wall);
  b.box(W / 2, y + 0.35, -D + 0.12, W, 0.7, 0.24, 'slab', R.wall);
  b.box(0.12, y + 0.35, -D / 2, 0.24, 0.7, D, 'slab', R.wall);
  b.box(W - 0.12, y + 0.35, -D / 2, 0.24, 0.7, D, 'slab', R.wall);
  for (const [x, z, s] of o.tanks || []) {
    for (const [i, j] of [
      [-1, -1],
      [1, -1],
      [1, 1],
      [-1, 1],
    ])
      b.box(x + i * s * 0.65, y + s * 0.5, z + j * s * 0.65, 0.12, s, 0.12, 'rust', R.metal);
    b.box(x, y + s, z, s * 2, 0.14, s * 2, 'wood', R.wood);
    b.cyl(x, y + s + 0.07, z, s * 0.88, s * 0.84, s * 1.7, r() < 0.5 ? 'tank' : 'tank2', R.tank, { seg: 12 });
    b.cyl(x, y + s * 2.75, z, s * 0.95, 0.08, s * 0.5, 'rust', R.sheet, { seg: 12 });
    for (const t of [0.4, 1.1]) b.cyl(x, y + s + t * s, z, s * 0.92, s * 0.92, 0.07, 'rust', R.metal, { seg: 12 });
    b.tube(V(x + s * 0.5, y + s, z + s * 0.6), V(x + s * 0.5, y - 1.5, 0.15), 0.05, 0.05, 'steel');
  }
  for (const [x, z, n] of o.solar || [])
    for (let i = 0; i < n; i++) {
      b.box(x + i * 1.5, y + 1.15, z, 1.35, 0.07, 1.9, 'panel', R.panel, { rx: 0.6 });
      b.box(x + i * 1.5, y + 0.55, z - 0.5, 0.07, 1.1, 0.07, 'steel', R.metal);
    }
  for (const [x, z, w, h, c] of o.huts || []) {
    b.box(x, y + h / 2, z, w, h, w * 0.8, c, R.sheet);
    b.box(x, y + h + 0.08, z, w + 0.6, 0.14, w * 0.8 + 0.6, 'rust', R.sheet, { rz: 0.06 });
    b.box(x, y + h * 0.5, z + w * 0.4 + 0.05, 0.9, 0.9, 0.08, 'lit', R.lit, { exact: 1 });
  }
  for (const [x, z, h] of o.masts || []) {
    b.cyl(x, y, z, 0.06, 0.03, h, 'steel', R.metal);
    for (let i = 0; i < 3; i++) b.box(x, y + h * (0.6 + i * 0.16), z, 1.1 - 0.3 * i, 0.04, 0.04, 'steel', R.metal);
  }
  for (const [x, z, s] of o.trees || []) {
    b.box(x, y + 0.4, z, s * 0.9, 0.7, s * 0.9, 'wood', R.wood);
    b.tube(V(x, y + 0.7, z), V(x + 0.1, y + s * 1.2, z), 0.09, 0.06, 'wood2', R.wood);
    for (let i = 0; i < 4; i++)
      b.plant(x + (r() - 0.5) * s, y + s * (0.9 + r() * 0.5), z + (r() - 0.5) * s * 0.6, s * 0.8, seed + i);
  }
}
// a walkway made of whatever turned up: each bay has its own deck, posts and rail
function walkway(b, A, Bp, w, seed, o = {}) {
  const r = rng(seed),
    L = Math.hypot(Bp.x - A.x, Bp.z - A.z),
    n = Math.max(2, Math.round(L / 2.1)),
    ry = -Math.atan2(Bp.z - A.z, Bp.x - A.x),
    sag = o.sag ?? 0.25;
  const P = (t) => b.at(A, Bp, sag, t);
  for (let i = 0; i < n; i++) {
    const p = P(i / n),
      q = P((i + 1) / n),
      m = p.clone().lerp(q, 0.5),
      l = L / n,
      sl = Math.atan2(q.y - p.y, l),
      k = r();
    b.push(m.x, m.y, m.z, ry, 0, sl);
    const ww = w * (0.9 + r() * 0.25);
    if (k < 0.42) {
      const np = (b.st.det ?? 1) > 0.4 ? 6 : 4;
      for (let e = 0; e < np; e++)
        b.box(
          -l / 2 + ((e + 0.5) * l) / np,
          (r() - 0.5) * 0.03,
          (r() - 0.5) * 0.08,
          (l / np) * 0.86,
          0.09,
          ww,
          r() < 0.5 ? 'wood' : 'wood2',
          R.wood,
        );
    } else if (k < 0.75) b.box(0, 0, 0, l * 0.99, 0.12, ww, ['steel', 'rust', 'sheet1'][(r() * 3) | 0], R.sheet);
    else {
      b.box(0, 0.02, 0, l * 0.98, 0.2, ww, ['sheet2', 'sheet3', 'cabin2'][(r() * 3) | 0], R.sheet);
    }
    for (const s of [-1, 1]) b.box(0, -0.16, s * w * 0.4, l * 1.02, 0.16, 0.1, 'rust', R.metal);
    if (o.truss) {
      for (const s of [-1, 1]) {
        b.tube(V(-l / 2, -0.95, s * w * 0.35), V(l / 2, -0.95, s * w * 0.35), 0.04, 0.04, 'rust');
        b.tube(V(-l / 2, -0.95, s * w * 0.35), V(0, -0.2, s * w * 0.35), 0.03, 0.03, 'rust');
        b.tube(V(0, -0.2, s * w * 0.35), V(l / 2, -0.95, s * w * 0.35), 0.03, 0.03, 'rust');
      }
    }
    const rk = r();
    for (const s of [-1, 1]) {
      if (o.near === s) continue;
      b.box(-l / 2 + 0.05, 0.52, s * w * 0.48, 0.07, 1.05, 0.07, r() < 0.5 ? 'steel' : 'wood2', R.metal);
      b.box(0, 1.02, s * w * 0.48, l, 0.06, 0.06, rk < 0.5 ? 'steel' : 'wood', R.metal);
      if (rk < (o.panels ?? 0.35))
        b.box(
          0,
          0.55,
          s * w * 0.48,
          l * 0.92,
          0.55,
          0.04,
          ['sheet1', 'tarp2', 'sheet3', 'cloth3'][(r() * 4) | 0],
          R.sheet,
        );
      else if (rk < 0.7) {
        b.tube(V(-l / 2, 0.15, s * w * 0.48), V(l / 2, 0.95, s * w * 0.48), 0.02, 0.02, 'steel');
        b.tube(V(-l / 2, 0.95, s * w * 0.48), V(l / 2, 0.15, s * w * 0.48), 0.02, 0.02, 'steel');
      } else b.box(0, 0.55, s * w * 0.48, l, 0.05, 0.04, 'steel', R.metal);
    }
    b.pop();
  }
}
function ladder(b, a, c, w = 0.6) {
  const n = Math.round(a.distanceTo(c) / 0.38),
    d = c.clone().sub(a),
    sx = Math.abs(d.x) > Math.abs(d.z) ? V(0, 0, w / 2) : V(w / 2, 0, 0);
  for (const s of [-1, 1])
    b.tube(a.clone().addScaledVector(sx, s), c.clone().addScaledVector(sx, s), 0.04, 0.04, 'steel');
  for (let i = 1; i < n; i++) {
    const p = a.clone().lerp(c, i / n);
    b.tube(p.clone().sub(sx), p.clone().add(sx), 0.03, 0.03, 'steel');
  }
}

function tug(b) {
  // bow is +x; about 8.4 m long; a stubby, over-mended working boat
  const NS = 16,
    NV = 7,
    L = 8.4;
  const hw = (t) =>
      1.42 *
      Math.pow(Math.max(0, 1 - Math.pow(Math.max(0, (t - 0.45) / 0.55), 2.4)), 0.62) *
      (t < 0.12 ? 0.82 + t * 1.5 : 1),
    sheer = (t) => 0.95 + 0.95 * Math.pow(t, 2.6) + 0.12 * Math.pow(1 - t, 3);
  const ring = (t, k) => {
    const a = k / NV,
      w = hw(t),
      top = sheer(t);
    const y = -0.9 + (top + 0.9) * a;
    const f = Math.pow(a, 0.42);
    return V(-L / 2 + L * t + 0.35 * a * t * t, y, w * f * (1 + 0.07 * Math.sin(a * 2.6)));
  };
  for (const [k0, k1, col] of [
    [0, 3, 'hull2'],
    [3, 6, 'hull'],
    [6, 7, 'cabin'],
  ])
    for (const s of [1, -1]) {
      b.begin(col, R.tug);
      const base = b.p.length / 3;
      for (let k = k0; k <= k1; k++)
        for (let i = 0; i <= NS; i++) {
          const t = i / NS,
            p = ring(t, k);
          const e = ring(Math.min(1, t + 0.02), k),
            f = ring(Math.max(0, t - 0.02), k),
            g = ring(t, Math.min(NV, k + 0.4)),
            h = ring(t, Math.max(0, k - 0.4));
          let n = e.sub(f).cross(g.sub(h));
          n.multiplyScalar(-1).normalize();
          if (n.z < 0 && t < 0.9) n.multiplyScalar(-1);
          p.z *= s;
          n.z *= s;
          b.v(p, n, t * L, p.y + 1, L, 3);
        }
      const w = NS + 1;
      for (let k = 0; k < k1 - k0; k++)
        for (let i = 0; i < NS; i++) {
          const q = base + k * w + i;
          b.quad(q, q + 1, q + w + 1, q + w);
        }
    }
  b.box(-L / 2 + 0.03, 0.02, 0, 0.1, 1.95, 2.2, 'hull', R.tug, {}); // transom
  // deck strips and rubbing band
  for (let i = 0; i < NS; i++) {
    const t = (i + 0.5) / NS,
      w = hw(t);
    b.box(-L / 2 + L * t, sheer(t) - 0.42, 0, L / NS + 0.02, 0.08, w * 1.9, i % 2 ? 'wood' : 'wood2', R.wood, {
      exact: 1,
    });
    for (const s of [-1, 1]) {
      const p = ring(i / NS, NV),
        q = ring((i + 1) / NS, NV);
      p.z *= s;
      q.z *= s;
      b.tube(p, q, 0.075, 0.075, 'wood2', R.wood, { seg: 6 });
    }
  }
  // tyres
  for (const t of [0.12, 0.3, 0.48, 0.66])
    for (const s of [-1, 1]) {
      const p = ring(t, 5);
      b.push(p.x, p.y - 0.05, s * (p.z + 0.1));
      const N = 9;
      for (let i = 0; i < N; i++) {
        const a = (i / N) * 6.283,
          c = ((i + 1) / N) * 6.283;
        b.tube(
          V(Math.cos(a) * 0.31, Math.sin(a) * 0.31, 0),
          V(Math.cos(c) * 0.31, Math.sin(c) * 0.31, 0),
          0.125,
          0.125,
          'rubber',
          R.metal,
          { seg: 7, open: 1, exact: 1 },
        );
      }
      b.tube(V(0, 0.3, 0), V(0, 0.85, -0.05 * s), 0.02, 0.02, 'rope', R.cable);
      b.pop();
    }
  for (let i = 0; i < 4; i++)
    b.ball(L / 2 + 0.12, 1.25 - i * 0.27, 0, 0.2 - i * 0.012, 0.17, 0.3 - i * 0.03, 'rope', R.cable, { seg: 8 }); // bow pudding
  // mended plates
  for (const [t, w, h, c, y] of [
    [0.22, 0.9, 0.55, 'sheet1', 0.2],
    [0.41, 0.7, 0.6, 'cabin2', 0.35],
    [0.57, 1, 0.42, 'sheet3', 0.1],
  ]) {
    const p = ring(t, 4.6);
    b.box(p.x, y + 0.25, p.z + 0.05, w, h, 0.08, c, R.sheet, { rx: -0.12, rz: 0.03 });
  }
  // wheelhouse: too tall, slightly crooked
  b.push(-0.55, 0.72, 0, 0, 0, -0.035);
  b.box(0, 0.62, 0, 2.7, 1.25, 1.75, 'cabin', R.tug, {});
  b.box(0.35, 1.98, 0, 1.75, 1.55, 1.6, 'cabin', R.tug, {});
  b.box(0.35, 2.83, 0, 2.25, 0.14, 2.05, 'cabin2', R.tug);
  b.box(0.42, 2.95, 0, 1.7, 0.12, 1.5, 'cabin2', R.tug);
  b.box(0.35, 2.2, 0.8, 1.45, 0.72, 0.08, 'frame', R.wood);
  for (const x of [-0.02, 0.7]) b.box(x, 2.2, 0.84, 0.6, 0.58, 0.07, 'lit', R.lit, { exact: 1 });
  b.box(1.22, 2.2, 0, 0.08, 0.75, 1.4, 'frame', R.wood);
  for (const z of [-0.35, 0.35]) b.box(1.26, 2.2, z, 0.06, 0.6, 0.55, 'lit', R.lit, { exact: 1 });
  b.box(-0.75, 0.72, 0.89, 0.8, 1.35, 0.07, 'cabin2', R.wood);
  b.cyl(-0.75, 1, 0.9, 0.0, 0.0, 0.01, 'glass', R.glass);
  for (const x of [0.25, 0.85]) {
    b.push(x, 0.8, 0.88, 0, Math.PI / 2);
    b.cyl(0, 0, 0, 0.21, 0.21, 0.08, 'funnel', R.metal, { seg: 10 });
    b.cyl(0, 0.06, 0, 0.14, 0.14, 0.05, 'lit', R.lit, { seg: 10 });
    b.pop();
  }
  // funnel with a different band from every owner
  b.cyl(-0.95, 1.25, -0.15, 0.36, 0.33, 0.8, 'hull', R.tug, { seg: 10 });
  b.cyl(-0.95, 2.05, -0.15, 0.33, 0.32, 0.35, 'cabin', R.tug, { seg: 10 });
  b.cyl(-0.95, 2.4, -0.15, 0.32, 0.34, 0.35, 'rubber', R.tug, { seg: 10 });
  b.box(-0.95, 1.75, 0.17, 0.36, 0.3, 0.08, 'sheet1', R.sheet);
  // roof garden, lamp, horn, mast
  b.pot(-0.1, 2.9, 0.45, 0.55, 3);
  b.pot(0.35, 2.9, 0.6, 0.42, 4);
  b.lamp(1.25, 3.12, 0, 0.17, 'lamp', 2);
  b.cyl(0.55, 3, -0.3, 0.05, 0.03, 1.9, 'wood2', R.wood);
  b.box(0.55, 4.2, -0.3, 0.05, 0.05, 1.2, 'wood2', R.wood);
  b.cloth(0.23, 4.85, -0.3, 0.6, 0.34, 'cloth2', { sway: 2 });
  b.tube(V(0.55, 4.8, -0.3), V(-1.9, 1.5, -0.2), 0.015, 0.015, 'rope', R.cable);
  b.cyl(0.85, 3, 0.4, 0.05, 0.12, 0.3, 'funnel', R.metal, { seg: 8 });
  b.pop();
  b.lamp(3.0, 1.75, 0.62, 0.11, 'njade', 0.5);
  b.lamp(2.8, 1.75, -0.62, 0.11, 'nred', 0.5);
  neon(b, [V(-1.3, 3.52, 1.09), V(-0.2, 3.56, 1.12), V(0.9, 3.6, 1.09)], 0.035, 'namber', 0.02);
  neonText(b, 'MAVIS', -1.06, 2.03, 0.9 + (b.st.thick > 1.3 ? 0.1 : 0), 0.36, 'nred', {
    s: 0.03,
    gap: 0.98,
    r: 0.032,
    pow: 0.22,
  });
  // working deck
  b.box(-3.05, 0.92, 0.35, 0.75, 0.55, 0.7, 'wood', R.wood, { ry: 0.2 });
  b.box(-3.1, 1.32, 0.3, 0.55, 0.35, 0.5, 'sheet3', R.wood, { ry: -0.15 });
  b.cyl(-2.35, 0.62, -0.4, 0.28, 0.28, 0.65, 'tank', R.tank, { seg: 9 });
  for (const s of [-1, 1]) b.cyl(-3.55, 0.6, s * 0.35, 0.09, 0.09, 0.65, 'hull2', R.metal);
  b.box(-3.55, 1.12, 0, 0.12, 0.12, 1, 'hull2', R.metal);
  for (let i = 0; i < 3; i++)
    b.cyl(2.2, 0.98 + i * 0.09, -0.35, 0.34 - i * 0.03, 0.34 - i * 0.03, 0.08, 'rope', R.cable, { seg: 9 });
  b.cyl(3.2, 1.2, 0, 0.1, 0.12, 0.5, 'hull2', R.metal);
  b.pot(1.3, 0.86, -0.7, 0.55, 8);
  for (const x of [-2.6, -3.9]) b.cyl(x, 0.9, 0.9, 0.035, 0.035, 1.5, 'steel', R.metal);
  for (const x of [-2.6, -3.9]) b.cyl(x, 0.9, -0.9, 0.035, 0.035, 1.5, 'steel', R.metal);
  for (let e = 0; e < 4; e++)
    b.box(-3.25, 2.42, -0.78 + e * 0.52, 1.75, 0.06, 0.5, e % 2 ? 'cloth1' : 'tarp1', R.cloth, { rz: 0.07 });
  // skipper: one boot on the bulwark, weight on the boathook
  b.push(2.42, 0.92, 0.28);
  const s = 1.12;
  const q = (x, y, z) => V(x * s, y * s, z * s);
  b.person(
    {
      face: 1,
      hip: q(-0.02, 0.88, 0),
      neck: q(0.1, 1.46, 0),
      head: q(0.16, 1.68, 0),
      lk: q(-0.08, 0.46, -0.1),
      lf: q(-0.14, 0.05, -0.12),
      rk: q(0.42, 0.86, 0.1),
      rf: q(0.5, 0.46, 0.1),
      le: q(0.36, 1.26, 0.2),
      lh: q(0.62, 1.42, 0.1),
      re: q(-0.16, 1.2, 0.2),
      rh: q(0.02, 0.96, 0.2),
    },
    { coat: 'coat1', trous: 'trous1', hat: 'funnel' },
  );
  b.tube(q(0.56, 0.02, 0.12), q(0.7, 2.5, 0.08), 0.028, 0.028, 'wood', R.wood);
  b.tube(q(0.7, 2.5, 0.08), q(0.86, 2.38, 0.08), 0.03, 0.02, 'steel');
  b.pop();
}

function crane(b) {
  // tower crane, drowned to the cab, mast leaning
  b.push(4.6, 0, -27, 0.35, 0, 0.13);
  const c = 'crane',
    w = 0.75;
  const lat = (L, w, st, col) => {
    for (const [i, j] of [
      [-1, -1],
      [1, -1],
      [1, 1],
      [-1, 1],
    ])
      b.box(i * w, L / 2, j * w, 0.17, L, 0.17, col, R.metal);
    for (let y = 0; y < L - 0.1; y += st)
      for (const s of [-1, 1]) {
        b.tube(V(-w, y, s * w), V(w, y + st, s * w), 0.05, 0.05, col);
        b.tube(V(s * w, y, -w), V(s * w, y + st, w), 0.05, 0.05, col);
        b.box(0, y, s * w, w * 2, 0.08, 0.08, col, R.metal);
        b.box(s * w, y, 0, 0.08, 0.08, w * 2, col, R.metal);
      }
  };
  b.push(0, -20, 0);
  lat(28, w, 1.75, c);
  b.pop();
  b.box(1.2, 7.1, 1, 1.7, 1.9, 1.6, 'crane2', R.sheet);
  b.box(1.25, 7.3, 1.83, 1.3, 1, 0.06, 'lit', R.lit, { exact: 1 });
  b.box(0, 8.3, 0, 2.2, 0.4, 2.2, c, R.metal);
  b.push(0, 8.5, 0);
  for (const [i, j] of [
    [-1, -1],
    [1, -1],
    [1, 1],
    [-1, 1],
  ])
    b.tube(V(i * 0.75, 0, j * 0.75), V(0, 3.6, 0), 0.08, 0.08, c);
  b.pop();
  // jib drooping to the left until its tip goes under
  b.push(-0.5, 8.7, 0, 0, 0, Math.PI / 2 + 0.52);
  const J = 17;
  for (const s of [-1, 1]) b.box(0, J / 2, s * 0.5, 0.13, J, 0.13, c, R.metal);
  b.box(-0.9, J / 2, 0, 0.13, J, 0.13, c, R.metal);
  for (let y = 0; y < J - 1; y += 1.4)
    for (const s of [-1, 1]) {
      b.tube(V(0, y, s * 0.5), V(-0.9, y + 0.7, 0), 0.04, 0.04, c);
      b.tube(V(-0.9, y + 0.7, 0), V(0, y + 1.4, s * 0.5), 0.04, 0.04, c);
    }
  b.pop();
  b.push(0.8, 8.8, 0, 0, 0, -Math.PI / 2 + 0.1);
  for (const s of [-1, 1]) b.box(0, 2.6, s * 0.5, 0.13, 5.2, 0.13, c, R.metal);
  b.box(0, 4.6, 0, 1.3, 1.1, 1.6, 'slab', R.wall);
  b.pop();
  b.tube(V(0, 12, 0), V(-9.6, 3.6, 0), 0.03, 0.03, 'cable', R.cable);
  b.tube(V(0, 12, 0), V(5, 9, 0), 0.03, 0.03, 'cable', R.cable);
  b.cable(V(-4.5, 6.4, 0), V(-4.3, 1.4, 0), 0, 0.03);
  b.box(-4.3, 1.1, 0, 0.4, 0.6, 0.25, 'rust', R.metal);
  b.pot(-0.2, 8.5, 1, 0.9, 5);
  b.pop();
}

// ---- neon: bent by hand, letter by letter ---------------------------------------
const GLY = {
  A: [
    [0, 0, 2, 6, 4, 0],
    [0.8, 2.4, 3.2, 2.4],
  ],
  B: [
    [0, 0, 0, 6, 2.6, 6, 3.4, 5.2, 3.4, 4, 2.6, 3.2, 0, 3.2],
    [2.6, 3.2, 3.9, 2.3, 3.9, 0.9, 2.8, 0, 0, 0],
  ],
  C: [[4, 5, 3, 6, 1, 6, 0, 5, 0, 1, 1, 0, 3, 0, 4, 1]],
  D: [[0, 0, 0, 6, 2.4, 6, 4, 4.4, 4, 1.6, 2.4, 0, 0, 0]],
  E: [
    [4, 6, 0, 6, 0, 0, 4, 0],
    [0, 3, 3, 3],
  ],
  F: [
    [4, 6, 0, 6, 0, 0],
    [0, 3, 3, 3],
  ],
  H: [
    [0, 0, 0, 6],
    [4, 0, 4, 6],
    [0, 3, 4, 3],
  ],
  I: [[2, 0, 2, 6]],
  K: [
    [0, 0, 0, 6],
    [4, 6, 0, 2.6],
    [1.2, 3.6, 4, 0],
  ],
  L: [[0, 6, 0, 0, 3.8, 0]],
  M: [[0, 0, 0, 6, 2, 2.6, 4, 6, 4, 0]],
  N: [[0, 0, 0, 6, 4, 0, 4, 6]],
  O: [[1, 0, 0, 1.2, 0, 4.8, 1, 6, 3, 6, 4, 4.8, 4, 1.2, 3, 0, 1, 0]],
  P: [[0, 0, 0, 6, 3, 6, 4, 5.2, 4, 3.8, 3, 3, 0, 3]],
  R: [
    [0, 0, 0, 6, 3, 6, 4, 5.2, 4, 3.8, 3, 3, 0, 3],
    [2, 3, 4, 0],
  ],
  S: [[4, 5.2, 3, 6, 1, 6, 0, 5, 0, 4, 1, 3.2, 3, 2.8, 4, 2, 4, 1, 3, 0, 1, 0, 0, 0.8]],
  T: [
    [0, 6, 4, 6],
    [2, 6, 2, 0],
  ],
  U: [[0, 6, 0, 1.1, 1, 0, 3, 0, 4, 1.1, 4, 6]],
  V: [[0, 6, 2, 0, 4, 6]],
  W: [[0, 6, 1, 0, 2, 4, 3, 0, 4, 6]],
  X: [
    [0, 0, 4, 6],
    [0, 6, 4, 0],
  ],
  Y: [
    [0, 6, 2, 3, 4, 6],
    [2, 3, 2, 0],
  ],
  8: [
    [
      2, 3.2, 0.7, 3.9, 0.7, 5.2, 2, 6, 3.3, 5.2, 3.3, 3.9, 2, 3.2, 0.3, 2.3, 0.3, 0.9, 1.4, 0, 2.6, 0, 3.7, 0.9, 3.7,
      2.3, 2, 3.2,
    ],
  ],
};
function neon(b, pts, r, col, s, mode = 0) {
  // mode 0 steady, 1 failing, 2 dead
  const rnd = mode === 2 ? 0.96 : mode === 1 ? 0.8 + s * 0.12 : s * 0.78;
  b.begin(col, R.neon, { rnd });
  for (let i = 0; i < pts.length - 1; i++)
    b.tube(pts[i], pts[i + 1], r, r, col, R.neon, { seg: 5, keep: 1, open: 1, exact: 1 });
  return rnd;
}
function neonText(b, str, x, y, z, h, col, o = {}) {
  const k = h / 6,
    r = o.r || Math.max(0.036, h * 0.052),
    s = o.s ?? b.r() * 0.5,
    n = str.length;
  [...str].forEach((ch, i) => {
    const ox = o.stack ? x : x + i * h * (o.gap || 0.86),
      oy = o.stack ? y - i * h * 1.18 : y,
      mode = (o.dead || []).includes(i) ? 2 : (o.flick || []).includes(i) ? 1 : 0,
      tl = o.slick ? 0 : (b.r() - 0.5) * 0.09;
    for (const l of GLY[ch] || []) {
      const p = [];
      for (let j = 0; j < l.length; j += 2) {
        const a = (l[j] - 2) * k * 0.98,
          c = (l[j + 1] - 3) * k;
        p.push(
          V(
            ox + 2 * k + a * Math.cos(tl) - c * Math.sin(tl) + (o.slick ? 0 : (b.r() - 0.5) * k * 0.35),
            oy + 3 * k + a * Math.sin(tl) + c * Math.cos(tl) + (o.slick ? 0 : (b.r() - 0.5) * k * 0.35),
            z + (o.slick ? 0 : b.r() * 0.03),
          ),
        );
      }
      neon(b, p, r, col, s, mode);
    }
    if (mode < 2) b.glow(ox + 2 * k, oy + 3 * k, z + 0.6, col, (0.3 + h * 0.42) * (mode ? 0.6 : 1) * (o.pow || 1), s);
  });
}
function signs(b, pA, pB) {
  // every sign has a job
  const post = (x, y0, y1, z) => b.tube(V(x, y0, z), V(x, y1, z), 0.05, 0.05, 'rust');
  {
    const p = pA(8.4),
      x = p[0] + 1.5,
      z = p[1] + 1.3;
    b.box(x + 0.36, 10.95, z - 0.12, 1.15, 3.1, 0.12, 'nboard', R.wood);
    post(x - 0.3, 9.2, 12.7, z - 0.15);
    neonText(b, 'TEA', x, 11.5, z, 0.8, 'nred', { stack: 1, flick: [2], s: 0.12, r: 0.05 }); // the tea room upstairs
    const c = [
      [0, 0.5, 0.08, 0, 0.72, 0, 0.8, 0.5],
      [0.8, 0.42, 1.05, 0.36, 1.05, 0.2, 0.76, 0.14],
      [0.25, 0.66, 0.15, 0.82, 0.28, 0.98],
      [0.52, 0.66, 0.42, 0.82, 0.55, 0.98],
    ];
    for (const l of c) {
      const q = [];
      for (let i = 0; i < l.length; i += 2) q.push(V(x - 0.05 + l[i], 12.72 + l[i + 1], z));
      neon(b, q, 0.04, 'ncream', 0.16);
    }
    b.glow(x + 0.4, 13.1, z + 0.5, 'ncream', 0.5, 0.16);
  }
  // repairs, down one level
  {
    const p = pB(7.4),
      x = p[0] - 3.0,
      z = p[1] + 2.6;
    b.box(x + 0.46, 11.9, z - 0.12, 1.4, 3.5, 0.12, 'nboard', R.wood);
    post(x + 1.5, 10, 14, z - 0.15);
    b.tube(V(x + 1.5, 13.2, z - 0.15), V(p[0], 13.2, p[1]), 0.04, 0.04, 'rust');
    b.tube(V(x + 1.5, 10.6, z - 0.15), V(p[0], 10.6, p[1]), 0.04, 0.04, 'rust');
    neonText(b, 'FIX', x, 12.5, z, 0.94, 'namber', { stack: 1, s: 0.2, r: 0.055 });
    neon(b, [V(x + 0.05, 9.95, z), V(x + 0.87, 9.95, z), V(x + 0.46, 9.5, z), V(x + 0.05, 9.95, z)], 0.05, 'nred', 0.2);
  }
  {
    const p = pB(10.6),
      x = p[0] - 2.9,
      z = p[1] + 1.6;
    const q = [];
    for (let i = 0; i <= 8; i++) {
      const a = Math.PI * (1 + i / 8);
      q.push(V(x + Math.cos(a) * 0.62, 6.7 + Math.sin(a) * 0.5, z));
    }
    q.push(V(x - 0.62, 6.7, z));
    neon(b, q, 0.05, 'npink', 0.1);
    for (const e of [-0.25, 0.05, 0.35])
      neon(
        b,
        [V(x + e, 6.85, z), V(x + e + 0.08, 7.05, z), V(x + e - 0.05, 7.22, z), V(x + e + 0.06, 7.42, z)],
        0.036,
        'ncream',
        0.1,
        e > 0.3 ? 1 : 0,
      );
    b.glow(x, 6.8, z + 0.6, 'npink', 1.1, 0.1);
  } // soup, by the bowl
  {
    b.push(-3.4, 0, -0.9);
    b.tube(V(-1.5, 2.45, 0), V(-1.5, 3.6, 0), 0.05, 0.05, 'rust');
    b.tube(V(1, 2.45, 0), V(1, 3.6, 0), 0.05, 0.05, 'rust');
    b.box(-0.25, 3.12, -0.1, 2.9, 0.92, 0.08, 'nboard', R.wood);
    neonText(b, 'FUEL', -1.52, 2.8, 0, 0.66, 'njade', { s: 0.05, flick: [1] });
    neon(b, [V(0.95, 3.42, 0), V(1.02, 2.86, 0)], 0.035, 'namber', 0.05);
    neon(b, [V(0.78, 3.06, 0), V(1.02, 2.82, 0), V(1.2, 3.08, 0)], 0.035, 'namber', 0.05);
    b.pop();
  } // where boats come alongside
  {
    const x = 2.0,
      y = 6.92,
      z = -2.02;
    neonText(b, 'LINE', x, y, z, 0.98, 'nsalv', { r: 0.062, slick: 1, dead: [3], s: 0.3, gap: 0.9 });
    for (let i = 0; i < 4; i++)
      b.tube(V(x + 0.35 + i * 0.88, y + 0.95, z - 0.05), V(x + 0.35 + i * 0.88, 8.0, z - 0.1), 0.025, 0.025, 'steel');
  } // four letters off a city sign, now marking the washing line
  {
    const p = pA(12.2),
      x = p[0] + 1.75,
      z = p[1] + 1.1;
    b.box(x, 6.6, z - 0.1, 1.05, 1.05, 0.1, 'cloth1', R.sheet);
    const e = 0.17,
      f = 0.42;
    neon(
      b,
      [
        [-e, f],
        [e, f],
        [e, e],
        [f, e],
        [f, -e],
        [e, -e],
        [e, -f],
        [-e, -f],
        [-e, -e],
        [-f, -e],
        [-f, e],
        [-e, e],
        [-e, f],
      ].map((q) => V(x + q[0], 6.6 + q[1], z)),
      0.036,
      'njade',
      0.02,
    );
    b.glow(x, 6.6, z + 0.6, 'njade', 0.8, 0.02);
  } // the nurse
  {
    const p = pB(7.2),
      c = V(p[0] - 0.2, 18.6, p[1] + 0.35),
      q = [],
      d = [];
    for (let i = 0; i <= 26; i++) {
      const a = (i / 26) * 6.283;
      const v = V(c.x + Math.cos(a) * 1.55, c.y + Math.sin(a) * 1.55, c.z);
      if (i <= 20) q.push(v);
      if (i >= 20) d.push(v);
    }
    neon(b, q, 0.075, 'nsalv', 0.08);
    neon(b, d, 0.075, 'nsalv', 0.08, 2);
    b.glow(c.x, c.y, c.z + 0.7, 'nsalv', 1.5, 0.08);
    for (const s of [-1, 1])
      b.tube(V(c.x + s * 0.9, 16.6, c.z - 0.1), V(c.x + s * 1.1, 17.6, c.z - 0.05), 0.05, 0.05, 'rust');
  } // a letter O, the ward's lighthouse
  b.push(-18.2, 0, -37.1, 0.21);
  neonText(b, 'ROOMS', 11.4, 22.2, 0.7, 2.0, 'npink', { stack: 1, dead: [2], flick: [4], s: 0.18, r: 0.12 });
  b.box(12.1, 18, 0.45, 2.6, 12.6, 0.2, 'nboard', R.wood);
  neonText(b, '8', 8.2, 2.0, 0.6, 2.2, 'namber', { r: 0.13, s: 0.0 });
  neon(
    b,
    [V(7.2, 1.5, 0.6), V(8, 1.8, 0.6), V(8.8, 1.5, 0.6), V(9.6, 1.8, 0.6), V(10.4, 1.5, 0.6)],
    0.12,
    'namber',
    0.0,
  );
  b.pop(); // beds to let; eight storeys of water under you
  for (const [x, z, c, s] of [
    [-2.7, -17, 'nred', 0.01],
    [6.0, -18.5, 'njade', 0.01],
    [2.6, -31, 'nred', 0.02],
  ]) {
    b.cyl(x, -0.5, z, 0.5, 0.42, 0.75, c === 'nred' ? 'hull' : 'cabin2', R.tank, { seg: 9 });
    for (const [i, j] of [
      [-1, 0],
      [1, 0],
      [0, 1],
    ])
      b.tube(V(x + i * 0.35, 0.2, z + j * 0.35), V(x, 1.6, z), 0.035, 0.035, 'steel');
    b.lamp(x, 1.72, z, 0.19, c, 1.1);
  } // keep the channel between red and green
  {
    const p = pA(3),
      q = pA(13.6);
    const a = V(p[0] + 2.5, 4.7, p[1] + 1.1),
      c = V(q[0] + 2.5, 4.6, q[1] + 1.1);
    b.cable(a, c, 0.35, 0.016, 'cable', 9);
    for (let i = 1; i < 9; i++) {
      const e = b.at(a, c, 0.35, i / 9);
      b.lamp(e.x, e.y - 0.12, e.z, 0.085, ['nred', 'namber', 'npink', 'ncream', 'njade'][i % 5], 0.35);
    }
  }
  {
    const p = pB(1.5),
      q = pB(12.6);
    const a = V(p[0] - 2.4, 7.6, p[1] + 0.9),
      c = V(q[0] - 2.4, 7.5, q[1] + 0.9);
    b.cable(a, c, 0.4, 0.016, 'cable', 9);
    for (let i = 1; i < 9; i++) {
      const e = b.at(a, c, 0.4, i / 9);
      b.lamp(e.x, e.y - 0.12, e.z, 0.085, ['ncream', 'npink', 'namber', 'njade', 'nred'][i % 5], 0.35);
    }
  }
}
// ---- the city: just across the water, on a sheer white wall, with no way over ----
const CX = { exact: 1 },
  WY = 9,
  WZ = -125;
function city(b) {
  const r = rng(41),
    P = 'cwhite';
  b.box(0, 2.5, WZ - 273, 3200, 13, 546, P, R.white, CX);
  b.box(0, WY + 0.18, WZ + 0.1, 3200, 0.36, 0.4, 'cstrip', R.strip, CX);
  b.box(0, 1.2, WZ + 0.1, 3200, 0.22, 0.3, 'cstrip', R.strip, CX);
  const screen = (x, y, z, w, h, cell) => {
    b.box(x, y, z - 0.4, w + 1.2, h + 1.2, 0.8, P, R.white, CX);
    b.box(x, y, z, w, h, 0.3, 'cwhite', R.ad, { ...CX, rnd: (cell + 0.5) / 8 });
  };
  const tuft = (x, y, z, w, n) => {
    for (let i = 0; i < n; i++)
      b.ball(
        x + (i / (n - 1 || 1) - 0.5) * w,
        y + 0.8 + r() * 0.8,
        z + (r() - 0.5) * 1.5,
        1.5 + r() * 1.1,
        1.4 + r() * 1.2,
        1.4,
        'cgreen',
        R.garden,
        { seg: 6, lump: 0.2 },
      );
  };
  const T = (x, z, w, h, k, seg = 20) => {
    const c = r() < 0.5 ? 'city' : 'city2',
      y0 = WY;
    if (k === 0) {
      let y = y0,
        s = w;
      [0.38, 0.27, 0.2, 0.15].forEach((f, i) => {
        const hh = h * f;
        b.box(x, y + hh / 2, z, s, hh, s * 0.8, c, R.city, CX);
        y += hh;
        b.box(x, y + 0.15, z, s + 0.7, 0.5, s * 0.8 + 0.7, 'cstrip', R.strip, CX);
        tuft(x, y + 0.3, z + s * 0.36, s * 0.86, Math.max(3, Math.round(s / 3)));
        s *= 0.78;
      });
      b.cyl(x, y, z, 0.8, 0.1, h * 0.16, P, R.white, { seg: 6, exact: 1 });
    }
    if (k === 1) {
      b.cyl(x, y0, z, w * 0.5, w * 0.4, h, c, R.city, { seg, exact: 1 });
      for (let i = 1; i <= 5; i++)
        b.cyl(
          x,
          y0 + (h * i) / 5 - 0.3,
          z,
          w * (0.5 - (0.1 * i) / 5) + 0.35,
          w * (0.5 - (0.1 * i) / 5) + 0.35,
          0.55,
          'cstrip',
          R.strip,
          { seg, exact: 1 },
        );
      b.ball(x, y0 + h, z, w * 0.4, w * 0.34, w * 0.4, P, R.city, { seg: 12 });
      b.cyl(x, y0 + h + w * 0.3, z, 0.5, 0.06, h * 0.18, P, R.white, { seg: 5, exact: 1 });
    }
    if (k === 2) {
      for (const s of [-1, 1])
        b.box(
          x + s * w * 0.34,
          y0 + h * (s < 0 ? 0.5 : 0.43),
          z,
          w * 0.34,
          h * (s < 0 ? 1 : 0.86),
          w * 0.6,
          c,
          R.city,
          CX,
        );
      for (const f of [0.35, 0.62]) {
        b.box(x, y0 + h * f, z + 1, w * 0.9, 2.4, w * 0.55, P, R.white, CX);
        tuft(x, y0 + h * f + 1.2, z + w * 0.2, w * 0.34, 3);
        b.box(x, y0 + h * f - 1.3, z + w * 0.31, w, 0.35, 0.35, 'cstrip', R.strip, CX);
      }
      tuft(x + w * 0.34, y0 + h * 0.86, z + w * 0.2, w * 0.3, 3);
    }
    if (k === 3) {
      b.cyl(x, y0, z, w * 0.22, w * 0.16, h * 0.86, c, R.city, { seg: 14, exact: 1 });
      b.cyl(x, y0 + h * 0.7, z, w * 0.2, w * 0.62, h * 0.05, P, R.white, { seg: 24, exact: 1 });
      b.cyl(x, y0 + h * 0.75, z, w * 0.63, w * 0.63, 0.8, 'cstrip', R.strip, { seg: 24, exact: 1 });
      b.cyl(x, y0 + h * 0.755, z, w * 0.6, w * 0.34, h * 0.06, c, R.city, { seg: 24, exact: 1 });
      b.cyl(x, y0 + h * 0.86, z, w * 0.1, 0.1, h * 0.22, P, R.white, { seg: 6, exact: 1 });
    }
    if (k === 4) {
      const n = 12;
      for (let i = 0; i < n; i++) {
        const s = w * (1 - i * 0.028);
        b.box(x, y0 + (h * (i + 0.5)) / n, z, s, h / n + 0.02, s, c, R.city, { ...CX, ry: -0.5 + i * 0.085 });
      }
      b.cyl(x, y0 + h, z, 1, 0.1, h * 0.12, P, R.white, { seg: 6, exact: 1 });
    }
  };
  // composed for the gap, seen from the walkway
  T(0, -166, 20, 96, 0);
  screen(-1, 51, -155.6, 17, 30, 0);
  screen(17, 47, -168, 12, 21, 4);
  b.box(17, 30, -176, 15, 62, 14, P, R.city, CX);
  T(-19, -162, 15, 70, 1);
  screen(-30, 96, -182, 17, 30, 2);
  T(-37, -196, 24, 128, 4);
  T(17, -212, 24, 150, 1);
  T(38, -184, 24, 112, 2);
  screen(37, 92, -174.4, 21, 37, 1);
  screen(38, 44, -172, 18, 24, 6);
  T(63, -176, 22, 86, 0);
  screen(62, 64, -165, 15, 24, 5);
  T(84, -205, 26, 142, 3);
  T(-62, -180, 24, 104, 2);
  T(-88, -206, 28, 150, 1);
  T(4, -262, 30, 186, 4);
  T(56, -258, 28, 164, 4);
  T(104, -168, 24, 92, 1);
  T(-112, -170, 26, 96, 0);
  screen(-112, 60, -157, 16, 26, 3);
  screen(-60, 66, -171, 14, 24, 6);
  for (let i = 0; i < 30; i++) {
    const s = i % 2 ? 1 : -1;
    T(s * (135 + i * 17 + r() * 12), -165 - r() * 90, 20 + r() * 12, 60 + r() * 110, (r() * 5) | 0, 12);
    if (i < 10) screen(s * (130 + i * 18), 40 + r() * 30, -150, 13, 22, i % 8);
  }
  // pleasure gardens on the front: domes, clipped trees, lamp globes
  for (const [x, R0] of [
    [-9, 6.5],
    [7, 4.6],
    [46, 8],
    [-48, 8],
    [88, 7],
    [-90, 7],
  ]) {
    b.ball(x, WY, -144, R0, R0 * 0.9, R0, P, R.city, { seg: 14 });
    b.cyl(x, WY, -144, R0 + 0.4, R0 + 0.4, 0.6, 'cstrip', R.strip, { seg: 18, exact: 1 });
  }
  for (let i = 0; i < 44; i++) {
    const x = -150 + i * 7;
    b.cyl(x, WY, -129, 0.12, 0.1, 2.6, P, R.white, { seg: 5, exact: 1 });
    b.ball(x, WY + 3.2, -129, 1.25, 1.25, 1.25, 'cgreen', R.garden, { seg: 7 });
    b.ball(x + 3.5, WY + 2.7, -126.6, 0.42, 0.42, 0.42, 'cstrip', R.strip, { seg: 6 });
    b.cyl(x + 3.5, WY, -126.6, 0.07, 0.07, 2.4, P, R.white, { seg: 4, exact: 1 });
  }
  b.box(0, 31.4, -141, 3200, 0.9, 3.4, P, R.white, CX);
  b.box(0, 30.8, -139.3, 3200, 0.3, 0.3, 'cstrip', R.strip, CX);
  for (let i = -9; i < 12; i++) b.cyl(i * 24 + 9, WY, -141, 0.6, 1.3, 22, P, R.white, { seg: 8, exact: 1 });
  // the crowd: always out, always dressed up
  const cs = ['#ffb7c8', '#ffffff', '#ffe08a', '#9fe0ff', '#c9b6ff', '#ff8f7a', '#b6f0d0', '#33405e'];
  for (let i = 0; i < 560; i++) {
    const q = i < 430,
      x = q ? -55 + r() * 140 : (r() - 0.5) * 520,
      z = -126 - r() * r() * 11,
      h = 1.75 + r() * 0.4;
    b.box(x, WY + h / 2, z, 0.62, h, 0.4, cs[(r() * 8) | 0], R.crowd, CX);
    b.box(x, WY + h + 0.18, z, 0.36, 0.36, 0.3, '#8a6048', R.crowd, { ...CX, rnd: b.rnd });
  }
  // where the wheel stands
  for (const s of [-1, 1]) {
    b.tube(V(21 + s * 8, WY, -136), V(21, 29, -137), 0.45, 0.35, P, R.white, { exact: 1 });
    b.tube(V(21 + s * 8, WY, -140), V(21, 29, -139), 0.45, 0.35, P, R.white, { exact: 1 });
  }
}
function moving(st) {
  const out = {};
  const q = (id) => {
      const m = new Mesher(st);
      m.id = id;
      return m;
    },
    P = 'cwhite';
  const w = q(1210),
    R0 = 17;
  const N = 40;
  for (const z of [-1.2, 1.2])
    for (let i = 0; i < N; i++) {
      const a = (i / N) * 6.2832,
        c = ((i + 1) / N) * 6.2832;
      w.tube(
        V(Math.cos(a) * R0, Math.sin(a) * R0, z),
        V(Math.cos(c) * R0, Math.sin(c) * R0, z),
        0.42,
        0.42,
        'cstrip',
        R.strip,
        { seg: 4, open: 1, exact: 1 },
      );
    }
  for (let i = 0; i < 16; i++) {
    const a = (i / 16) * 6.2832;
    w.tube(V(0, 0, 0), V(Math.cos(a) * R0, Math.sin(a) * R0, 0), 0.16, 0.16, 'cstrip', R.strip, {
      seg: 3,
      open: 1,
      exact: 1,
    });
    w.ball(Math.cos(a) * (R0 + 1.2), Math.sin(a) * (R0 + 1.2), 0, 1.15, 1.15, 1.15, P, R.white, { seg: 8 });
  }
  w.cyl(0, 0, -1.6, 1.2, 1.2, 0.01, P, R.white, { seg: 8 });
  w.ball(0, 0, 0, 1.5, 1.5, 1.7, P, R.white, { seg: 9 });
  out.wheel = w;
  const t = q(1300);
  for (let i = 0; i < 3; i++) {
    t.box(i * 11 - 11, 0, 0, 10.4, 3, 2.7, P, R.white, CX);
    t.box(i * 11 - 11, 0.35, 1.38, 9.6, 1.2, 0.08, 'cstrip', R.strip, CX);
  }
  t.ball(16.4, -0.1, 0, 1.8, 1.5, 1.35, P, R.white, { seg: 8 });
  t.ball(-16.4, -0.1, 0, 1.8, 1.5, 1.35, P, R.white, { seg: 8 });
  out.tram = t;
  const a = q(1400);
  a.ball(0, 0, 0, 14, 4.8, 4.8, P, R.white, { seg: 18 });
  a.box(0, 0, 4.72, 17, 5.4, 0.5, P, R.ad, { ...CX, rnd: 0.94 });
  a.box(0, -5.2, 0, 5, 1.1, 1.8, P, R.white, CX);
  a.box(0, -5.8, 0, 5.4, 0.25, 2, 'cstrip', R.strip, CX);
  for (const s of [-1, 1]) a.box(-12.6, s * 2.6, 0, 3.4, 3.2, 0.3, P, R.white, CX);
  out.ship = a;
  return out;
}

export function buildWard(st) {
  shopN = 0;
  const b = new Mesher(st),
    out = {};
  const A = 0.4363,
    sA = Math.sin(A),
    cA = Math.cos(A),
    An = [-12.3, 1.6],
    pA = (u) => [An[0] + u * sA, An[1] - u * cA];
  const Bt = 0.349,
    sB = Math.sin(Bt),
    cB = Math.cos(Bt),
    Bn = [5.8, -14],
    pB = (u) => [Bn[0] + u * sB, Bn[1] + u * cB];
  // Tower A (left, near, tall)
  b.push(An[0], 0, An[1], Math.PI / 2 - A);
  b.box(7.5, 0, -6.5, 15, 48, 13, 'wallA', R.wall, { exact: 1 });
  facade(
    b,
    15,
    -7,
    7,
    'wallA',
    11,
    {
      '1,0': 'tank',
      '1,1': 'door',
      '1,2': 'cage',
      '1,3': 'win',
      '1,4': 'garden',
      '2,0': 'shop',
      '2,1': 'cage',
      '2,2': 'garden',
      '2,3': 'wash',
      '2,4': 'cage',
      '3,0': 'garden',
      '3,1': 'win',
      '3,2': 'door',
      '3,3': 'shop',
      '3,4': 'patch',
      '4,0': 'cage',
      '4,1': 'garden',
      '4,2': 'cage',
      '4,3': 'garden',
      '4,4': 'win',
      '5,1': 'wash',
      '5,2': 'garden',
      '5,3': 'cage',
      '5,4': 'door',
      '6,3': 'tank',
      '6,4': 'garden',
    },
    { lit: ['-2,3', '-3,1', '-5,4', '-2,1'] },
  );
  roof(b, 15, 13, 24, 3, {
    tanks: [
      [3, -3, 1.6],
      [12.4, -2.6, 1.3],
    ],
    solar: [[6, -2, 3]],
    masts: [[9.8, -1, 5]],
    trees: [[13.8, -1.2, 1.6]],
  });
  b.pop();
  {
    const X = An[0] - 13 * cA,
      Z = An[1] - 13 * sA;
    b.push(X, 0, Z, -A);
    facade(b, 13, -3, 7, 'wallA', 29, {}, { lit: ['-2,2'] });
    b.pop();
  }
  // Tower B (right, lower, busier roof)
  b.push(Bn[0], 0, Bn[1], -(Math.PI / 2 - Bt));
  b.box(7.5, -3.75, -6.5, 15, 40.5, 13, 'wallB', R.wall, { exact: 1 });
  facade(
    b,
    15,
    -7,
    5,
    'wallB',
    53,
    {
      '1,0': 'cage',
      '1,1': 'garden',
      '1,2': 'win',
      '1,3': 'cage',
      '1,4': 'wash',
      '2,0': 'door',
      '2,1': 'win',
      '2,2': 'shop',
      '2,3': 'door',
      '2,4': 'garden',
      '3,0': 'garden',
      '3,1': 'cage',
      '3,2': 'garden',
      '3,3': 'tank',
      '3,4': 'door',
      '4,0': 'wash',
      '4,1': 'garden',
      '4,2': 'cage',
      '4,3': 'cage',
      '4,4': 'garden',
      '5,0': 'cage',
      '5,1': 'door',
      '5,2': 'wash',
      '5,3': 'garden',
    },
    { lit: ['-2,1', '-4,2', '-3,3'] },
  );
  roof(b, 15, 13, 16.5, 8, {
    tanks: [
      [2.2, -2.4, 1.35],
      [5.6, -4.6, 1.7],
    ],
    solar: [[8.6, -1.6, 2]],
    huts: [[11.5, -3, 3, 2.6, 'sheet2']],
    masts: [
      [7.2, -1, 4.4],
      [1, -1, 3],
    ],
    trees: [[4, -1.1, 1.5]],
  });
  b.pop();
  b.push(Bn[0] + 15 * sB, 0, Bn[1] + 15 * cB, Bt);
  facade(b, 13, -3, 5, 'wallB', 67, {}, { lit: ['-2,1'] });
  b.pop();
  // Tower C (behind, between)
  b.push(-18.2, 0, -37.1, 0.21);
  b.box(7, 1.5, -6, 14, 51, 12, 'wallC', R.wall, { exact: 1 });
  facade(b, 14, -4, 8, 'wallC', 83, {}, { lit: ['-2,3'], glow: 0.5 });
  roof(b, 14, 12, 27, 5, {
    tanks: [[11, -3, 1.8]],
    solar: [[4, -2, 3]],
    masts: [[8, -2, 6]],
    huts: [[3, -6, 3, 2.4, 'sheet1']],
  });
  b.pop();
  // the ward is alone out here: nothing but open water between it and the city wall
  // Walkways
  const y3 = 8.1,
    a3 = pA(6.6),
    b3 = pB(12.2);
  const W3a = V(a3[0] + 0.8, y3, a3[1] + 0.4),
    W3b = V(b3[0] - 0.9, y3 - 0.1, b3[1] + 0.3);
  walkway(b, W3a, W3b, 1.35, 5, { sag: 0.28, truss: 1, near: 1, panels: 0.12 }); // near rail left off so the person reads
  {
    const L = W3a.distanceTo(W3b);
    b.cable(W3a.clone().add(V(0, 0.95, 0.68)), W3b.clone().add(V(0, 0.95, 0.68)), 0.33, 0.025, 'rope', 14);
  }
  const a5 = pA(12.6),
    b5 = pB(4.4);
  walkway(b, V(a5[0] + 0.5, 14.1, a5[1]), V(b5[0] - 0.5, 14.1, b5[1]), 1.2, 17, { sag: 0.5 });
  {
    const p = pA(1.4),
      q = pA(14.6);
    walkway(b, V(p[0] + 1.9 * cA, 2.0, p[1] + 1.9 * sA), V(q[0] + 1.9 * cA, 2.0, q[1] + 1.9 * sA), 1.15, 23, {
      sag: 0,
    });
    for (let i = 0; i < 5; i++) {
      const u = pA(2 + i * 3);
      b.tube(
        V(u[0] + 1.9 * cA, -9, u[1] + 1.9 * sA),
        V(u[0] + 1.9 * cA, 2, u[1] + 1.9 * sA),
        0.1,
        0.1,
        i % 2 ? 'rust' : 'wood2',
        R.wood,
      );
    }
  }
  {
    const p = pB(0.6),
      q = pB(14.4);
    walkway(b, V(p[0] - 1.9 * cB, 5, p[1] + 1.9 * sB), V(q[0] - 1.9 * cB, 5, q[1] + 1.9 * sB), 1.1, 31, { sag: 0 });
    for (let i = 0; i < 5; i++) {
      const u = pB(1.5 + i * 3);
      b.tube(V(u[0] - 0.1, 3, u[1]), V(u[0] - 1.9 * cB, 4.9, u[1] + 1.9 * sB), 0.05, 0.05, 'rust');
    }
  }
  {
    const u = pB(10.5);
    ladder(b, V(u[0] - 2.0, 5, u[1] + 0.9), V(u[0] - 1.7, 8.1, u[1] + 1.3));
    const v = pB(4);
    ladder(b, V(v[0] - 2.0, -1, v[1] + 0.9), V(v[0] - 2.0, 5, v[1] + 0.9));
  }
  walkway(b, V(-5.2, 4.6, -38), V(3.4, 4.4, -27.4), 1.2, 43, { sag: 0.35 }); // the crane mast has become a bridge pier
  // Laundry, lights and cables across the gap
  {
    const p = pA(11),
      q = pB(7.5);
    const a = V(p[0] + 0.4, 12.6, p[1]),
      c = V(q[0] - 0.4, 12.4, q[1]);
    b.washing(a.clone().lerp(c, 0), a.clone().lerp(c, 0.0).set(-2.2, 14.05, -9.6), 0.12, 4, 7);
    b.washing(V(4.2, 14.0, -9.9), V(7, 14.05, -10), 0.08, 3, 9);
  }
  {
    const p = pA(4.5),
      q = pB(13.4);
    const a = V(p[0] + 1.6, 11.9, p[1] + 0.6),
      c = V(q[0] - 1.4, 11.2, q[1] + 0.4);
    b.cable(a, c, 1.0, 0.018, 'cable', 16);
    for (let i = 1; i < 12; i++) {
      const e = b.at(a, c, 1.0, i / 12);
      b.lamp(e.x, e.y - 0.13, e.z, 0.095, ['namber', 'nred', 'ncream', 'njade', 'npink'][i % 5], 0.5);
    }
  }
  {
    // the line being hung with washing, on the walkway
    const a = V(-3.9, y3 + 2.02, -2.35),
      c = V(4.3, y3 + 1.98, -2.25);
    for (const p of [a, c])
      b.tube(V(p.x, y3 - 0.4, p.z - 0.1), V(p.x, p.y + 0.15, p.z - 0.1), 0.045, 0.045, 'wood2', R.wood);
    b.washing(a, c, 0.12, 8, 99, [0.36, 0.8]);
  }
  for (const [u, ya, v, yb, s] of [
    [5, 19, 10, 16.6, 2],
    [9, 20.5, 6, 16.8, 1.4],
    [9.4, 20.3, 6.2, 16.6, 2.3],
    [14.8, 18, 0.5, 17.6, 1.2],
    [8, 6.6, 14, 6.9, 1.0],
  ]) {
    const p = pA(u),
      q = pB(v);
    b.cable(V(p[0] + 0.2, ya, p[1]), V(q[0] - 0.2, yb, q[1]), s, 0.028);
  }
  {
    const p = pA(15);
    b.cable(V(p[0], 17, p[1]), V(-5, 20, -39), 2, 0.04);
    b.cable(V(p[0], 20, p[1]), V(-6, 24, -39), 2.2, 0.04);
    const q = pB(0);
    b.cable(V(q[0], 14, q[1]), V(3.5, 8.6, -27), 1.4, 0.035);
    b.cable(V(q[0], 9, q[1]), V(3.5, 8, -27), 1, 0.035);
  }
  // improvised power: a transformer rack where all the cables meet
  {
    const u = pB(8.7);
    b.push(u[0] - 0.4, 9.2, u[1] + 0.15, -(Math.PI / 2 - Bt));
    b.box(0, 0.6, 0.3, 1.1, 1.5, 0.5, 'sheet3', R.metal);
    for (let i = 0; i < 4; i++) {
      b.box(-0.35 + i * 0.24, 1.45, 0.35, 0.18, 0.3, 0.22, 'rubber', R.metal);
      b.cable(V(-0.35 + i * 0.24, 1.55, 0.35), V(-1.6 + i * 1, 4 + i * 0.4, 0.2), 0.5, 0.02, 'cable', 6);
    }
    b.lamp(0.3, 0.8, 0.6, 0.07);
    b.pop();
  }
  // main walkway life: pots, jugs, basket, stool
  for (const [x, s] of [
    [-7.4, 0.9],
    [-6.7, 0.7],
    [6.4, 0.95],
    [7.1, 0.75],
  ])
    b.pot(x, y3 - 0.05, -3.15, s, (x * 3) | 0);
  b.box(1.35, y3 + 0.12, -2.5, 0.75, 0.42, 0.5, 'sheet3', R.wood);
  b.ball(1.35, y3 + 0.38, -2.5, 0.34, 0.2, 0.24, 'cloth1', R.cloth, { lump: 0.3, seg: 7 });
  b.cyl(-5.2, y3 - 0.05, -2.6, 0.2, 0.2, 0.5, 'tank', R.tank);
  b.cyl(-4.75, y3 - 0.05, -2.7, 0.2, 0.2, 0.45, 'cloth4', R.tank);
  // person hanging the wash: side-on, arms up
  {
    b.push(0.35, y3 - 0.09, -2.42);
    const s = 1.12,
      q = (x, y, z) => V(x * s, y * s, z * s);
    b.person(
      {
        face: -1,
        hip: q(0.03, 0.9, 0),
        neck: q(-0.03, 1.48, 0),
        head: q(-0.09, 1.7, 0),
        lk: q(-0.12, 0.48, 0.08),
        lf: q(-0.17, 0.05, 0.1),
        rk: q(0.14, 0.48, -0.08),
        rf: q(0.27, 0.06, -0.1),
        le: q(-0.32, 1.55, 0.1),
        lh: q(-0.5, 1.86, 0.04),
        re: q(-0.1, 1.72, 0.18),
        rh: q(-0.26, 1.95, 0.06),
      },
      { coat: 'coat2', trous: 'trous2' },
    );
    b.pop();
    b.cloth(-0.55, y3 + 1.93, -2.3, 0.95, 1.15, 'cloth1', {});
  }
  // floating landing and its stair
  b.push(-5.7, 0, -2.3, -0.05);
  for (let i = 0; i < 4; i++)
    for (const s of [-1, 1])
      b.tube(
        V(-3 + i * 2, 0.02, s * 0.95 - 0.4),
        V(-3 + i * 2, 0.02, s * 0.95 + 0.4),
        0.34,
        0.34,
        i % 2 ? 'tank' : 'rust',
        R.tank,
        { seg: 9 },
      );
  for (let i = 0; i < 13; i++)
    b.box(
      -3.6 + i * 0.6,
      0.44,
      (b.r() - 0.5) * 0.15,
      0.52,
      0.1,
      3 + (b.r() - 0.5) * 0.3,
      b.r() < 0.5 ? 'wood' : 'wood2',
      R.wood,
    );
  for (const [x, z] of [
    [-2.6, 1.3],
    [3.1, 1.3],
    [3.1, -1.3],
  ]) {
    b.cyl(x, -7, z, 0.13, 0.12, 9.4, 'wood2', R.wood);
    b.cyl(x, 2.4, z, 0.16, 0.05, 0.15, 'tank2', R.tank);
  }
  b.box(-1, 0.85, -0.7, 1.2, 0.8, 0.7, 'wood', R.wood);
  b.cyl(0.6, 0.48, -0.9, 0.3, 0.3, 0.8, 'tank', R.tank);
  b.box(1.5, 0.7, -0.8, 0.7, 0.45, 0.6, 'sheet2', R.wood, { ry: 0.3 });
  b.pot(2.4, 0.5, -1, 0.8, 2);
  b.lamp(3.1, 2.75, 1.3, 0.15, 'lamp', 1.6);
  b.box(-0.9, 1.4, -0.7, 0.4, 0.3, 0.4, 'cloth4', R.tank);
  b.pop();
  {
    const n = 7,
      a = V(-7.6, 1.95, -2.7),
      c = V(-6.2, 0.5, -1.6);
    for (let i = 0; i < n; i++) {
      const p = a.clone().lerp(c, (i + 0.5) / n);
      b.box(p.x, p.y, p.z, 0.34, 0.07, 1, 'wood', R.wood, { ry: -0.6 });
    }
  }
  // a skiff under tower B, and a raft garden out in the open
  b.push(6.1, 0, -6.5, 1.2);
  b.box(0, 0.2, 0, 2.9, 0.45, 1, 'cabin2', R.wood);
  b.box(0, 0.45, 0, 2.5, 0.1, 0.75, 'wood2', R.wood);
  b.box(1.6, 0.32, 0, 0.6, 0.35, 0.7, 'cabin2', R.wood, { rz: 0.35 });
  b.pop();
  b.push(-3.2, 0, -20, 0.3);
  b.box(0, 0.12, 0, 4, 0.3, 2.6, 'wood', R.wood);
  for (let i = 0; i < 8; i++) b.plant(-1.5 + (i % 4), 0.3, -0.6 + (i >> 2) * 1.2, 0.75, i + 20);
  b.box(1.5, 1, 0, 0.06, 1.7, 0.06, 'wood2', R.wood);
  b.pop();
  // the drowned low block between the towers, roof about two storeys down
  b.push(0.6, 0, -2, 0.12);
  b.box(0, -14.6, 0, 13, 17, 16, 'slab', R.wall, { exact: 1 });
  for (let i = 0; i < 3; i++) {
    b.box(-4 + i * 4, -5.9, 1.5, 2.2, 0.5, 5, 'wallC', R.wall, { exact: 1 });
    b.box(-4 + i * 4, -5.62, 1.5, 1.7, 0.1, 4.4, i === 1 ? 'lit' : 'glass', i === 1 ? R.lit : R.glass, { exact: 1 });
    for (let e = 0; e < 4; e++)
      b.box(-4 + i * 4, -5.54, -0.1 + e * 1.05, 1.75, 0.09, 0.1, 'deep', R.deep, { exact: 1 });
    b.box(-4 + i * 4, -5.54, 1.5, 0.1, 0.09, 4.4, 'deep', R.deep, { exact: 1 });
  }
  b.push(0, -9.2, 8.02);
  for (let k = 0; k < 4; k++)
    for (let i = 0; i < 5; i++) {
      const l = (k * 5 + i) % 7 === 3;
      b.box(-5 + i * 2.5, -k * 3, 0, 1.6, 1.4, 0.1, l ? 'lit' : 'glass', l ? R.lit : R.glass, { exact: 1 });
    }
  b.pop();
  b.box(4.8, -5.2, -3, 1.6, 1.8, 1.6, 'deep', R.deep);
  b.pop();
  // where you stand: a rail, a pot and somebody's mug
  {
    const y = 4.42,
      z = 19.7;
    b.tube(V(-3, y + 0.05, z), V(0.2, y, z), 0.035, 0.035, 'steel');
    b.tube(V(0.05, y - 0.01, z), V(3, y + 0.04, z), 0.045, 0.045, 'wood', R.wood);
    for (const x of [-1.1, 0.02, 1.25])
      b.tube(V(x, 3, z + 0.04), V(x, y + 0.06, z + 0.04), 0.03, 0.03, 'wood2', R.wood);
  }
  signs(b, pA, pB);
  crane(b);
  city(b);
  out.static = b;
  const T = new Mesher(st);
  T.isTug = true;
  T.id = 700;
  T.r = rng(5);
  tug(T);
  T.id = 1;
  out.tug = T;
  // machinery still working below: a lit carriage on its track, and a big slow fan
  const Q = new Mesher(st);
  Q.id = 1100;
  Q.box(0, 0, 0, 3.4, 1.3, 1.3, 'deep', R.deep);
  for (let i = 0; i < 4; i++) Q.box(-1.2 + i * 0.8, 0.2, 0.67, 0.5, 0.45, 0.06, 'lit', R.lit, { exact: 1 });
  Q.box(1.74, -0.1, 0, 0.06, 0.4, 0.8, 'lit', R.lit, { exact: 1 });
  out.car = Q;
  const N = new Mesher(st);
  N.id = 1150;
  for (let i = 0; i < 5; i++) {
    N.push(0, 0, 0, i * 1.2566);
    N.box(1.1, 0, 0, 1.9, 0.1, 0.6, 'deep', R.deep, { rx: 0.35 });
    N.pop();
  }
  N.cyl(0, -0.2, 0, 0.3, 0.3, 0.5, 'deep', R.deep);
  out.fan = N;
  const M = new Mesher(st);
  M.id = 1180;
  for (let i = 0; i < 3; i++) {
    M.push(0, 0, 0, 0, 0, i * 2.0944);
    M.box(0, 0.75, 0, 0.2, 1.4, 0.05, i ? 'tank2' : 'sheet2', R.sheet);
    M.pop();
  }
  M.ball(0, 0, 0.05, 0.13, 0.13, 0.13, 'rust', R.metal, { seg: 6 });
  out.mill = M;
  out.extra = moving(st);
  return out;
}
