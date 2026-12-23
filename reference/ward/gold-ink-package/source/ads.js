// Eight invented adverts on one sheet. The city's screens turn over together, all at once.
import * as THREE from 'three';
export function adSheet() {
  const W = 256,
    H = 512,
    c = document.createElement('canvas');
  c.width = W * 4;
  c.height = H * 2;
  const g = c.getContext('2d');
  const F = (s, w = 600) => `${w} ${s}px "Familjen Grotesk","Helvetica Neue",Arial,sans-serif`;
  const gr = (...s) => {
    const a = g.createLinearGradient(0, 0, W * 0.35, H);
    s.forEach((k, i) => a.addColorStop(i / (s.length - 1), k));
    g.fillStyle = a;
    g.fillRect(0, 0, W, H);
  };
  const T = (t, y, s, col = '#fff', w = 600) => {
    g.fillStyle = col;
    g.font = F(s, w);
    g.textAlign = 'center';
    let k = s;
    while (g.measureText(t).width > W - 26 && k > 12) g.font = F(--k, w);
    g.fillText(t, W / 2, y);
  };
  const O = (x, y, r, f) => {
    g.fillStyle = f;
    g.beginPath();
    g.arc(x, y, r, 0, 7);
    g.fill();
  };
  const rad = (x, y, r, a, b) => {
    const q = g.createRadialGradient(x - r * 0.35, y - r * 0.4, r * 0.1, x, y, r);
    q.addColorStop(0, a);
    q.addColorStop(1, b);
    return q;
  };
  const D = [
    () => {
      gr('#ff9ec4', '#ffd3c4', '#fff3e6');
      O(128, 235, 96, 'rgba(255,255,255,.45)');
      g.fillStyle = '#fff';
      g.beginPath();
      g.roundRect(72, 190, 112, 150, 26);
      g.fill();
      const a = g.createLinearGradient(72, 0, 184, 0);
      a.addColorStop(0, '#ff5f9e');
      a.addColorStop(1, '#ffb35c');
      g.fillStyle = a;
      g.beginPath();
      g.roundRect(84, 228, 88, 100, 18);
      g.fill();
      g.fillStyle = '#d8a24a';
      g.fillRect(108, 140, 40, 50);
      T('OSSELINE', 84, 46, '#8a1f58');
      T('Wear the evening', 420, 29, '#8a1f58', 500);
    },
    () => {
      gr('#0e7bd8', '#58c8ff', '#eafcff');
      O(128, 210, 78, rad(128, 210, 78, '#fffbe0', '#ffd35c'));
      g.fillStyle = '#fff';
      for (const [x, w, h] of [
        [40, 44, 170],
        [92, 56, 250],
        [158, 48, 200],
      ]) {
        g.beginPath();
        g.roundRect(x, 512 - h, w, h + 30, [22, 22, 0, 0]);
        g.fill();
      }
      g.fillStyle = '#35a56a';
      for (const [x, y] of [
        [62, 340],
        [120, 262],
        [182, 312],
      ])
        O(x, y, 17, '#46bd7c');
      T('VESSALY', 86, 52);
      T('Live above it all', 126, 27, '#fff', 500);
    },
    () => {
      gr('#00c2b8', '#5fe8e0', '#d8fff8');
      for (let i = 0; i < 5; i++) {
        g.strokeStyle = 'rgba(255,255,255,.55)';
        g.lineWidth = 7;
        g.beginPath();
        for (let x = -10; x < 270; x += 6) g.lineTo(x, 330 + i * 34 + Math.sin(x * 0.045 + i) * 10);
        g.stroke();
      }
      O(128, 262, 74, rad(128, 262, 74, '#fff', '#ff7aa8'));
      O(128, 262, 34, '#46dcd4');
      T('NUVEMI', 92, 54, '#045c62');
      T('Sky baths, all night', 134, 25, '#045c62', 500);
    },
    () => {
      gr('#5b2df0', '#c04cff', '#ff7ad0');
      for (let i = 0; i < 9; i++)
        O(30 + i * 27, 70 + Math.sin(i * 2) * 24 + 30, 7 + (i % 3) * 5, ['#ffe45c', '#7af0ff', '#fff'][i % 3]);
      for (const [x, s, k] of [
        [86, 1, 1],
        [172, 1.08, -1],
      ]) {
        g.strokeStyle = '#fff';
        g.lineWidth = 17 * s;
        g.lineCap = 'round';
        g.lineJoin = 'round';
        const L = (p) => {
          g.beginPath();
          p.forEach((q) => g.lineTo(x + q[0] * k * s, 320 + q[1] * s));
          g.stroke();
        };
        L([
          [0, -60],
          [4, 0],
          [-20, 46],
          [-34, 92],
        ]);
        L([
          [4, 0],
          [32, 36],
          [18, 88],
        ]);
        L([
          [0, -56],
          [34, -84],
          [50, -124],
        ]);
        L([
          [0, -56],
          [-32, -40],
          [-44, -86],
        ]);
        O(x + 3 * k, 320 - 92 * s, 19 * s, '#fff');
      }
      T('ZEPHRA', 462, 50);
      T('Dance until Thursday', 494, 24, '#fff', 500);
    },
    () => {
      gr('#ff6a3c', '#ffb347', '#fff0b8');
      g.fillStyle = 'rgba(255,255,255,.92)';
      g.beginPath();
      g.moveTo(52, 190);
      g.lineTo(204, 190);
      g.lineTo(128, 300);
      g.fill();
      g.fillStyle = '#ff3f6c';
      g.beginPath();
      g.moveTo(74, 206);
      g.lineTo(182, 206);
      g.lineTo(128, 284);
      g.fill();
      g.fillStyle = '#fff';
      g.fillRect(122, 296, 12, 86);
      g.fillRect(84, 378, 88, 10);
      O(190, 176, 38, '#ff9a1f');
      O(190, 176, 30, '#ffd06a');
      T('ORVELLO', 90, 50);
      T('Pour another sunrise', 446, 25, '#a8321a', 500);
    },
    () => {
      gr('#101a54', '#3450d8', '#9fd0ff');
      const P = [
        [128, 150],
        [206, 214],
        [128, 356],
        [50, 214],
      ];
      ['#fff', '#bfe8ff', '#6fb8ff', '#e8f8ff'].forEach((f, i) => {
        g.fillStyle = f;
        g.beginPath();
        g.moveTo(128, 214);
        g.lineTo(...P[i]);
        g.lineTo(...P[(i + 1) % 4]);
        g.fill();
      });
      g.strokeStyle = '#fff';
      g.lineWidth = 5;
      for (const [x, y, r] of [
        [212, 140, 18],
        [52, 132, 12],
        [208, 330, 10],
      ]) {
        g.beginPath();
        g.moveTo(x - r, y);
        g.lineTo(x + r, y);
        g.moveTo(x, y - r);
        g.lineTo(x, y + r);
        g.stroke();
      }
      T('PLINTHE', 88, 50);
      T('Small, heavy, yours', 430, 27, '#fff', 500);
    },
    () => {
      gr('#ffe14a', '#ff9ad0', '#8a7bff');
      let s = 5;
      const r = () => (s = (s * 16807) % 2147483647) / 2147483647;
      for (let i = 0; i < 120; i++) {
        g.save();
        g.translate(r() * W, r() * H);
        g.rotate(r() * 6);
        g.fillStyle = ['#fff', '#ff4f8a', '#3fd0ff', '#ffd92e', '#7a4cff'][i % 5];
        g.fillRect(-7, -3, 15, 7);
        g.restore();
      }
      g.fillStyle = 'rgba(255,255,255,.9)';
      g.beginPath();
      g.roundRect(20, 186, 216, 132, 28);
      g.fill();
      T('TONIGHT', 246, 52, '#6a2be0');
      T('and every night', 290, 29, '#e03a8a', 500);
    },
    () => {
      gr('#b8f0c8', '#eaffd8', '#fff6d0');
      O(128, 270, 92, rad(128, 270, 92, '#ffe2a8', '#ff7a5c'));
      g.strokeStyle = 'rgba(220,70,60,.5)';
      g.lineWidth = 5;
      g.beginPath();
      g.moveTo(128, 180);
      g.quadraticCurveTo(98, 270, 134, 360);
      g.stroke();
      g.fillStyle = '#2f9a5c';
      g.beginPath();
      g.ellipse(164, 172, 42, 17, -0.5, 0, 7);
      g.fill();
      T('HALLOWAY ROOF', 84, 40, '#1c6a48');
      T('Picked this morning', 430, 27, '#1c6a48', 500);
    },
  ];
  D.forEach((d, i) => {
    g.save();
    g.translate((i % 4) * W, ((i / 4) | 0) * H);
    g.beginPath();
    g.rect(0, 0, W, H);
    g.clip();
    d();
    g.restore();
  });
  const t = new THREE.CanvasTexture(c);
  t.minFilter = THREE.LinearMipmapLinearFilter;
  t.generateMipmaps = true;
  t.anisotropy = 2;
  return t;
}
