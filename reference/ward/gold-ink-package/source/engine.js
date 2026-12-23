import * as THREE from 'three';
import { buildWard } from './scene.js';
import { LOOK as look, SURFACE_LIB, POST_LIB, KEYS } from './look.js';
import { adSheet } from './ads.js';
let time = 23.5,
  timeTo = null,
  rain = 0,
  rainTo = 0;
THREE.ColorManagement.enabled = false;
const canvas = document.getElementById('view');
const renderer = new THREE.WebGLRenderer({
  canvas,
  antialias: true,
  powerPreference: 'high-performance',
  preserveDrawingBuffer: !!window.__still,
});
renderer.outputColorSpace = THREE.LinearSRGBColorSpace;
renderer.autoClear = false;
renderer.info.autoReset = true;
const calm = matchMedia('(prefers-reduced-motion:reduce)').matches;
const cam = new THREE.PerspectiveCamera(60, 1, 0.5, 1600),
  GLSL3 = THREE.GLSL3,
  HF = THREE.HalfFloatType;

// tiling noise: R fractal, G fractal (other seed), B white, A cells
const noise = (() => {
  const N = 256,
    d = new Uint16Array(N * N * 4),
    H = THREE.DataUtils.toHalfFloat;
  let s = 9;
  const r = () => {
    s = (s * 16807) % 2147483647;
    return s / 2147483647;
  };
  const lat = [];
  for (let k = 0; k < 12; k++) {
    lat.push(Float32Array.from({ length: N * N }, r));
  }
  const f = (l, x, y, p) => {
    const q = N / p,
      X = x / q,
      Y = y / q,
      i = Math.floor(X),
      j = Math.floor(Y);
    let a = X - i,
      b = Y - j;
    a = a * a * (3 - 2 * a);
    b = b * b * (3 - 2 * b);
    const g = (u, v) => l[(((v % p) + p) % p) * N + (((u % p) + p) % p)];
    return (g(i, j) * (1 - a) + g(i + 1, j) * a) * (1 - b) + (g(i, j + 1) * (1 - a) + g(i + 1, j + 1) * a) * b;
  };
  for (let y = 0; y < N; y++)
    for (let x = 0; x < N; x++) {
      let a = 0,
        b = 0,
        w = 0.5,
        p = 8;
      for (let o = 0; o < 5; o++) {
        a += w * f(lat[o], x, y, p);
        b += w * f(lat[o + 5], x, y, p);
        w *= 0.5;
        p *= 2;
      }
      const i = (y * N + x) * 4;
      const st = (v) => H(Math.max(0, Math.min(1, (v / 0.96875 - 0.5) * 1.75 + 0.5)));
      d[i] = st(a);
      d[i + 1] = st(b);
      d[i + 2] = H(r());
      d[i + 3] = H(lat[11][y * N + x]);
    }
  const t = new THREE.DataTexture(d, N, N, THREE.RGBAFormat, HF);
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.minFilter = THREE.LinearMipmapLinearFilter;
  t.magFilter = THREE.LinearFilter;
  t.generateMipmaps = true;
  t.needsUpdate = true;
  return t;
})();

