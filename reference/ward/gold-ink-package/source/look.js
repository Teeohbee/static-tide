// Gold ink: palette, colour script for the day, and the shaders that make the look.
// Surfaces are plain. Light falls in clean steps. The pen line is navy, and turns copper then gold beside a lamp.
export const PALETTE = {
  wallA: '#f2b08c',
  wallB: '#f4d9a8',
  wallC: '#d99690',
  slab: '#ffe6bc',
  glass: '#3f6f8f',
  lit: '#ffe9a0',
  frame: '#fff0d0',
  sheet1: '#4fae9e',
  sheet2: '#dd5a40',
  sheet3: '#f2b844',
  rust: '#a85240',
  steel: '#7f8fa8',
  wood: '#d08a50',
  wood2: '#96583a',
  tarp1: '#2f9aa8',
  tarp2: '#f09a3e',
  tarp3: '#c9d0c0',
  cloth1: '#fff6e4',
  cloth2: '#ee5a4a',
  cloth3: '#5aa0d8',
  cloth4: '#ffd04a',
  cloth5: '#7d9a6a',
  leaf1: '#3a8a62',
  leaf2: '#6fb060',
  pot: '#a8623e',
  tank: '#3b86b8',
  tank2: '#fff2d0',
  hull: '#e2452f',
  hull2: '#28486b',
  cabin: '#fff0c4',
  cabin2: '#2fa39a',
  funnel: '#e0a030',
  rubber: '#2c2c2e',
  skin: '#a8704c',
  hair: '#2a2224',
  coat1: '#ffce3a',
  trous1: '#30507a',
  coat2: '#d8344a',
  trous2: '#2b4c86',
  city: '#fdfcf8',
  city2: '#f3f2f6',
  crane: '#f6bf2e',
  crane2: '#d98f26',
  panel: '#25437c',
  lamp: '#ffd88a',
  deep: '#5a6a6a',
  rope: '#c8b48a',
  cable: '#3a2a48',
  nred: '#ff5a48',
  namber: '#ffb03a',
  npink: '#ff86a8',
  njade: '#58e0a4',
  ncream: '#ffe6b8',
  nsalv: '#c4ecff',
  cwhite: '#f6f8fb',
  cgreen: '#7fc48f',
  cstrip: '#e6fbff',
  nboard: '#33262f',
};

