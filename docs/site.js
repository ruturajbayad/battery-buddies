// Runs the app's own character code (buddies.js) in the page, plain or printed in dots.
{
const $=id=>document.getElementById(id),$$=s=>[...document.querySelectorAll(s)],all=CASTS.flatMap(([,,list])=>list.map(([fn,name,desc])=>({fn,name,desc}))),find=n=>all.find(b=>b.name==n);
const still=matchMedia('(prefers-reduced-motion: reduce)').matches,INK='#15131c',HOT='#ff6a13';
G.dark=false;G.chg=false;G.lvl=68;let chosen=find('Biscuit'),px=-999,py=-999,T=0,dark=document.documentElement.dataset.theme=='dark';const CREAM='#f7f2ea';

/* ---- one buddy, k pixels per unit, its scene's corner at x, y ---- */
const views=[],now=o=>({lvl:G.lvl,chg:!!G.chg,...o}),fresh=g=>({t:5+Math.random()*20,lvl:g.lvl,chg:+g.chg,low:+(!g.chg&&g.lvl<=20),dt:0});
function put(ctx,v,b,k,x,y,dt){
  const g=now(v.set),keep=[G.lvl,G.chg];const white=v.hot?.()&&b.name=='Dotty';G.dark=white||dark&&!v.light;if(v.name!=b.name){v.name=b.name;v.S=fresh(g)}
  const S=v.S,q=1-Math.exp(-dt*5),low=+(!g.chg&&g.lvl<=20);S.dt=dt;S.t+=dt;S.lvl=lerp(S.lvl,g.lvl,q);S.chg=lerp(S.chg,+g.chg,q);S.low=lerp(S.low,low,q);
  G.lvl=g.lvl;G.chg=g.chg;PU=k;const r=v.cv.getBoundingClientRect();mouse={x:px-(r.left+r.width/2),y:py-(r.top+r.height*.45)};
  c=ctx;c.save();c.setTransform(k,0,0,k,x,y);b.fn(S);c.restore();
  if(white){c.save();c.setTransform(1,0,0,1,0,0);c.globalCompositeOperation='source-in';c.fillStyle='#fff';c.fillRect(0,0,c.canvas.width,c.canvas.height);c.restore()} // Dotty is all one ink: white on orange
  [G.lvl,G.chg]=keep;G.dark=false}
const size=(v,most=3)=>{const r=Math.min(most,devicePixelRatio||1),w=v.cv.clientWidth,h=v.cv.clientHeight;if(!w)return 0;if(v.cv.width!=round(w*r)||v.cv.height!=round(h*r)){v.cv.width=round(w*r);v.cv.height=round(h*r)}return r};
const seen=new IntersectionObserver(es=>es.forEach(e=>{const v=views.find(v=>v.cv==e.target);v.on=e.isIntersecting;if(still&&v.on)settle(v)}),{rootMargin:'60px'});
function add(v){views.push(v);seen.observe(v.cv);return v}
const plain=(cv,buddy,set,hot)=>add({cv,buddy,set,hot,draw(dt){if(!size(this))return;const x=cv.getContext('2d');x.clearRect(0,0,cv.width,cv.height);put(x,this,this.buddy(),cv.width/90,0,0,dt)}});

/* ---- the same buddy as a print: dots of ink that grow with the shade and step aside for the pointer ----
   place(w,h) says how big a unit is and where the middle of the battery (43, 29) goes, and the size of a dot */
const P2=CanvasRenderingContext2D.prototype,noText=f=>{const a=P2.fillText,b=P2.strokeText;P2.fillText=P2.strokeText=()=>{};try{f()}finally{P2.fillText=a;P2.strokeText=b}};
function print(cv,buddy,place,{set,onHot=false}={}){const o=document.createElement('canvas'),g=o.getContext('2d',{willReadFrequently:true}),Z=3;let sa,sb,sw=0,rx=-999,ry=-999; // sa, sb: how big each dot is now, in ink and in the second colour
 
  return add({cv,buddy,set,light:onHot,gap:0,draw(dt){const r=size(this,2);if(!r)return;const w=cv.clientWidth,h=cv.clientHeight,{k,x,y,p}=place(w,h),W=Math.ceil(w/p),H=Math.ceil(h/p);
    if(o.width!=W*Z||o.height!=H*Z){o.width=W*Z;o.height=H*Z}
    const jump=!sa||sa.length!=W*H||sw!=W||!dt;if(jump){sa=new Float32Array(W*H);sb=new Float32Array(W*H);sw=W}const ease=jump?1:1-Math.exp(-dt/.06);g.clearRect(0,0,o.width,o.height);const u=k/p*Z;noText(()=>put(g,this,this.buddy(),u,x/p*Z-43*u,y/p*Z-29*u,dt));
    const d=g.getImageData(0,0,o.width,o.height).data,A=new Path2D,B=new Path2D,box=cv.getBoundingClientRect(),tx=px-box.left,ty=py-box.top,far=px<-900,pe=1-Math.exp(-dt/.05);if(far||rx<-900){rx=far?-999:tx;ry=far?-999:ty}else{rx+=(tx-rx)*pe;ry+=(ty-ry)*pe}const mx=rx,my=ry;
    for(let j=0;j<H;j++)for(let i=0;i<W;i++){let R=0,Q=0,L=0,a=0;for(let n=0;n<Z;n++)for(let m=0;m<Z;m++){const q=((j*Z+n)*o.width+i*Z+m)*4,e=d[q+3]/255;R+=d[q]*e;Q+=d[q+1]*e;L+=d[q+2]*e;a+=e}
      const at=j*W+i;let s=0,alt=false;if(a>0){a/=Z*Z;R/=Z*Z*255;Q/=Z*Z*255;L/=Z*Z*255;const wh=1-a,lum=(R*.3+Q*.59+L*.11)+wh,sat=max(R,Q,L)-min(R,Q,L);
      if(onHot){const l=(lum-wh)/a;alt=l>.5;s=(alt?.25+(l-.5)*1.7:.35+(.5-l)*1.6)*a}else if(dark){alt=sat>.3;s=alt?.35*a+sat*.8:(lum-wh)*.86;if(s<.03)s=0}else{alt=sat>.3;s=alt?.35*a+sat*.8:(1-lum)*1.12+.02;if(!alt&&1-lum<.02)s=0}}
      // every dot grows or shrinks to its new size, and one colour fades out as the other comes in
      const want=sqrt(clamp(s,0,1));sa[at]+=((alt?0:want)-sa[at])*ease;sb[at]+=((alt?want:0)-sb[at])*ease;if(sa[at]<.04&&sb[at]<.04)continue;
      let X=(i+.5+(j&1)*.5)*p,Y=(j+.5)*p,D=p*.62;const q=hypot(X-mx,Y-my),f=max(0,1-q/130);if(f){X+=(X-mx)/max(q,1)*f*f*34;Y+=(Y-my)/max(q,1)*f*f*34;D*=1-f*.35}
      for(const[t,z]of[[B,sb[at]*D],[A,sa[at]*D]])if(z>.2){t.moveTo(X+z,Y);t.arc(X,Y,z,0,TAU)}}
    const x2=cv.getContext('2d');x2.setTransform(r,0,0,r,0,0);x2.clearRect(0,0,w,h);x2.fillStyle=onHot?'#fff':HOT;x2.fill(B);x2.fillStyle=dark&&!onHot?CREAM:INK;x2.fill(A)}})}

const settle=v=>{for(let i=0;i<40;i++)v.draw(.03)},refresh=()=>{if(still)for(const v of views)if(v.on)settle(v)};
// the big ones are drawn as often as the screen can show; the small ones 60 times a second
let last=0;function loop(t){requestAnimationFrame(loop);T+=Math.min(.06,(t-last)/1000);last=t;for(const v of views){if(!v.on){v.was=0;continue}const d=t-(v.was||t-16);if(d<(v.gap??15))continue;v.was=t;v.draw(Math.min(.06,d/1000))}}
addEventListener('pointermove',e=>{if(e.pointerType!='touch'){px=e.clientX;py=e.clientY}},{passive:true});document.documentElement.addEventListener('pointerleave',()=>px=py=-999);

/* ---- the page ---- */
// The picture fills the space the layout leaves for it (.slot). With room for the full poster it runs off the page instead,
// starting under the headline and to the right of the text
const roomy=matchMedia('(min-aspect-ratio: 6/5) and (min-height: 641px)');
const slot=cv=>{const s=cv.parentElement.querySelector('.slot').getBoundingClientRect(),o=cv.getBoundingClientRect(),k=min(s.width/54,(s.height-16)/39);return{k,x:s.left-o.left+s.width/2-.5*k,y:s.top-o.top+s.height/2+8*k,p:clamp(k*.6,3,10)}};
const poster=(cv,wide,low)=>(w,h)=>{if(!roomy.matches)return slot(cv);const o=cv.getBoundingClientRect(),box=s=>cv.parentElement.querySelector(s).getBoundingClientRect(),k=w*wide/90;return{k,x:max(w*.65,box('.say').right-o.left+16+27*k),y:max(h*low+5*k,box('h1,h2').bottom-o.top+25*k),p:clamp(k*.5,5,14)}};
print($('poster'),()=>find('Biscuit'),poster($('poster'),1.22,.93));
// the chosen one, large, exactly as the app draws it
// the chosen one stands in the middle of the page, or as near to it as the words on its left allow
const words=document.createRange();words.selectNodeContents(document.querySelector('.stage h2'));
const onstage=cv=>{const s=slot(cv);if(!matchMedia('(min-aspect-ratio:6/5)').matches)return s;const o=cv.getBoundingClientRect(),left=max(words.getBoundingClientRect().right,$('what').getBoundingClientRect().left+(roomy.matches?280:0))-o.left,room=o.width-16;s.x=min(max(o.width/2,left+20+27*s.k),max(s.x,room-28*s.k));return s};
add({cv:$('stage'),gap:0,light:true,hot:()=>true,draw(dt){const r=size(this);if(!r)return;const x=this.cv.getContext('2d'),s=onstage(this.cv);x.clearRect(0,0,this.cv.width,this.cv.height);const k=max(1,floor(s.k*r));put(x,this,chosen,k,round(s.x*r-43*k),round(s.y*r-29*k),dt)}}); // whole pixels, or seams show in the pixel characters
print($('end'),()=>find('Biscuit'),poster($('end'),1.05,.92),{onHot:true,set:{chg:true,lvl:92}});
for(const cv of $$('.facts canvas')){const b=find(cv.dataset.b);print(cv,()=>b,w=>({k:w*1.35/90,x:w*.47,y:w*.36,p:clamp(w/70,4,6)}))}
const buttons=all.map(b=>{const el=document.createElement('button');el.type='button';el.className='tile';el.title=b.desc;el.append(document.createElement('canvas'),b.name);el.onclick=()=>{choose(b);$('try').scrollIntoView()};$('grid').append(el);plain(el.firstChild,()=>b,undefined,()=>b==chosen);return[el,b]});
function choose(b){chosen=b;for(const[el,x]of buttons)el.setAttribute('aria-pressed',x==b);$('who').textContent=b.name;$('what').textContent=b.desc;refresh()}
function sync(){$('level').value=G.lvl;$('level').style.setProperty('--v',G.lvl/100);$('levelText').textContent=G.lvl+'%';for(const b of $$('.plug')){b.textContent=G.chg?'Unplug':'Plug in';b.setAttribute('aria-pressed',!!G.chg)}refresh()}
$('level').oninput=e=>{G.lvl=+e.target.value;sync()};for(const b of $$('.plug'))b.onclick=()=>{G.chg=!G.chg;sync()};choose(chosen);sync();
// the chosen character in the menu bar above the notch
add({cv:$('mini'),set:NOTCH,light:true,draw(dt){if(!size(this))return;const x=this.cv.getContext('2d');x.clearRect(0,0,this.cv.width,this.cv.height);put(x,this,chosen,this.cv.width/90,0,0,dt)}});
// the arrow in the install window: dots marching to the folder
add({cv:$('arrow'),draw(dt){const cv=this.cv,r=size(this,2);if(!r)return;const x=cv.getContext('2d'),w=cv.clientWidth,h=cv.clientHeight,p=max(6,h/11),n=floor(w/p)-1,m=(h/p-1)/2;x.setTransform(r,0,0,r,0,0);x.clearRect(0,0,w,h);x.fillStyle=dark?CREAM:INK;
  for(let i=0;i<n;i++)for(let j=-5;j<=5;j++){const head=n-1-i;if(!(head<6?abs(j)<=head:abs(j)<2))continue;const s=.3+.2*sin(i*.55-T*5);x.beginPath();x.arc((i+1)*p,h/2+j*p,p*clamp(s+(head<6?.12:0),.1,.5),0,TAU);x.fill()}}});

/* ---- the trackpad's edges: slide up or down. Pop sings louder or quieter, and the screen gets lighter or darker ---- */
{const SING={lvl:88,chg:true},pop=plain($('singer'),()=>find('Pop'),SING),at={sound:.6,bright:.9};pop.light=true;
const show=(id,say)=>{const v=at[id],el=$(id),n=round(v*100);el.style.setProperty('--v',v);el.classList.toggle('full',v>.24);el.setAttribute('aria-valuenow',n);const m=document.querySelector('.middle');if(id=='sound'){SING.chg=n>0;m.style.setProperty('--s',.62+v*.38)}else m.style.setProperty('--b',.25+v*.75);if(say)$('said').textContent=(id=='sound'?n?'Volume ':'Muted':'Brightness ')+(id=='sound'&&!n?'':n+'%');refresh()};
for(const id of['sound','bright']){const el=$(id);let y0,v0;show(id);
  el.onpointerdown=e=>{el.setPointerCapture(e.pointerId);y0=e.clientY;v0=at[id]};el.onpointermove=e=>{if(y0==null)return;const v=clamp(v0+(y0-e.clientY)/el.clientHeight,0,1);if(floor(v*16)!=floor(at[id]*16))navigator.vibrate?.(6);at[id]=v;show(id,1)};el.onpointerup=el.onpointercancel=()=>y0=null;
  el.onkeydown=e=>{const d={ArrowUp:.05,ArrowRight:.05,ArrowDown:-.05,ArrowLeft:-.05}[e.key];if(!d)return;e.preventDefault();at[id]=clamp(round((at[id]+d)*100)/100,0,1);show(id,1)}}}

/* ---- a dusty keyboard: a cloth wipes it by itself, or follows your pointer ---- */
{const rows=['`1234567890-=<','>QWERTYUIOP[]\\','^ASDFGHJKL;\'~','^ZXCVBNM,./^'],keys=[];rows.forEach((r,j)=>{const wide={0:[13,1.5],1:[0,1.5],2:[0,1.75],3:[0,2.25]}[j];let x=0;[...r].forEach((ch,i)=>{let w=1;if(i==wide[0])w=wide[1];if(i==r.length-1)w=14.5-x;keys.push({x,y:j,w,ch:/[A-Z0-9]/.test(ch)?ch:''});x+=w})});
let q=0;for(const w of[1,1,1,1.25,5,1.25,1,1,2])keys.push({x:q,y:4,w,ch:''}),q+=w;
const dust=Array.from({length:230},()=>({x:Math.random()*14.5,y:Math.random()*5,r:.035+Math.random()*.075,a:1}));let left=60,rest=0,cx=0,cy=0;
add({cv:$('board'),draw(dt){const cv=this.cv,r=size(this,2);if(!r)return;const x=cv.getContext('2d'),w=cv.clientWidth,h=cv.clientHeight,u=min((w-28)/14.5,(h-66)/5),ox=(w-14.5*u)/2,oy=max(14,(h-44-5*u)/2),b=cv.getBoundingClientRect(),ink=dark?CREAM:INK,mine=px>b.left&&px<b.right&&py>b.top&&py<b.bottom;
  x.setTransform(r,0,0,r,0,0);x.clearRect(0,0,w,h);
  const tx=mine?(px-b.left-ox)/u:7.25+6.6*sin(T*1.1),ty=mine?(py-b.top-oy)/u:2.5+2.1*sin(T*.37+1),e=1-Math.exp(-dt*(mine?24:6));cx+=(tx-cx)*e;cy+=(ty-cy)*e;
  let n=0;for(const d of dust){if(!rest&&hypot((d.x-cx)/1.25,(d.y-cy)/.95)<1)d.a=max(0,d.a-dt*9);if(d.a>.05)n++}
  if(rest){rest-=dt;if(rest<=0){rest=0;left=60;for(const d of dust){d.a=1;d.x=Math.random()*14.5;d.y=Math.random()*5}}}else{left=max(0,left-dt);if(n<4||left<=0){rest=3;for(const d of dust)d.a=0}}
  const say=rest?'All clean. Your keyboard is back.':`Your keyboard is off. Back in ${Math.ceil(left)}`;if(say!=this.say)$('wiped').textContent=this.say=say;
  x.lineWidth=max(1.5,u*.07);x.textAlign='center';x.textBaseline='middle';x.font=`700 ${u*.4}px "Instrument Sans",system-ui`;for(const k of keys){x.beginPath();x.roundRect(ox+k.x*u+u*.06,oy+k.y*u+u*.06,k.w*u-u*.12,u*.88,u*.16);if(rest){x.fillStyle=HOT;x.fill()}x.strokeStyle=x.fillStyle=rest&&!dark?INK:ink;x.globalAlpha=rest?1:.42;x.stroke();if(k.ch){if(rest)x.fillStyle=INK;x.fillText(k.ch,ox+(k.x+k.w/2)*u,oy+(k.y+.53)*u)}x.globalAlpha=1}
  x.fillStyle=ink;x.beginPath();for(const d of dust)if(d.a>0){const z=d.r*u*sqrt(d.a);x.moveTo(ox+d.x*u+z,oy+d.y*u);x.arc(ox+d.x*u,oy+d.y*u,z,0,TAU)}x.fill();
  if(!rest){x.save();x.translate(ox+cx*u,oy+cy*u);x.rotate(.12*sin(T*7));x.fillStyle=HOT;x.beginPath();x.roundRect(-u*1.1,-u*.72,u*2.2,u*1.44,u*.3);x.fill();x.fillStyle=INK;for(let j=0;j<4;j++)for(let i=0;i<6;i++){x.beginPath();x.arc((i-2.5)*u*.32,(j-1.5)*u*.3,u*.055,0,TAU);x.fill()}x.restore()}
}})}

// once the page moves, the header lets go of the edge and floats
const edge=()=>document.querySelector('.bar').classList.toggle('over',scrollY>20);addEventListener('scroll',edge,{passive:true});edge();

/* ---- light and dark: the new theme spreads from the button as a field of growing dots (the mask is in style.css) ---- */
const root=document.documentElement,sw=$('theme'),mark=()=>sw.setAttribute('aria-pressed',dark);mark();
function paint(d){dark=d;root.dataset.theme=d?'dark':'light';document.querySelector('meta[name=theme-color]').content=d?'#15131c':'#ffffff';mark();for(const v of views)if(v.on)v.draw(0);refresh()}
let busy=false;function theme(d){if(busy||d==dark)return;if(still||!document.startViewTransition||!CSS.supports('mask-composite','intersect'))return paint(d);
  busy=true;const b=sw.getBoundingClientRect(),x=b.left+b.width/2,y=b.top+b.height/2,far=hypot(max(x,innerWidth-x),max(y,innerHeight-y));root.style.setProperty('--x',x+'px');root.style.setProperty('--y',y+'px');root.classList.add('turning');
  const t=document.startViewTransition(()=>paint(d));t.ready.then(()=>root.animate({'--r':['-240px',far+'px']},{duration:clamp(far*.75,650,1000),easing:'cubic-bezier(.45,.05,.4,1)',fill:'both',pseudoElement:'::view-transition-new(root)'})).catch(()=>{});
  t.finished.finally(()=>{busy=false;root.classList.remove('turning')})}
sw.onclick=()=>{const d=!dark;try{localStorage.setItem('theme',d?'dark':'light')}catch{}theme(d)};
matchMedia('(prefers-color-scheme: dark)').addEventListener('change',e=>{let s;try{s=localStorage.getItem('theme')}catch{}if(!s)theme(e.matches)});
requestAnimationFrame(still?refresh:loop);
if(/iPhone|iPad|Android/.test(navigator.userAgent))for(const e of $$('.needs'))e.textContent='Free. Open this page on your Mac to install.';

/* ---- how many downloads: GitHub counts them, for every version. Automatic updates use another file ---- */
const total=n=>{if(!(n>0))return;for(const e of $$('.count'))e.textContent=n.toLocaleString();for(const e of $$('.unit'))e.textContent=n==1?'download':'downloads';for(const e of $$('.total'))e.hidden=false};
const saved=v=>{try{return v?localStorage.setItem('downloads',v):+localStorage.getItem('downloads')}catch{return 0}};
fetch('https://api.github.com/repos/ruturajbayad/battery-buddies/releases?per_page=100').then(r=>r.ok?r.json():Promise.reject()).then(rs=>{
  const n=rs.flatMap(r=>r.assets).filter(a=>a.name=='Battery.Buddies.dmg').reduce((s,a)=>s+a.download_count,0);if(n)saved(n);total(n)}).catch(()=>total(saved()));
}