const U = {
  uT: { value: 0 },
  uN: { value: noise },
  uSun: { value: new THREE.Vector3() },
  uCam: { value: new THREE.Vector3() },
  uMir: { value: 1 },
  uRes: { value: new THREE.Vector2() },
  uPx: { value: 1 },
  uSh: { value: null },
  uShM: { value: new THREE.Matrix4() },
  uIV: { value: new THREE.Matrix4() },
  uIP: { value: new THREE.Matrix4() },
  uFwd: { value: new THREE.Vector3() },
  uS: { value: null },
  uG: { value: null },
  uM: { value: null },
  uC: { value: null },
  uB: { value: null },
  uDir: { value: new THREE.Vector2() },
  uCut: { value: 0 },
  uSunC: { value: new THREE.Vector3() },
  uAmbU: { value: new THREE.Vector3() },
  uAmbD: { value: new THREE.Vector3() },
  uZen: { value: new THREE.Vector3() },
  uHor: { value: new THREE.Vector3() },
  uFogC: { value: new THREE.Vector3() },
  uDeep: { value: new THREE.Vector3() },
  uShal: { value: new THREE.Vector3() },
  uFogD: { value: 0 },
  uWard: { value: 0 },
  uCity: { value: 0 },
  uAdv: { value: 0 },
  uRain: { value: 0 },
  uNight: { value: 0 },
  uDay: { value: 0 },
  uGI: { value: null },
  uGD: { value: null },
  uAd: { value: null },
};
const BASIC = `
  precision highp float;
  precision highp sampler2D;
  uniform sampler2D uN;
  uniform float uT,uPx,uMir;
  uniform vec3 uSun,uCam;
  uniform vec2 uRes;
  vec4 nz(vec2 p){
    return texture(uN,p);
  }
  float hash(vec2 p){
    vec3 q=fract(vec3(p.xyx)*.1031);
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
  }
  float tide(vec3 w){
    if(w.y<-.4) return .55+.35*nz(w.xz*.08+w.y*.09).r;
    float n=nz(vec2(w.x+w.z,w.y*.3)*.09).r, m=nz(vec2(w.x-w.z,0.)*.31).r;
    float y=w.y+(n-.5)*.7-(m-.5)*.35;
    float a=smoothstep(.75,.35,y)*.95;
    a=max(a,.52*smoothstep(1.62,1.5,y));
    a=max(a,.27*smoothstep(2.75,2.6,y));
    a+=.16*smoothstep(.09,.0,abs(y-1.55))+.13*smoothstep(.07,.0,abs(y-2.68));
    return clamp(a,0.,1.);
  }
`;
const SWAY = `
  uniform float uT;
  attribute vec4 aux;
  vec3 bend(vec3 p){
    float s=aux.w;
    if(s>0.){
      float g=.6+.4*sin(uT*.37+p.x*.11);
      p.z+=s*g*.26*sin(uT*1.55+p.x*1.1+p.y*.8+aux.z*2.);
      p.x+=s*.09*sin(uT*1.15+p.x*.6+aux.z*5.);
      p.y+=s*s*.03*sin(uT*1.6+p.x);
    }
    if(aux.x>17.5&&aux.x<18.5){
      float q=abs(mod(uT*(.05+aux.z*.12)+aux.z*17.,2.)-1.);
      p.x+=(q-.5)*(aux.z>.35?10.:.6);
      p.y+=abs(sin(uT*3.1+aux.z*6.283*.25))*.28*step(aux.z,.6);
    }
    return p;
  }
`;
const sceneMat = () =>
  new THREE.ShaderMaterial({
    glslVersion: GLSL3,
    side: THREE.DoubleSide,
    uniforms: U,
    vertexShader: `
  in vec3 color;
  attribute vec4 luv;
  ${SWAY} out vec3 vW,vN,vC;
  flat out vec4 vA;
  out vec4 vU;
  out float vD;
  uniform float uMir;
  void main(){
    vec4 w=modelMatrix*vec4(bend(position),1.);
    vN=mat3(modelMatrix)*normal;
    vN.y*=uMir;
    vec4 v=viewMatrix*w;
    vD=-v.z;
    w.y*=uMir;
    vW=w.xyz;
    vC=color;
    vA=aux;
    vU=luv;
    gl_Position=projectionMatrix*v;
  }
`,
    fragmentShader: `
  ${BASIC} in vec3 vW,vN,vC;
  flat in vec4 vA;
  in vec4 vU;
  in float vD;
  layout(location=0) out vec4 o0;
  layout(location=1) out vec4 o1;
  uniform sampler2D uSh;
  uniform mat4 uShM;
  float shadow(vec3 N){
    if(vW.z<-75.) return 1.;
    vec4 q=uShM*vec4(vW+N*.09,1.);
    vec3 p=q.xyz*.5+.5;
    if(any(lessThan(p.xy,vec2(0.)))||any(greaterThan(p.xy,vec2(1.)))) return 1.;
    float s=0.;
    float a=hash(gl_FragCoord.xy)*6.28;
    mat2 m=mat2(cos(a),sin(a),-sin(a),cos(a));
    for(int i=0;i<6;i++){
      float f=float(i)+.5;
      vec2 o=m*vec2(cos(f*2.4),sin(f*2.4))*sqrt(f/6.)*.0007;
      s+=step(p.z-.0016,dot(texture(uSh,p.xy+o).rgb,vec3(1.,1./255.,1./65025.)));
    }
    return s/6.;
  }
  ${SURFACE_LIB}   ${look.shade}   vec2 oct(vec3 n){
    n/=abs(n.x)+abs(n.y)+abs(n.z);
    return n.z>=0.?n.xy:(1.-abs(n.yx))*vec2(n.x>=0.?1.:-1.,n.y>=0.?1.:-1.);
  }
  void main(){
    if(uMir<0.&&vW.y<-.02) discard;
    vec3 N=normalize(vN);
    if(uMir>0.&&dot(N,vW-uCam)>0.) N=-N;
    o0=vec4(shade(vC,N,int(vA.x+.5),shadow(N)),vA.x);
    if(uMir<0.){
      o0.a=isC(int(vA.x+.5))?1.:.5;
    }
    o1=vec4(oct(N),vD,vA.y);
  }
`,
  });
