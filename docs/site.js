// Runs the app's own character code (buddies.js) in the page.
{
const $=id=>document.getElementById(id),all=CASTS.flatMap(([style,,list])=>list.map(([fn,name,desc])=>({fn,name,desc,style}))),find=n=>all.find(b=>b.name==n);
const still=matchMedia('(prefers-reduced-motion: reduce)').matches;
G.dark=true;G.lvl=68;let chosen=find('Biscuit'),px=0,py=0;

/* ---- drawing ---- */
const views=[],seen=new IntersectionObserver(es=>es.forEach(e=>{const v=views.find(v=>v.cv==e.target);v.on=e.isIntersecting;if(still&&v.on)settle(v)}),{rootMargin:'60px'});
// top: how much of the scene (90 x 66) is skipped above the picture
function show(cv,buddy,{top=0,ground=0}={}){const v={cv,buddy,top,ground,on:false,S:null};views.push(v);seen.observe(cv);return v}
const fresh=()=>({t:5+Math.random()*20,lvl:G.lvl,chg:+G.chg,low:+(!G.chg&&G.lvl<=20),dt:0});
function draw(v,dt){
  const b=v.buddy(),r=Math.min(3,devicePixelRatio||1),w=v.cv.clientWidth,h=v.cv.clientHeight;if(!w)return;
  if(v.name!=b.name){v.name=b.name;v.S=fresh()}
  if(v.cv.width!=round(w*r)||v.cv.height!=round(h*r)){v.cv.width=round(w*r);v.cv.height=round(h*r)}
  const S=v.S,q=1-Math.exp(-dt*5),k=v.cv.width/90;S.dt=dt;S.t+=dt;S.lvl=lerp(S.lvl,G.lvl,q);S.chg=lerp(S.chg,+G.chg,q);S.low=lerp(S.low,+(!G.chg&&G.lvl<=20),q);
  c=v.cv.getContext('2d');c.setTransform(1,0,0,1,0,0);c.globalAlpha=1;c.clearRect(0,0,v.cv.width,v.cv.height);c.setTransform(k,0,0,k,0,-v.top*k);PU=k;
  const box=v.cv.getBoundingClientRect();mouse={x:px-(box.left+box.width/2),y:py-(box.top+box.height*.45)};
  b.fn(S);
}
function settle(v){for(let i=0;i<40;i++)draw(v,.03)}
let last=0;
function loop(now){requestAnimationFrame(loop);if(now-last<30)return;const dt=Math.min(.06,(now-last)/1000);last=now;for(const v of views)if(v.on)draw(v,dt)}
addEventListener('pointermove',e=>{px=e.clientX;py=e.clientY},{passive:true});

/* ---- the page ---- */
show($('live'),()=>chosen);show($('big'),()=>chosen,{top:1});
const buttons=[];
function choose(b){chosen=b;for(const[el,x]of buttons)el.setAttribute('aria-pressed',x==b);$('who').textContent=b.name;$('what').textContent=b.desc;refresh()}
function refresh(){if(still)for(const v of views)if(v.on)settle(v)}
for(const n of['Sakura','Disco','Cinder','Ember','Trio','Sunny']){const b=find(n),el=document.createElement('button');el.type='button';el.setAttribute('aria-label',`Try ${n}`);el.append(document.createElement('canvas'));el.onclick=()=>choose(b);document.querySelector('.hill').append(el);show(el.firstChild,()=>b)}
for(const b of all){const el=document.createElement('button');el.type='button';el.className='tile';el.title=b.desc;el.append(document.createElement('canvas'),b.name);el.onclick=()=>choose(b);$('grid').append(el);buttons.push([el,b]);show(el.firstChild,()=>b)}
const sync=()=>{$('level').value=G.lvl;$('levelText').textContent=G.lvl+'%';$('plug').textContent=G.chg?'Unplug':'Plug in';$('plug').setAttribute('aria-pressed',!!G.chg);refresh()};
$('level').oninput=e=>{G.lvl=+e.target.value;sync()};$('plug').onclick=()=>{G.chg=!G.chg;sync()};choose(chosen);sync();
const tick=()=>$('clock').textContent=new Date().toLocaleTimeString([],{hour:'numeric',minute:'2-digit'});tick();setInterval(tick,5000);
requestAnimationFrame(still?()=>refresh():loop);

if(/iPhone|iPad|Android/.test(navigator.userAgent))$('needs').textContent='Free. Open this page on your Mac to install.';

/* ---- how many downloads: GitHub counts them, for every version ---- */
fetch('https://api.github.com/repos/ruturajbayad/battery-buddies/releases?per_page=100').then(r=>r.ok?r.json():Promise.reject()).then(rs=>{
  const n=rs.flatMap(r=>r.assets).filter(a=>a.name=='Battery.Buddies.dmg').reduce((s,a)=>s+a.download_count,0);
  if(n){$('count').textContent=`${n.toLocaleString()} ${n==1?'download':'downloads'}`;$('count').hidden=false}}).catch(()=>{});

/* ---- the sunset: a few colours and an ordered dither, one dot per 4 px ---- */
const BM=[0,32,8,40,2,34,10,42,48,16,56,24,50,18,58,26,12,44,4,36,14,46,6,38,60,28,52,20,62,30,54,22,3,35,11,43,1,33,9,41,51,19,59,27,49,17,57,25,15,47,7,39,13,45,5,37,63,31,55,23,61,29,53,21].map(v=>(v+.5)/64);
const hex=a=>a.map(h=>[1,3,5].map(i=>parseInt(h.substr(i,2),16))),SKY=hex(['#1d1a45','#2f2768','#53358a','#8a4598','#c95b93','#f0838a','#ffab8c','#ffcfa0']),SUN=hex(['#fff6cf','#ffe9a3','#ffd27d','#ffb56b']),FAR=hex(['#b2568f','#8a4590','#6b3c8a']),NEAR=hex(['#5b3786','#472d74','#3a2768','#2b2150']),GROUND=hex(['#2c4a4a','#213a45','#1a2440','#17142f']);
const hash=n=>{const s=Math.sin(n*127.1)*43758.5;return s-Math.floor(s)};
function scene(){
  const cv=$('scene'),D=4,w=Math.ceil(cv.clientWidth/D),h=Math.ceil(cv.clientHeight/D);if(!w||cv.width==w&&cv.height==h)return;cv.width=w;cv.height=h;
  const x=cv.getContext('2d'),im=x.createImageData(w,h),put=(i,j,p)=>{if(i<0||j<0||i>=w||j>=h)return;const o=(j*w+i)*4;im.data[o]=p[0];im.data[o+1]=p[1];im.data[o+2]=p[2];im.data[o+3]=255};
  const pick=(pal,v,i,j)=>{v=Math.max(0,Math.min(pal.length-1.001,v));const k=Math.floor(v);return pal[k+(v-k>BM[(j%8)*8+i%8]?1:0)]};
  const b=$('big').getBoundingClientRect(),t=cv.getBoundingClientRect(),cx=(b.left+b.width/2-t.left)/D,words=document.querySelector('.words').getBoundingClientRect(),low=(words.bottom-t.top)/D,R=Math.min(b.width*.37/D,(h-38-low)*.52),cy=low+5+R,flat=h-38;
  for(let j=0;j<h;j++)for(let i=0;i<w;i++){const d=Math.hypot(i-cx,j-cy);put(i,j,d<R?pick(SUN,(j-cy+R)/(2*R)*3.4,i,j):pick(SKY,Math.pow(j/flat,1.25)*7.2+Math.max(0,1-(d-R)/(R*1.2))*1.1*(j/flat),i,j))}
  for(let n=0;n<w*.45;n++){const i=Math.floor(hash(n)*w),j=13+Math.floor(hash(n+99)*h*.36);if(Math.hypot(i-cx,j-cy)<R+10||Math.abs(i-w/2)<words.width/D/2+4&&j<low+2)continue;const big=n%8==0;put(i,j,big?[255,255,255]:n%2?[201,184,245]:[143,127,208]);if(big)for(const[a,e]of[[-1,0],[1,0],[0,-1],[0,1]])put(i+a,j+e,[168,147,230])}
  const hill=(base,amp,f,ph,pal,lit)=>{for(let i=0;i<w;i++){const y=Math.round(base+Math.sin(i*f+ph)*amp+Math.sin(i*f*2.7+ph*2)*amp*.35);for(let j=y;j<h;j++)put(i,j,j==y?lit:pick(pal,(j-y)/13,i,j))}};
  hill(flat-13,6,.035,1,FAR,[255,183,154]);hill(flat-2,5,.05,4,NEAR,[196,99,154]);
  const g=h-14;for(let i=0;i<w;i++){for(let j=g;j<h;j++)put(i,j,pick(GROUND,(j-g)/3.2,i,j));const e=1+Math.floor(hash(i*3.3)*3);for(let j=1;j<=e;j++)put(i,g-j,i%3?[60,107,85]:[91,154,99])}
  x.putImageData(im,0,0)}
new ResizeObserver(scene).observe($('scene'));new ResizeObserver(()=>{$('scene').width=0;scene()}).observe(document.querySelector('.words'));document.fonts?.ready.then(()=>{$('scene').width=0;scene()});
}