const hx = (h) => {
  const n = parseInt(h.slice(1), 16);
  return [(n >> 16) & 255, (n >> 8) & 255, n & 255].map((v) => v / 255);
};
const K = (o) => {
  const r = {};
  for (const k in o) r[k] = o[k].map((v) => (typeof v === 'string' ? hx(v) : v));
  return r;
};
// Each row is [night, dawn, midday, dusk].
export const KEYS = K({
  zen: ['#0d1b3a', '#7fb2cc', '#4fb6cc', '#5c3a78'],
  hor: ['#1f4a64', '#ffcf9c', '#e2f1f0', '#ff7f5c'],
  sunC: [
    [0.03, 0.08, 0.1],
    [0.5, 0.36, 0.14],
    [0.4, 0.36, 0.1],
    [0.66, 0.28, 0.06],
  ],
  ambU: [
    [0.25, 0.38, 0.5],
    [0.64, 0.66, 0.76],
    [0.76, 0.84, 0.92],
    [0.6, 0.49, 0.68],
  ],
  ambD: [
    [0.17, 0.27, 0.4],
    [0.56, 0.52, 0.64],
    [0.64, 0.72, 0.84],
    [0.47, 0.36, 0.55],
  ],
  deep: ['#07142e', '#1c5c68', '#157f96', '#2c1f56'],
  shal: ['#143a56', '#b4c8c4', '#7cd0d4', '#a05070'],
  fogC: ['#17385a', '#f4c8a4', '#eaf4dc', '#e0705c'],
  fogD: [0.0016, 0.0048, 0.0016, 0.0026],
});
export const SURFACE_LIB = `
  uniform vec3 uSunC,uAmbU,uAmbD,uZen,uHor,uFogC;
  uniform float uWard,uCity,uAdv,uRain,uNight,uDay;
  uniform highp sampler3D uGI,uGD;
  uniform sampler2D uAd;
  // city roles
  bool isC(int r){
    return r==12||(r>=16&&r<=19)||r==21;
  }
  float on(float r){
    return smoothstep(r*.92,r*.92+.07,uWard);
  }
  vec3 giAt(vec3 p,out vec3 dir){
    vec3 q=(p-vec3(-17.,-1.,-44.))/vec3(34.,25.,52.);
    dir=vec3(0.,1.,0.);
    if(any(lessThan(q,vec3(0.)))||any(greaterThan(q,vec3(1.)))) return vec3(0.);
    vec3 e=smoothstep(vec3(0.),vec3(.04),q)*smoothstep(vec3(1.),vec3(.96),q);
    dir=normalize(texture(uGD,q).xyz+vec3(1e-4));
    return texture(uGI,q).rgb*e.x*e.y*e.z;
  }
  // the city's light show: one slow wave through every building at once
  vec3 show(float y){
    float w=.5+.5*sin(y*.035-uT*.42);
    vec3 c=mix(vec3(.30,.72,1.),vec3(.62,.50,1.),smoothstep(.2,.8,w));
    return mix(c,vec3(1.,.52,.86),smoothstep(.78,1.,.5+.5*sin(y*.021-uT*.21+1.))*.8);
  }
  vec3 adv(vec2 q,float cell){
    float b=uT/6., n=floor(b), f=fract(b);
    float a=floor(cell*8.);
    float w=smoothstep(.0,.13,f);
    vec2 u=q;
    float k=mod(a+n+7.+step(1.-w,q.y),8.);
    u.y=q.y;
    u.x=q.x+.012*sin(uT*.7);
    u=(u-.5)*(1.-.05*f)+.5;
    vec2 g=(vec2(mod(k,4.),1.-floor(k/4.))+clamp(u,.01,.99))/vec2(4.,2.);
    vec3 c=textureLod(uAd,g,clamp(log2(vD/70.)+.6,0.,4.)).rgb;
    float sh=smoothstep(.10,.0,abs(q.x+q.y*.4-fract(uT/6.+.35)*2.2+.4));
    return c+sh*.16+smoothstep(.03,.0,abs(q.y-1.+w))*step(w,.999)*.8;
  }
  vec3 cityCol(vec3 c,vec3 N,int r,float hard){
    float l=dot(N,uSun);
    l=mix(clamp(l*.5+.5,0.,1.),step(.08,l),hard);
    vec3 day=c*(mix(uAmbD,uAmbU,N.y*.5+.5)+uSunC*l*1.1);
    float up=exp(-max(vW.y-9.,0.)/34.);
    if(r==16){
      vec3 a=adv(clamp(vU.xy/vU.zw,0.,1.),vA.z);
      return N.z>.6?mix(mix(vec3(dot(a,vec3(.33))),a,.72)*.42+.55,a*1.22,uAdv)*mix(1.,.90,uRain):day;
    }
    if(r==17) return mix(day*1.04,show(vW.y)*.85+vec3(.52,.58,.66),uCity)*(1.+.12*sin(uT*2.1)*uCity);
    if(r==18){
      return day*(1.+.0*uCity)+c*vec3(.55,.62,.78)*uCity*.95;
    }
    if(r==19){
      return day+uCity*(vec3(.10,.16,.24)+show(vW.y)*.20*up);
    }
    if(r==21) return day+uCity*c*vec3(.25,.62,.52)*.9;
    vec2 q=vU.xy*vec2(.20,.31);
    float rib=step(.42,fract(q.y));
    vec2 i=floor(vec2(q.x+hash(vec2(floor(q.y),vA.y))*3.,q.y));
    float mul=step(.06,fract(q.x*2.));
    float h=hash(i+vA.y*.7);
    vec3 gl=mix(uZen*.55+.42,c,.35)*(uAmbU+uSunC*l);
    day=mix(day,gl,rib*mul*.42*(1.-uCity*.4));
    float hh=fract(h*7.);
    vec3 e=(hh<.45?vec3(.55,.88,1.):hh<.74?vec3(1.,.96,.90):hh<.88?vec3(.82,.66,1.):vec3(1.,.62,.84))*rib*mul*step(.30,h)*(.35+.85*fract(h*13.)*fract(h*13.)+.30*step(.93,h));
    float gm=pow(max(1.-abs(fract(vU.x/vU.z+vA.z)-.5)*2.6,0.),3.)*uDay;
    day+=gm*uSunC*.55+.05*uDay;
    vec3 sh2=show(vW.y+vA.z*14.);
    float led=smoothstep(.10,.03,abs(fract(q.x*.5+.25)-.5))*step(.35,fract(vA.z*5.3));
    return day*(1.-.30*uCity)+uCity*(e*.80+sh2*(.16+.46*up)+sh2*led*(.30+.45*pow(.5+.5*sin(vW.y*.09-uT*.9),4.)));
  }
  // ward lights: panes, bulbs and bent tubes. Each has its own moment of coming on.
  bool lamp(vec3 c,int r,out vec3 e){
    if(r==2){
      if(vW.y<0.){
        e=mix(vec3(1.,.70,.32),vec3(.42,.86,.70),step(.5,vA.z))*(.72+.35*nz(vU.xy*.2+vA.z).r);
        return true;
      }
      float o=on(vA.z);
      if(o<.03) return false;
      float cu=nz(vec2(vU.x*.5+vA.z,vU.y*.05)).r;
      float who=smoothstep(.18,.14,length((vU.xy-vec2(vU.z*(.3+.4*vA.z),vU.w*.26))*vec2(1.,.60)))*step(.70,fract(vA.z*9.))*step(1.,vU.z);
      vec3 w=mix(vec3(1.,.66,.27),vec3(1.,.84,.50),fract(vA.z*5.))*(.88+.34*cu);
      e=mix(vec3(.24,.30,.40),w*1.10*mix(1.,.42,who),o);
      return true;
    }
    if(r==8){
      float o=on(vA.z);
      e=mix(c*(uAmbU+uSunC*.6)*.92,mix(c,vec3(1.,.95,.84),.35)*1.55,o);
      return true;
    }
    if(r==20){
      float m=vA.z, d=0.;
      if(m<.79){
        d=on(m/.78);
      } else if(m<.93){
        d=on((m-.80)/.12);
        float f=nz(vec2(uT*.13,m*3.7)).b, g=nz(vec2(uT*.021+m,m)).r;
        d*=mix(1.,.12,step(.60,g)*step(.38,f));
      }
      vec3 off=mix(c,vec3(1.),.35)*(uAmbU+uSunC*.5)*mix(.86,.55,step(.95,m));
      vec3 nv=normalize(uCam-vW);
      float core=pow(abs(dot(normalize(vN),nv)),3.);
      e=mix(off,mix(c*c*1.15,mix(c,vec3(1.,.97,.92),.35),core*.75)*1.65,d);
      return true;
    }
    return false;
  }
`;
export const POST_LIB = `
  uniform vec3 uSunC,uAmbU,uAmbD,uZen,uHor,uFogC,uDeep,uShal;
  uniform float uFogD,uWard,uCity,uAdv,uRain,uNight,uDay;
  uniform highp sampler3D uGI;
  // city roles
  bool isC(int r){
    return r==12||(r>=16&&r<=19)||r==21;
  }
  vec3 giP(vec3 p){
    vec3 q=(p-vec3(-17.,-1.,-44.))/vec3(34.,25.,52.);
    vec3 e=smoothstep(vec3(0.),vec3(.06),q)*smoothstep(vec3(1.),vec3(.94),q);
    return texture(uGI,clamp(q,0.,1.)).rgb*e.x*e.y*e.z;
  }
  vec3 show(float y){
    float w=.5+.5*sin(y*.035-uT*.42);
    vec3 c=mix(vec3(.30,.72,1.),vec3(.62,.50,1.),smoothstep(.2,.8,w));
    return mix(c,vec3(1.,.52,.86),smoothstep(.78,1.,.5+.5*sin(y*.021-uT*.21+1.))*.8);
  }
  // light over the city: haze that catches it, and beams that swing together
  vec3 dome(vec3 d){
    float g=exp(-max(d.y,0.)*2.6)*exp(-pow(max(abs(d.x-.06)-.15,0.),2.)*2.2);
    return show(d.y*170.)*g*uCity*(1.+.55*uRain);
  }
  float beam(vec3 d){
    float s=0.;
    vec2 q=vec2(d.x/-d.z,d.y/-d.z);
    if(d.z>-.1) return 0.;
    for(int i=0;i<4;i++){
      float f=float(i);
      vec2 o=vec2(-.42+f*.30,.10);
      float a=.42*sin(uT*.16+1.2)*(i%2==0?1.:-1.)+(f-1.5)*.10;
      vec2 v=q-o;
      vec2 dr=vec2(sin(a),cos(a));
      float al=dot(v,dr), ac=abs(dot(v,vec2(dr.y,-dr.x)));
      s+=smoothstep(.014+al*.055,.0,ac)*step(0.,al)*exp(-al*1.5);
    }
    return s*uCity;
  }
  float spill(float z){
    return smoothstep(-30.,-74.,z);
  } // city light on the water gives out before it reaches the ward
  float fogAt(float d,int r){
    float k=1.-exp(-max(d-26.,0.)*uFogD);
    return r==16||r==17?k*.42:k;
  }
  // mirror pass: rgb is black where empty; alpha .5 = ward, 1 = city
  vec3 refl(vec2 u,vec3 P,vec3 sk){
    vec4 m=MR(u);
    float cov=clamp(m.a*2.,0.,1.), ci=smoothstep(.62,.92,m.a);
    return m.rgb*mix(1.,mix(.10,1.,spill(P.z)),ci*uNight)+sk*(1.-cov);
  }
  float rainL(vec2 q,float s,float sp,float w){
    q.x+=q.y*.10;
    vec2 g=q*vec2(1.,.07)*s;
    g.y+=uT*sp+hash(vec2(floor(g.x),3.))*7.;
    vec2 i=floor(g);
    float h=hash(i);
    vec2 f=fract(g);
    return step(.55,h)*smoothstep(w,w*.5,abs(f.x-.5-(h-.7)*.6))*smoothstep(0.,.4,f.y)*smoothstep(1.,.65,f.y);
  }
  vec2 rings(vec2 p,float tw,out float r0){
    vec2 g=p*1.5, ic=floor(g);
    float hh=hash(ic);
    vec2 c0=fract(g)-.5-(vec2(hash(ic+3.),hash(ic+7.))-.5)*.5;
    float age=fract(uT*1.25+hh*9.), rr=length(c0);
    r0=smoothstep(.055,.02,abs(rr-age*.42))*(1.-age)*uRain*smoothstep(44.,12.,tw);
    return normalize(c0+1e-4)*r0;
  }
`;
const CUM = `
  float cum(vec2 q,out float sh){
    float n=nz(q*.23+vec2(uT*.0006,.18)).r*.72+nz(q*.8+vec2(uT*.0012,.0)).r*.28;
    sh=nz(q*.23+vec2(uT*.0006,.18)+vec2(.012,.022)).r*.72+nz(q*.8+vec2(.03,.05)).r*.28;
    return n;
  }
`;
const PENWATER = `
  float pen(vec3 P,float tw){
    float s=log(tw)*9.;
    float nn=nz(vec2(P.x*.05/(.35+tw*.012),s*.13)+vec2(uT*.006,0.)).r;
    float L=abs(fract(s+nn*3.5)-.5);
    return smoothstep(.055,.02,L)*step(.60,nz(vec2(P.x*.10/(.35+tw*.02)+floor(s+nn*3.5)*.37,floor(s+nn*3.5)*.21+uT*.003)).r);
  }
  float glint(vec3 P,float tw){
    float s=log(tw)*9.;
    float nn=nz(vec2(P.x*.05/(.35+tw*.012),s*.13)+vec2(uT*.006,0.)).r;
    return step(abs(fract(s*.5+nn*1.7)-.5),.045)*step(.64,nz(vec2(P.x*.16/(.4+tw*.03)+uT*.008+floor(s*.5+nn*1.7)*.29,floor(s*.5+nn*1.7)*.43)).r);
  }
`;
export const LOOK = {
  bright: 1.0,
  build: {
    thin: 1,
    jit: 0.04,
    tilt: 0.025,
    det: 0.45,
    thick: 1.28,
    cable: 0.95,
    leafy: 4,
    fat: 1.18,
    glow: 0.6,
    pal: PALETTE,
  },
  shade: `
  vec3 shade(vec3 c,vec3 N,int r,float s){
    vec3 e;
    if(isC(r)) return cityCol(c,N,r,1.);
    if(lamp(c,r,e)) return e;
    if(r==2||r==1) c=vec3(.20,.30,.42);
    if(r==0){
      float y=vW.y+(nz(vec2(vW.x+vW.z,0.)*.05).r-.5)*.7;
      c=mix(c,vec3(.36,.50,.42),step(y,1.35));
      c=mix(c,c*.86,step(y,2.35));
    }
    float d=dot(N,uSun);
    float l=step(.10,d)*step(.5,s);
    float f=abs(N.y)>.6?1.:abs(N.x)>abs(N.z)?.0:.5;
    vec3 am=mix(uAmbD,uAmbU,f);
    vec3 o=c*(am+uSunC*l*1.1);
    vec3 dr;
    vec3 g=giAt(vW+N*.5,dr);
    float w=dot(N,dr)>-.25?1.:.35;
    float gl=max(max(g.r,g.g),g.b)+1e-4;
    float t=gl*w;
    vec3 h=mix(vec3(1.),g/gl,.75);
    float a=step(.20,t)*.18+step(.46,t)*.27+step(1.0,t)*.36;
    o=mix(o,o+c*h*1.0*vec3(1.1,.95,.8),a*mix(1.,.0,uDay));
    if(r==10||r==7) o+=c*c*vec3(.42,.30,.24)*uNight;
    return o;
  }
`,
  comp: `
  ${CUM}${PENWATER} vec3 sky(vec3 d){
    float y=d.y;
    vec3 c=mix(uHor,uZen,clamp(floor(clamp(y+.02,0.,.8)*10.)/7.,0.,1.)*.55+.45*smoothstep(-.02,.62,y));
    float sh;
    float n=cum(vec2(atan(d.x,-d.z)*1.4,y*2.4),sh);
    float m=n-.575+.10*smoothstep(.5,0.,abs(y-.38))+.16*uRain;
    c=mix(c,min(mix(vec3(1.),uHor,.42)*(uAmbU+uSunC*.7),vec3(1.))*vec3(.95,.965,.98),step(0.,m)*mix(.80,.45,uNight));
    c=mix(c,mix(uAmbD*.62,uHor*.72,.4),smoothstep(.006,.002,abs(m))*.6);
    vec3 g=dome(d);
    float k=max(g.r,g.b);
    c+=show(y*170.)*(step(.22,k)*.10+step(.42,k)*.12+step(.66,k)*.12);
    c+=show(120.)*step(.22,beam(d))*.14;
    return c;
  }
  // The ink. Navy by default; in sun it takes the colour of what it outlines; by a lamp it goes copper, then gold.
  vec3 inkAt(vec3 p,vec3 under,vec3 N,float sunny,float allow){
    vec3 navy=mix(vec3(.025,.050,.105),vec3(.10,.11,.29),uDay);
    float l=smoothstep(.05,.3,dot(N,uSun))*sunny;
    vec3 own=under*under*vec3(.62,.50,.56)+vec3(.05,.02,.06);
    vec3 k=mix(navy,own,uDay*(.30+.55*l));
    vec3 g=giP(p);
    float gl=max(max(g.r,g.g),g.b)+1e-4;
    vec3 gold=mix(vec3(1.,.70,.27),g/gl,.30);
    float lu=dot(under,vec3(.3,.55,.15));
    float can=(1.-uDay)*smoothstep(.07,.13,lu)*allow;
    vec3 cop=gold*vec3(.50,.40,.42);
    k=mix(k,cop,step(.22,gl)*can*.85);
    return mix(k,mix(gold*1.10+.04,cop*.95,smoothstep(.50,.66,lu)),step(.38,gl)*can);
  }
  vec3 comp(vec2 uv){
    vec3 P;
    float tw,ts;
    bool w=hit(uv,P,tw,ts);
    vec3 rd=rdir(uv);
    if(!w){
      float d=dz(uv);
      vec3 e=edge(uv,uPx*.72);
      if(d<=0.) return mix(sky(rd),vec3(.05,.07,.16),e.x*.5*uDay);
      vec4 a=S(uv);
      int r=int(a.a+.5);
      bool ci=isC(r);
      vec3 c=a.rgb;
      float fk=floor(fogAt(d,r)*6.+.5)/6.;
      if(d>40.&&!ci) fk=max(fk,.22);
      if(ci&&r!=16&&r!=17) fk=max(fk,(.14+.14*step(rd.y*d+6.,38.))*(1.-.55*uDay));
      c=mix(c,uFogC+dome(rd)*.25,fk);
      float k=ci?max(e.x*.7,e.y*.3):max(e.x,max(e.z*.72*step(d,55.),e.y*.55*step(d,34.)));
      if(r==20||r==16||r==8) k*=.25;
      vec3 P2=uCam+rd*ts;
      vec2 q=uPx*.95/uRes;
      vec4 c0=texture(uG,uv),t1=texture(uG,uv+vec2(q.x,0.)),t2=texture(uG,uv-vec2(q.x,0.)),t3=texture(uG,uv+vec2(0.,q.y)),t4=texture(uG,uv-vec2(0.,q.y));
      float thin=min(min(c0.w,min(t1.w,t2.w)),min(t3.w,t4.w));
      vec4 z4=vec4(t1.z,t2.z,t3.z,t4.z);
      vec4 j4=mix(vec4(1.),abs(c0.z/max(z4,.1)-1.),step(.001,z4));
      float jump=max(max(j4.x,j4.y),max(j4.z,j4.w));
      float gold=step(0.,thin)*step(.0085,jump);
      if(!ci){
        float nt=1.-uDay;
        if(thin<0.) k*=c0.w<0.?mix(1.,.72,nt):mix(1.,.10,nt);
        else if(gold<.5) k*=mix(1.,.80,nt);
      }
      vec3 il=ci?mix(mix(vec3(.16,.22,.42),uFogC,.30),show(P2.y)*.9+.1,uCity*.7):inkAt(P2,a.rgb,nrm(uv),1.-uRain,gold);
      c=mix(c,il,k*mix(1.,.55,smoothstep(45.,75.,d)*(ci?0.:1.)));
      c+=giP(uCam+rd*min(ts*.85,40.))*.03*uNight*(1.+uRain);
      return c;
    }
    vec3 n=wav(P.xz,.5,.05);
    float rg;
    n.xz+=rings(P.xz,tw,rg)*.5;
    vec2 r=refr(uv,n,tw,1.1);
    float dp=depthAt(r);
    vec4 a=S(r);
    int ro=int(a.a+.5);
    float q=floor(clamp(dp,0.,24.)/4.);
    vec3 c=mix(uDeep,mix(uShal*.55,a.rgb*vec3(.62,1.,.94),.55),exp(-(q+.4)*(ro==2?.0:.75)));
    if(ro==2) c=a.rgb*mix(vec3(.8,.95,.8),uDeep*2.,.25+.03*dp);
    c=mix(c,uShal,step(34.,tw)*.35+step(70.,tw)*.30);
    float s=log(tw)*11.;
    float nn=nz(vec2(P.x*.022/(.35+tw*.012)+uT*.004,s*.03)).r;
    float x=s+nn*3.;
    float cut=(hash(vec2(floor(x),4.))-.5);
    vec2 mu=uv+vec2(cut*.022+.010*sin(uT*.8+floor(x)),n.z*.02);
    vec3 sk=mix(uHor,uZen,.5)*mix(1.,.7,uNight);
    vec4 m=MR(mu);
    vec3 rf=refl(mu,P,sk);
    float gap=step(.16+.42*smoothstep(10.,7.,tw),fract(x));
    float cov=step(.25,m.a), ci=step(.75,m.a);
    float li=max(max(rf.r,rf.g),rf.b);
    float k=mix(.14,.08+.72*step(.55,li),uNight)*cov*mix(1.,mix(0.,1.,step(.4,spill(P.z))),ci*uNight);
    c=mix(c,rf*mix(vec3(.62,.86,.88),vec3(1.),uNight),k*gap);
    c+=show(40.)*uCity*step(.35,spill(P.z))*gap*step(.44,nz(vec2(P.x*.02+floor(x)*.3,floor(x)*.2)).r)*.36;
    float gt=step(.90,fract(x*.5))*step(.62,nz(vec2(P.x*.06/(.3+tw*.02)+floor(x*.5)*.37,floor(x*.5)*.21+uT*.004)).r);
    c=mix(c,mix(uShal,vec3(1.),.45)*(uAmbU+uSunC),gt*mix(.35,.85,uDay));
    {
      vec3 g=giP(P);
      float gl=max(max(g.r,g.g),g.b)+1e-4;
      vec3 w2=mix(uDeep*.62,mix(vec3(1.,.70,.27),g/gl,.35),step(.14,gl)*(1.-uDay));
      c=mix(c,w2,pen(P,tw)*mix(.70,.85,uNight));
    }
    c=mix(c,mix(uAmbU*1.1,rf+.2,uNight*.6),step(.3,rg)*.8);
    float ct=abs(depthAt(uv));
    c=mix(c,mix(vec3(1.),uShal,.2)*(uAmbU+uSunC*.6)+giP(P)*.3*uNight,step(ct,.16)*step(tw,100.));
    return mix(c,uFogC+dome(rd)*.2,floor(fogAt(tw,0)*6.+.5)/6.);
  }
`,
  fin: `
  vec3 fin(vec2 uv){
    vec3 b=B(uv).rgb;
    vec3 c=C(uv).rgb+b*.42;
    vec2 q=gl_FragCoord.xy/uPx;
    float R=max(rainL(q,.055,2.1,.045),rainL(q+31.,.11,1.9,.055));
    c=mix(c,mix(uAmbU*.95,vec3(1.),.18)+b*1.3,step(.35,R)*uRain*.50);
    return c/(1.+max(c-.9,0.)*.4);
  }
`,
};