const shadowMat = new THREE.ShaderMaterial({
  glslVersion: GLSL3,
  side: THREE.DoubleSide,
  uniforms: U,
  vertexShader: `
  ${SWAY} void main(){
    vec4 w=modelMatrix*vec4(bend(position),1.);
    gl_Position=projectionMatrix*viewMatrix*w;
    if((aux.x>11.5&&aux.x<12.5)||(aux.x>15.5&&aux.x<19.5)) gl_Position=vec4(9.);
  }
`,
  fragmentShader: `
  precision highp float;
  out vec4 o;
  void main(){
    vec3 e=fract(gl_FragCoord.z*vec3(1.,255.,65025.));
    e-=e.yzz*vec3(1./255.,1./255.,0.);
    o=vec4(e,1.);
  }
`,
});
const POST = `
  ${BASIC} uniform sampler2D uS,uG,uM,uC,uB;
  uniform mat4 uIV,uIP;
  uniform vec3 uFwd;
  layout(location=0) out vec4 o0;
  vec4 S(vec2 u){
    return texture(uS,u);
  }
  vec4 C(vec2 u){
    return texture(uC,u);
  }
  vec4 B(vec2 u){
    return texture(uB,u);
  }
  vec4 MR(vec2 u){
    return texture(uM,u);
  }
  float dz(vec2 u){
    return texture(uG,u).z;
  }
  vec3 dec(vec2 f){
    vec3 n=vec3(f,1.-abs(f.x)-abs(f.y));
    float t=max(-n.z,0.);
    n.x+=n.x>=0.?-t:t;
    n.y+=n.y>=0.?-t:t;
    return normalize(n);
  }
  vec3 nrm(vec2 u){
    return dec(texture(uG,u).xy);
  }
  vec3 rdir(vec2 u){
    vec4 q=uIP*vec4(u*2.-1.,1.,1.);
    return normalize(mat3(uIV)*(q.xyz/q.w));
  }
  bool hit(vec2 u,out vec3 P,out float tw,out float ts){
    vec3 rd=rdir(u);
    float d=dz(u);
    ts=d<=0.?1e5:d/dot(rd,uFwd);
    tw=rd.y<-1e-4?-uCam.y/rd.y:1e6;
    P=uCam+rd*tw;
    return tw<ts;
  }
  float depthAt(vec2 u){
    vec3 rd=rdir(u);
    float d=dz(u);
    if(d<=0.) return 99.;
    return -(uCam.y+rd.y*d/dot(rd,uFwd));
  }
  vec3 wav(vec2 p,float a,float s){
    vec2 q=p*s, m=vec2(uT*.010,uT*.0065);
    float e=.012;
    vec2 u=q*.6+m, v=q*1.1-m.yx*1.3;
    float c=nz(u).r,d=nz(v).g;
    vec2 g=vec2(nz(u+vec2(e,0.)).r-c,nz(u+vec2(0.,e)).r-c)+.7*vec2(nz(v+vec2(e,0.)).g-d,nz(v+vec2(0.,e)).g-d);
    return vec3(g.x,0.,g.y)*a*7.;
  }
  vec2 refr(vec2 u,vec3 n,float tw,float k){
    vec2 r=u+n.xz*vec2(.022,.030)*k/(.6+tw*.03);
    return depthAt(r)>0.?r:u;
  }
  vec3 edge(vec2 u,float w){
    vec2 e=w/uRes;
    vec4 c=texture(uG,u),a=texture(uG,u+vec2(e.x,0.)),b=texture(uG,u-vec2(e.x,0.)),d=texture(uG,u+vec2(0.,e.y)),f=texture(uG,u-vec2(0.,e.y));
    vec4 z=vec4(a.z,b.z,d.z,f.z);
    vec4 iz=mix(vec4(0.),1./max(z,vec4(.1)),step(.001,z));
    float i=c.z>0.?1./c.z:0.;
    float mx=max(max(max(iz.x,iz.y),max(iz.z,iz.w)),i)+1e-6;
    float l=max(abs(iz.x+iz.y-2.*i),abs(iz.z+iz.w-2.*i))/mx;
    vec3 n=dec(c.xy);
    float nd=0.;
    if(c.z>0.) nd=max(max(1.-dot(n,dec(a.xy)),1.-dot(n,dec(b.xy))),max(1.-dot(n,dec(d.xy)),1.-dot(n,dec(f.xy))));
    float id=max(max(step(.5,abs(a.w-c.w)),step(.5,abs(b.w-c.w))),max(step(.5,abs(d.w-c.w)),step(.5,abs(f.w-c.w))));
    return vec3(smoothstep(.012,.035,l),smoothstep(.10,.45,nd),id);
  }
`;
const VQ = `
  void main(){
    gl_Position=vec4(position.xy,0.,1.);
  }
`;
const quadScene = new THREE.Scene(),
  quad = new THREE.Mesh(new THREE.BufferGeometry());
quad.geometry.setAttribute('position', new THREE.BufferAttribute(new Float32Array([-1, -1, 0, 3, -1, 0, -1, 3, 0]), 3));
quad.frustumCulled = false;
quadScene.add(quad);
const qcam = new THREE.Camera();
const post = (body, extra = '') =>
  new THREE.ShaderMaterial({
    glslVersion: GLSL3,
    uniforms: U,
    depthTest: false,
    depthWrite: false,
    vertexShader: VQ,
    fragmentShader: POST + extra + body,
  });
const blurMat = post(
  `
  void main(){
    vec2 u=gl_FragCoord.xy/uSz;
    vec3 a=vec3(0.);
    float w=0.;
    for(int i=-4;i<=4;i++){
      float k=exp(-float(i*i)*.12);
      vec3 s=texture(uC,u+uDir*float(i)).rgb;
      if(uCut>0.) s=min(max(s-uCut,0.),vec3(4.));
      a+=s*k;
      w+=k;
    }
    o0=vec4(a/w,1.);
  }
`,
  `
  uniform vec2 uDir,uSz;
  uniform float uCut;
  \n
`,
);
U.uSz = { value: new THREE.Vector2() };
const fxaaMat = post(
  `
  float lm(vec3 c){
    return dot(c,vec3(.3,.59,.11));
  }
  void main(){
    vec2 r=1./uRes,u=gl_FragCoord.xy/uSz;
    vec3 m=C(u).rgb;
    float a=lm(C(u+vec2(-1.,-1.)*r).rgb),b=lm(C(u+vec2(1.,-1.)*r).rgb),c=lm(C(u+vec2(-1.,1.)*r).rgb),d=lm(C(u+r).rgb),e=lm(m);
    float mn=min(e,min(min(a,b),min(c,d))),mx=max(e,max(max(a,b),max(c,d)));
    vec2 k=vec2(-((a+b)-(c+d)),(a+c)-(b+d));
    float q=max((a+b+c+d)*.03125,.0078);
    k=clamp(k/(min(abs(k.x),abs(k.y))+q),-6.,6.)*r;
    vec3 A=.5*(C(u+k*(1./3.-.5)).rgb+C(u+k*(2./3.-.5)).rgb),D=A*.5+.25*(C(u-k*.5).rgb+C(u+k*.5).rgb);
    float l=lm(D);
    o0=vec4(l<mn||l>mx?A:D,1.);
  }
`,
  `
  uniform vec2 uSz;
  \n
`,
);

let W = null,
  mats = {},
  rts = {},
  root = null,
  tugG,
  carG,
  fanG,
  millG,
  resScale = 1,
  size = { w: 1, h: 1, d: 1 },
  shCam = new THREE.OrthographicCamera(-30, 30, 30, -30, 1, 140),
  view = { y: 0, p: 0, ty: 0, tp: 0 };
const scene = new THREE.Scene();
const rt = (w, h, n = 1, o = {}) => {
  const t = new THREE.WebGLRenderTarget(Math.max(2, w | 0), Math.max(2, h | 0), {
    count: n,
    type: HF,
    depthBuffer: false,
    minFilter: THREE.LinearFilter,
    magFilter: THREE.LinearFilter,
    generateMipmaps: false,
    ...o,
  });
  return t;
};

function load() {
  W = buildWard(look.build);
  root = new THREE.Group();
  scene.add(root);
  const mat = (mats.scene = sceneMat());
  const mk = (b, g = new THREE.Group()) => {
    const m = new THREE.Mesh(b.geometry(), mat);
    m.frustumCulled = false;
    g.add(m);
    root.add(g);
    return g;
  };
  mk(W.static);
  tugG = mk(W.tug);
  carG = mk(W.car);
  fanG = mk(W.fan);
  millG = mk(W.mill);
  fanG.position.set(-3.6, -5.1, 5.4);
  {
    const Bt = 0.349,
      u = 9.8;
    millG.position.set(5.8 + u * Math.sin(Bt) + 1, 20.4, -14 + u * Math.cos(Bt));
  }
  U.uAd.value = adSheet();
  newParts(mat);
  bakeInit();
  setTime();
  rts.shadow = rt(2048, 2048, 1, {
    type: THREE.UnsignedByteType,
    depthBuffer: true,
    minFilter: THREE.NearestFilter,
    magFilter: THREE.NearestFilter,
  });
  U.uSh.value = rts.shadow.texture;
  drawShadow();
  mats.comp = post(`
  ${POST_LIB} ${look.comp} void main(){
    vec2 u=gl_FragCoord.xy/uRes;
    vec3 P;
    float a,b;
    bool w=hit(u,P,a,b);
    o0=vec4(comp(u),min(w?a:b,6e4));
  }
`);
  mats.fin = post(`
  ${POST_LIB} ${look.fin} void main(){
    o0=vec4(fin(gl_FragCoord.xy/uRes),1.);
  }
`);
  resize(true);
}
// ---- time, weather and the ward's lamps ------------------------------------------
let movers = null,
  sparks = null,
  sunKey = '',
  bakeKey = -9,
  bakeAt = 0,
  G3 = null;
const V3 = (a) => new THREE.Vector3(...a);
const lin = (t, x) => {
  if (x <= t[0][0]) return t[0][1];
  for (let i = 1; i < t.length; i++)
    if (x <= t[i][0]) {
      const [a, p] = t[i - 1],
        [b, q] = t[i];
      return p + ((q - p) * (x - a)) / (b - a);
    }
  return t[t.length - 1][1];
};
const STOPS = [
  [3.8, 0],
  [6.25, 1],
  [9.5, 2],
  [16, 2],
  [19.25, 3],
  [21.6, 0],
];
const CURVE = {
  ward: [
    [0, 0.93],
    [2, 0.62],
    [4.4, 0.24],
    [6.25, 0.36],
    [7.6, 0.12],
    [9, 0.025],
    [17.4, 0.025],
    [18.4, 0.08],
    [19.25, 0.36],
    [20.2, 0.7],
    [21, 0.95],
    [24, 0.93],
  ],
  city: [
    [0, 1],
    [6.9, 1],
    [7.25, 0],
    [18.55, 0],
    [18.65, 1],
    [24, 1],
  ],
  adv: [
    [0, 1],
    [6.9, 1],
    [7.4, 0.18],
    [18.5, 0.18],
    [18.65, 1],
    [24, 1],
  ],
  day: [
    [5.4, 0],
    [6.25, 0.22],
    [8.5, 1],
    [16.5, 1],
    [19.25, 0.1],
    [20, 0],
  ],
  night: [
    [4.8, 1],
    [6.25, 0.35],
    [7.5, 0],
    [17.2, 0],
    [19.25, 0.55],
    [20.8, 1],
  ],
  sun: [
    [0, 1],
    [3.7, 1],
    [4.7, 0],
    [5.6, 0.75],
    [7.5, 1],
    [17.5, 1],
    [19.4, 0.85],
    [20.4, 0],
    [21.4, 1],
    [24, 1],
  ],
};
function setTime() {
  const h = time % 24,
    S = STOPS;
  let i = S.length - 1;
  for (let k = 0; k < S.length; k++) if (h >= S[k][0]) i = k;
  const n = (i + 1) % S.length;
  let a = S[i][0],
    b = S[n][0],
    x = h;
  if (b < a) {
    b += 24;
    if (x < a) x += 24;
  }
  let f = Math.max(0, Math.min(1, (x - a) / (b - a)));
  f = f * f * (3 - 2 * f);
  const p = S[i][1],
    q = S[n][1],
    ks = KEYS;
  const mix = (k) => V3(ks[k][p].map((v, j) => v + (ks[k][q][j] - v) * f));
  const u = (k, v) => U[k].value.copy(v);
  const w = lin(CURVE.ward, h),
    day = lin(CURVE.day, h),
    night = lin(CURVE.night, h),
    R = rain;
  const zen = mix('zen'),
    hor = mix('hor'),
    au = mix('ambU'),
    ad = mix('ambD'),
    fc = mix('fogC');
  const grey = zen.clone().lerp(hor, 0.45),
    L = (grey.x + grey.y + grey.z) / 3,
    gr = V3([L * 0.92, L * 0.98, L * 1.04])
      .lerp(grey, 0.42)
      .multiplyScalar(0.8);
  u('uZen', zen.lerp(gr, 0.72 * R).multiplyScalar(1 - 0.12 * R));
  u('uHor', hor.lerp(gr, 0.52 * R));
  const al = (au.x + au.y + au.z) / 3;
  u('uAmbU', au.lerp(V3([al * 0.94, al, al * 1.05]), 0.45 * R));
  u('uAmbD', ad);
  u('uFogC', fc.lerp(gr, 0.5 * R));
  u('uSunC', mix('sunC').multiplyScalar(lin(CURVE.sun, h) * (1 - 0.86 * R)));
  u('uDeep', mix('deep').multiplyScalar(1 - 0.15 * R));
  u('uShal', mix('shal').lerp(gr, 0.35 * R));
  U.uFogD.value = ks.fogD[p] + (ks.fogD[q] - ks.fogD[p]) * f + 0.0034 * R;
  U.uWard.value = Math.min(1, w + 0.24 * R * (1 - night));
  U.uCity.value = lin(CURVE.city, h);
  U.uAdv.value = lin(CURVE.adv, h);
  U.uRain.value = R;
  U.uNight.value = night;
  U.uDay.value = day * (1 - 0.25 * R);
  const d = new THREE.Vector3(0.38, 0.6, 0.52);
  if (h > 4.7 && h < 20.4) {
    const s = ((h - 4.7) / 15.7) * Math.PI;
    d.set(0.95 * Math.cos(s) + 0.4 * Math.sin(s), 0.05 + 0.86 * Math.sin(s), -0.22 + 0.8 * Math.sin(s));
  }
  d.normalize();
  const key = d
    .toArray()
    .map((v) => v.toFixed(3))
    .join();
  if (key !== sunKey) {
    sunKey = key;
    U.uSun.value.copy(d);
    sunAt();
    shadowDue = true;
  }
  bake();
}
let shadowDue = false;
function sunAt() {
  shCam.position
    .copy(U.uSun.value)
    .multiplyScalar(70)
    .add(new THREE.Vector3(0, 4, -8));
  shCam.lookAt(0, 4, -8);
  shCam.updateMatrixWorld();
  shCam.updateProjectionMatrix();
  U.uShM.value.multiplyMatrices(shCam.projectionMatrix, shCam.matrixWorldInverse);
}
function drawShadow() {
  if (sparks) sparks.visible = false;
  scene.overrideMaterial = shadowMat;
  renderer.setRenderTarget(rts.shadow);
  renderer.setClearColor(0xffffff, 1);
  renderer.clear();
  renderer.render(scene, shCam);
  scene.overrideMaterial = null;
  if (sparks) sparks.visible = true;
  shadowDue = false;
}
// Every bulb, pane and tube is splatted into one small volume of light. It is redone only when lamps change.
const GX = 48,
  GY = 32,
  GZ = 52,
  B0 = [-17, -1, -44],
  BS = [34, 25, 52];
function bakeInit() {
  const n = GX * GY * GZ;
  if (!G3) {
    const t = () => {
      const d = new Uint16Array(n * 4),
        x = new THREE.Data3DTexture(d, GX, GY, GZ);
      x.format = THREE.RGBAFormat;
      x.type = HF;
      x.minFilter = x.magFilter = THREE.LinearFilter;
      x.unpackAlignment = 1;
      return x;
    };
    G3 = { c: t(), d: t(), fc: new Float32Array(n * 3), fd: new Float32Array(n * 3) };
  }
  U.uGI.value = G3.c;
  U.uGD.value = G3.d;
  const a = 0.5,
    ca = Math.cos(-a),
    sa = Math.sin(-a);
  G3.L = W.static.glows.concat(
    W.tug.glows.map((g) => [0.75 + g[0] * ca + g[2] * sa, g[1], -1.5 - g[0] * sa + g[2] * ca, ...g.slice(3)]),
  );
  bakeKey = -9;
}
function bake() {
  const w = U.uWard.value,
    now = performance.now();
  if (Math.abs(w - bakeKey) < 0.004) return;
  if (!window.__still && now - bakeAt < 110 && Math.abs(w - bakeKey) < 0.5) return;
  bakeKey = w;
  bakeAt = now;
  const { fc, fd } = G3;
  fc.fill(0);
  fd.fill(0);
  const RR = 7.6;
  const sx = GX / BS[0],
    sy = GY / BS[1],
    sz = GZ / BS[2];
  for (const [x, y, z, r, g, b, p, t] of G3.L) {
    const lo = t * 0.92;
    let o = (w - lo) / 0.07;
    o = o <= 0 ? 0 : o >= 1 ? 1 : o * o * (3 - 2 * o);
    if (!o) continue;
    const P = p * o * 1.05;
    const X = (x - B0[0]) * sx - 0.5,
      Y = (y - B0[1]) * sy - 0.5,
      Z = (z - B0[2]) * sz - 0.5;
    const i0 = Math.max(0, Math.ceil(X - RR * sx)),
      i1 = Math.min(GX - 1, (X + RR * sx) | 0),
      j0 = Math.max(0, Math.ceil(Y - RR * sy)),
      j1 = Math.min(GY - 1, (Y + RR * sy) | 0),
      k0 = Math.max(0, Math.ceil(Z - RR * sz)),
      k1 = Math.min(GZ - 1, (Z + RR * sz) | 0);
    for (let k = k0; k <= k1; k++) {
      const dz = (Z - k) / sz;
      for (let j = j0; j <= j1; j++) {
        const dy = (Y - j) / sy;
        for (let i = i0; i <= i1; i++) {
          const dx = (X - i) / sx,
            q = dx * dx + dy * dy + dz * dz;
          if (q > RR * RR) continue;
          const e = 1 - q / (RR * RR),
            v = (P * e * e) / (1 + q * 0.62),
            m = ((k * GY + j) * GX + i) * 3;
          fc[m] += v * r;
          fc[m + 1] += v * g;
          fc[m + 2] += v * b;
          const l = v / Math.sqrt(q + 0.3);
          fd[m] += dx * l;
          fd[m + 1] += dy * l;
          fd[m + 2] += dz * l;
        }
      }
    }
  }
  const H = THREE.DataUtils.toHalfFloat,
    a = G3.c.image.data,
    c = G3.d.image.data;
  for (let i = 0, n = GX * GY * GZ; i < n; i++)
    for (let q = 0; q < 3; q++) {
      const v = fc[i * 3 + q];
      a[i * 4 + q] = v ? H(v) : 0;
      const u = fd[i * 3 + q];
      c[i * 4 + q] = u ? H(u) : 0;
    }
  G3.c.needsUpdate = G3.d.needsUpdate = true;
}
function newParts(mat) {
  const g = {},
    mk = (k) => {
      const m = new THREE.Mesh(W.extra[k].geometry(), mat);
      m.frustumCulled = false;
      const o = new THREE.Group();
      o.add(m);
      root.add(o);
      return o;
    };
  g.wheel = mk('wheel');
  g.ship = mk('ship');
  g.trams = [0, 1, 2].map(() => mk('tram'));
  movers = g;
  // fireworks: every burst on the same beat
  const n = 720,
    p = new Float32Array(n * 3),
    a = new Float32Array(n * 4);
  for (let i = 0; i < n; i++) {
    const b = (i / 120) | 0,
      u = Math.random() * 2 - 1,
      t = Math.random() * 6.283,
      s = Math.sqrt(1 - u * u);
    p.set([s * Math.cos(t), u, s * Math.sin(t)], i * 3);
    a.set([b, Math.random(), Math.random(), i], i * 4);
  }
  const q = new THREE.BufferGeometry();
  q.setAttribute('position', new THREE.BufferAttribute(p, 3));
  q.setAttribute('aux', new THREE.BufferAttribute(a, 4));
  mats.sparks = new THREE.ShaderMaterial({
    glslVersion: GLSL3,
    uniforms: U,
    vertexShader: `
  in vec4 aux;
  uniform float uT,uCity,uPx,uMir,uNight;
  out vec3 c;
  out float vD;
  void main(){
    float b=aux.x;
    float t=uT/4.8+b*.333;
    float n=floor(t), f=fract(t);
    vec3 o=vec3(-46.+fract(sin(n*3.1+b*7.7)*91.7)*130.,112.+fract(sin(n*5.3+b*2.1)*47.3)*52.,-268.);
    float k=1.-pow(1.-min(f*1.5,1.),3.);
    vec3 p=o+position*(12.+aux.y*13.)*k;
    p.y-=f*f*13.;
    vec4 v=viewMatrix*modelMatrix*vec4(p,1.);
    vD=-v.z;
    float h=fract(n*.37+b*.29);
    c=mix(mix(vec3(.55,.9,1.),vec3(1.,.62,.92),step(.4,h)),vec3(1.,.93,.70),step(.75,h));
    float l=smoothstep(1.,.35,f)*step(.02,f)*uCity*smoothstep(.3,.6,uNight);
    c*=1.5*l;
    gl_Position=projectionMatrix*v;
    gl_PointSize=(2.1*l+.4)*uPx*(uMir<0.?.5:1.);
    if(l<.04) gl_Position=vec4(9.);
  }
`,
    fragmentShader: `
  precision highp float;
  in vec3 c;
  in float vD;
  uniform float uMir;
  layout(location=0) out vec4 o0;
  layout(location=1) out vec4 o1;
  void main(){
    vec2 q=gl_PointCoord-.5;
    if(dot(q,q)>.25) discard;
    o0=vec4(c,uMir<0.?1.:17.);
    o1=vec4(0.,0.,vD,1999.);
  }
`,
  });
  sparks = new THREE.Points(q, mats.sparks);
  sparks.frustumCulled = false;
  root.add(sparks);
}

function resize(force) {
  const w = innerWidth,
    h = innerHeight,
    cap = Math.min(devicePixelRatio || 1, 2),
    d = cap * resScale;
  const RW = Math.round(w * d),
    RH = Math.round(h * d);
  if (!force && size.w === RW && size.h === RH) return;
  size = { w: RW, h: RH, d };
  renderer.setPixelRatio(1);
  renderer.setSize(Math.round(w * cap), Math.round(h * cap), false);
  size.cw = Math.round(w * cap);
  size.ch = Math.round(h * cap);
  const as = w / h,
    th = Math.max(0.4 / as, as > 1.25 ? 0.54 : 0.6);
  cam.fov = 2 * Math.atan(Math.min(th, 0.8)) * 57.2958;
  cam.aspect = as;
  cam.updateProjectionMatrix();
  for (const k of ['g', 'm', 'c', 'b1', 'b2', 'f']) rts[k]?.dispose();
  U.uRes.value.set(RW, RH);
  U.uPx.value = d;
  rts.g = rt(RW, RH, 2, { depthBuffer: true, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter });
  rts.g.textures[0].minFilter = rts.g.textures[0].magFilter = THREE.LinearFilter;
  rts.m = rt(RW * 0.5, RH * 0.5, 1, { depthBuffer: true });
  rts.c = rt(RW, RH);
  rts.b1 = rt(RW / 4, RH / 4);
  rts.b2 = rt(RW / 4, RH / 4);
  rts.f = rt(RW, RH, 1, { type: THREE.UnsignedByteType });
  U.uS.value = rts.g.textures[0];
  U.uG.value = rts.g.textures[1];
  U.uM.value = rts.m.texture;
}
function pose(t) {
  // slow, never regular
  tugG.position.set(
    0.75 + 0.1 * Math.sin(t * 0.31),
    0.02 + 0.09 * Math.sin(t * 0.83) + 0.04 * Math.sin(t * 1.37 + 1),
    -1.5 + 0.08 * Math.sin(t * 0.23),
  );
  tugG.rotation.set(
    0.035 * Math.sin(t * 0.71 + 0.6) + 0.012 * Math.sin(t * 1.9),
    -0.5 + 0.025 * Math.sin(t * 0.19),
    0.022 * Math.sin(t * 0.57),
  );
  const c = ((t * 0.55 + 9) % 40) - 20;
  carG.position.set(c, -7.6, 9.4 + 0.3 * Math.sin(t * 0.1));
  fanG.rotation.y = t * 0.45;
  millG.rotation.z = t * 1.6;
  millG.rotation.y = -0.5;
  millG.scale.setScalar(0.62);
}
function poseCity(t) {
  movers.wheel.position.set(21, 29, -138);
  movers.wheel.rotation.z = t * 0.055;
  movers.ship.position.set(2 + 17 * Math.sin(t * 0.021 + 0.2), 84 + 2 * Math.sin(t * 0.13), -152);
  movers.ship.rotation.y = 0.1 * Math.sin(t * 0.05);
  movers.trams.forEach((m, i) => {
    const L = 300,
      x = ((((t * (i === 1 ? -12 : 14) + i * 96 + 40) % L) + L) % L) - L / 2;
    m.position.set(x, 33.8, i === 1 ? -141.9 : -140.1);
  });
}
function pass(mat, target, w, h) {
  quad.material = mat;
  renderer.setRenderTarget(target);
  renderer.render(quadScene, qcam);
}
function draw(t) {
  U.uT.value = t;
  pose(t);
  poseCity(t);
  if (shadowDue) drawShadow();
  const as = innerWidth / innerHeight;
  cam.position.set(view.y * -1.4, 6 + view.p * 1.2, 22);
  cam.rotation.set(-0.052 + view.p, view.y, 0, 'YXZ');
  if (as > 1) cam.rotation.x += 0.07;
  if (window.__eye) {
    const e = window.__eye;
    cam.position.set(e[0], e[1], e[2]);
    cam.rotation.set(e[4], e[3], 0, 'YXZ');
  }
  cam.updateMatrixWorld();
  U.uCam.value.copy(cam.position);
  U.uIV.value.copy(cam.matrixWorld);
  U.uIP.value.copy(cam.projectionMatrixInverse);
  cam.getWorldDirection(U.uFwd.value);
  renderer.setClearColor(0, 0);
  {
    root.scale.y = -1;
    U.uMir.value = -1;
    renderer.setRenderTarget(rts.m);
    renderer.clear();
    renderer.render(scene, cam);
    root.scale.y = 1;
    U.uMir.value = 1;
  }
  renderer.setRenderTarget(rts.g);
  renderer.clear();
  renderer.render(scene, cam);
  pass(mats.comp, rts.c);
  U.uC.value = rts.c.texture;
  U.uCut.value = look.bright;
  {
    const bw = rts.b1.width,
      bh = rts.b1.height;
    U.uSz.value.set(bw, bh);
    U.uDir.value.set(1 / bw, 0);
    pass(blurMat, rts.b1);
    U.uCut.value = 0;
    U.uC.value = rts.b1.texture;
    U.uDir.value.set(0, 1 / bh);
    pass(blurMat, rts.b2);
    {
      U.uC.value = rts.b2.texture;
      U.uDir.value.set(2.6 / bw, 0);
      pass(blurMat, rts.b1);
      U.uC.value = rts.b1.texture;
      U.uDir.value.set(0, 2.6 / bh);
      pass(blurMat, rts.b2);
    }
    U.uB.value = rts.b2.texture;
    U.uC.value = rts.c.texture;
  }
  pass(mats.fin, rts.f);
  U.uC.value = rts.f.texture;
  U.uSz.value.set(size.cw, size.ch);
  pass(fxaaMat, null);
}

// ---- page ---------------------------------------------------------------------
const $ = (s) => document.querySelector(s);
const TIMES = [
    ['Dawn', 6.25],
    ['Midday', 12.5],
    ['Dusk', 19.25],
    ['Night', 23.5],
  ],
  slider = $('#time');
TIMES.forEach(([n, h]) => {
  const b = document.createElement('button');
  b.type = 'button';
  b.textContent = n;
  b.dataset.h = h;
  b.onclick = () => {
    timeTo = h;
  };
  $('#jumps').append(b);
});
const show = () => {
  const h = Math.floor(time % 24),
    m = Math.floor(((time % 1) * 60) / 5) * 5;
  slider.value = time < 4 ? time + 24 : time;
  const t = String(h).padStart(2, '0') + ':' + String(m).padStart(2, '0');
  $('#clock').textContent = t;
  slider.setAttribute('aria-valuetext', t);
  $('#jumps')
    .querySelectorAll('button')
    .forEach((b) => b.setAttribute('aria-pressed', Math.abs(b.dataset.h - (time % 24)) < 0.3));
};
slider.oninput = () => {
  timeTo = null;
  time = +slider.value % 24;
  setTime();
  show();
};
$('#rain').onclick = () => {
  rainTo = rainTo ? 0 : 1;
  $('#rain').setAttribute('aria-pressed', !!rainTo);
};
let clock = 12,
  last = 0,
  slow = 0,
  seen = 0;
let grab = null;
canvas.addEventListener('pointerdown', (e) => {
  grab = [e.clientX, e.clientY, view.ty, view.tp];
  canvas.setPointerCapture(e.pointerId);
});
canvas.addEventListener('pointermove', (e) => {
  if (!grab) return;
  const k = 0.62 / Math.min(innerWidth, 700);
  view.ty = Math.max(-0.24, Math.min(0.24, grab[2] + (e.clientX - grab[0]) * k));
  view.tp = Math.max(-0.2, Math.min(0.17, grab[3] + (e.clientY - grab[1]) * k));
});
for (const n of ['pointerup', 'pointercancel']) canvas.addEventListener(n, () => (grab = null));
addEventListener('resize', () => resize());
function loop(now) {
  requestAnimationFrame(loop);
  if (document.hidden) {
    last = now;
    return;
  }
  const dt = now - last;
  last = now;
  const s = Math.min(dt, 100) / 1000;
  clock += s * (calm ? 0.25 : 1);
  view.y += (view.ty - view.y) * Math.min(1, s * 7);
  view.p += (view.tp - view.p) * Math.min(1, s * 7);
  {
    let ch = false;
    if (timeTo !== null) {
      let a = time < 4 ? time + 24 : time,
        b = timeTo < 4 ? timeTo + 24 : timeTo;
      const st = Math.max(Math.abs(b - a) * 2.2, 1.2) * s;
      if (Math.abs(b - a) <= st) {
        a = b;
        timeTo = null;
      } else a += Math.sign(b - a) * st;
      time = a % 24;
      show();
      ch = true;
    }
    if (rain !== rainTo) {
      rain += Math.sign(rainTo - rain) * Math.min(Math.abs(rainTo - rain), s * 0.9);
      ch = true;
    }
    if (ch || Math.abs(U.uWard.value - bakeKey) > 0.004) setTime();
  }
  // step resolution down if the device cannot hold about 30 frames a second
  if (++seen > 12 && dt < 400) {
    slow += dt;
    if (seen >= 52) {
      const avg = slow / 40;
      if (avg > 34 && resScale > 0.5) {
        resScale = Math.max(0.5, resScale * (avg > 60 ? 0.7 : 0.84));
        resize();
      }
      seen = 0;
      slow = 0;
    }
  }
  draw(clock);
}
// Handy in the console: __ward.set(19.25, 1) for dusk in rain; window.__eye = [x, y, z, yaw, pitch] to put the camera anywhere.
window.__ward = {
  cam,
  draw: (t) => {
    clock = t;
    draw(t);
  },
  setView(y, p) {
    view.y = view.ty = y;
    view.p = view.tp = p;
  },
  set(h, r) {
    time = h;
    rain = rainTo = r || 0;
    setTime();
    show();
  },
  scene: () => W,
  uniforms: U,
};
load();
show();
draw(clock);
$('#veil').className = '';
if (!window.__still) requestAnimationFrame(loop);
