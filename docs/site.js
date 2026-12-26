// Runs the app's own character code (buddies.js) in the page, plain or printed in dots.
{
const $=id=>document.getElementById(id),$$=s=>[...document.querySelectorAll(s)],all=CASTS.flatMap(([,,list])=>list.map(([fn,name,desc])=>({fn,name,desc}))),find=n=>all.find(b=>b.name==n);
const still=matchMedia('(prefers-reduced-motion: reduce)').matches,INK='#15131c',HOT='#ff6a13';
G.dark=false;G.chg=false;G.lvl=68;let chosen=find('Biscuit'),px=-999,py=-999,T=0;

/* ---- one buddy, k pixels per unit, its scene's corner at x, y ---- */
const views=[],now=o=>({lvl:G.lvl,chg:!!G.chg,...o}),fresh=g=>({t:5+Math.random()*20,lvl:g.lvl,chg:+g.chg,low:+(!g.chg&&g.lvl<=20),dt:0});
function put(ctx,v,b,k,x,y,dt){
  const g=now(v.set),keep=[G.lvl,G.chg];if(v.name!=b.name){v.name=b.name;v.S=fresh(g)}
  const S=v.S,q=1-Math.exp(-dt*5),low=+(!g.chg&&g.lvl<=20);S.dt=dt;S.t+=dt;S.lvl=lerp(S.lvl,g.lvl,q);S.chg=lerp(S.chg,+g.chg,q);S.low=lerp(S.low,low,q);
  G.lvl=g.lvl;G.chg=g.chg;PU=k;const r=v.cv.getBoundingClientRect();mouse={x:px-(r.left+r.width/2),y:py-(r.top+r.height*.45)};
  c=ctx;c.save();c.setTransform(k,0,0,k,x,y);b.fn(S);c.restore();[G.lvl,G.chg]=keep}
const size=(v,most=3)=>{const r=Math.min(most,devicePixelRatio||1),w=v.cv.clientWidth,h=v.cv.clientHeight;if(!w)return 0;if(v.cv.width!=round(w*r)||v.cv.height!=round(h*r)){v.cv.width=round(w*r);v.cv.height=round(h*r)}return r};
const seen=new IntersectionObserver(es=>es.forEach(e=>{const v=views.find(v=>v.cv==e.target);v.on=e.isIntersecting;if(still&&v.on)settle(v)}),{rootMargin:'60px'});
function add(v){views.push(v);seen.observe(v.cv);return v}
const plain=(cv,buddy,set)=>add({cv,buddy,set,draw(dt){if(!size(this))return;const x=cv.getContext('2d');x.clearRect(0,0,cv.width,cv.height);put(x,this,this.buddy(),cv.width/90,0,0,dt)}});

/* ---- the same buddy as a print: dots of ink that grow with the shade and step aside for the pointer ----
   place(w,h) says how big a unit is and where the middle of the battery (43, 29) goes, and the size of a dot */
const P2=CanvasRenderingContext2D.prototype,noText=f=>{const a=P2.fillText,b=P2.strokeText;P2.fillText=P2.strokeText=()=>{};try{f()}finally{P2.fillText=a;P2.strokeText=b}};
function print(cv,buddy,place,{set,onHot=false}={}){const o=document.createElement('canvas'),g=o.getContext('2d',{willReadFrequently:true}),Z=2;
  return add({cv,buddy,set,draw(dt){const r=size(this,2);if(!r)return;const w=cv.clientWidth,h=cv.clientHeight,{k,x,y,p}=place(w,h),W=Math.ceil(w/p),H=Math.ceil(h/p);
    if(o.width!=W*Z||o.height!=H*Z){o.width=W*Z;o.height=H*Z}g.clearRect(0,0,o.width,o.height);const u=k/p*Z;noText(()=>put(g,this,this.buddy(),u,x/p*Z-43*u,y/p*Z-29*u,dt));
    const d=g.getImageData(0,0,o.width,o.height).data,A=new Path2D,B=new Path2D,box=cv.getBoundingClientRect(),mx=px-box.left,my=py-box.top;
    for(let j=0;j<H;j++)for(let i=0;i<W;i++){let R=0,Q=0,L=0,a=0;for(let n=0;n<Z;n++)for(let m=0;m<Z;m++){const q=((j*Z+n)*o.width+i*Z+m)*4,e=d[q+3]/255;R+=d[q]*e;Q+=d[q+1]*e;L+=d[q+2]*e;a+=e}
      if(a<.12)continue;a/=4;R/=1020;Q/=1020;L/=1020;const wh=1-a,lum=(R*.3+Q*.59+L*.11)+wh,sat=max(R,Q,L)-min(R,Q,L);let s,alt;
      if(onHot){const l=(lum-wh)/a;alt=l>.5;s=(alt?.25+(l-.5)*1.7:.35+(.5-l)*1.6)*a}else{alt=sat>.3;s=alt?.35+sat*.8:(1-lum)*1.12+.02;if(!alt&&1-lum<.02)continue}
      let X=(i+.5+(j&1)*.5)*p,Y=(j+.5)*p,D=p*.62*sqrt(clamp(s,0,1));const q=hypot(X-mx,Y-my),f=max(0,1-q/130);if(f){X+=(X-mx)/max(q,1)*f*f*34;Y+=(Y-my)/max(q,1)*f*f*34;D*=1-f*.35}
      const t=alt?B:A;t.moveTo(X+D,Y);t.arc(X,Y,D,0,TAU)}
    const x2=cv.getContext('2d');x2.setTransform(r,0,0,r,0,0);x2.clearRect(0,0,w,h);x2.fillStyle=onHot?'#fff':HOT;x2.fill(B);x2.fillStyle=INK;x2.fill(A)}})}

const settle=v=>{for(let i=0;i<40;i++)v.draw(.03)},refresh=()=>{if(still)for(const v of views)if(v.on)settle(v)};
let last=0;function loop(t){requestAnimationFrame(loop);if(t-last<30)return;const dt=Math.min(.06,(t-last)/1000);last=t;T+=dt;for(const v of views)if(v.on)v.draw(dt)}
addEventListener('pointermove',e=>{if(e.pointerType!='touch'){px=e.clientX;py=e.clientY}},{passive:true});document.documentElement.addEventListener('pointerleave',()=>px=py=-999);

/* ---- the page ---- */
// how far down its section an element starts or ends
const edge=(el,side,cv)=>{el=document.querySelector(el);return el.getBoundingClientRect()[side]-cv.getBoundingClientRect().top};
// on narrow screens the picture fills the space between two pieces of text; on wide ones it never climbs into the headline
const between=(cv,w,wide,up,down)=>{const a=edge(up,'bottom',cv)+14,b=edge(down,'top',cv)-14,k=min(w*wide/90,(b-a)/38);return{k,x:w*.52,y:(a+b)/2+8*k,p:clamp(k*.8,4,7)}};
print($('poster'),()=>find('Biscuit'),(w,h)=>{if(w<760)return between($('poster'),w,1.5,'h1',w<560&&!document.querySelector('.hero .total').hidden?'.hero .total':'.say');const k=max(w*1.22,h*1.7)/90;return{k,x:w*.65,y:max(h*.93+5*k,edge('h1','bottom',$('poster'))+25*k),p:clamp(w/150,7,11)}});
print($('stage'),()=>chosen,(w,h)=>w<760?between($('stage'),w,1.25,'.who','.controls'):{k:min(w*.94,h*1.4)/90,x:w*.67,y:h*.44,p:clamp(w/170,6,10)},{onHot:true});
print($('end'),()=>find('Biscuit'),(w,h)=>{if(w<760)return between($('end'),w,1.5,'.end h2','.end .row');const k=max(w*1.05,h*1.45)/90;return{k,x:w*.67,y:max(h*.97,edge('.end h2','bottom',$('end'))+25*k),p:clamp(w/150,7,11)}},{onHot:true,set:{chg:true,lvl:92}});
for(const cv of $$('article canvas')){const b=find(cv.dataset.b);print(cv,()=>b,w=>({k:w*1.35/90,x:w*.47,y:w*.36,p:clamp(w/70,4,6)}))}
const buttons=all.map(b=>{const el=document.createElement('button');el.type='button';el.className='tile';el.title=b.desc;el.append(document.createElement('canvas'),b.name);el.onclick=()=>{choose(b);$('try').scrollIntoView()};$('grid').append(el);plain(el.firstChild,()=>b);return[el,b]});
function choose(b){chosen=b;for(const[el,x]of buttons)el.setAttribute('aria-pressed',x==b);$('who').textContent=b.name;$('what').textContent=b.desc;refresh()}
function sync(){$('level').value=G.lvl;$('level').style.setProperty('--v',G.lvl/100);$('levelText').textContent=G.lvl+'%';for(const b of $$('.plug')){b.textContent=G.chg?'Unplug':'Plug in';b.setAttribute('aria-pressed',!!G.chg)}refresh()}
$('level').oninput=e=>{G.lvl=+e.target.value;sync()};for(const b of $$('.plug'))b.onclick=()=>{G.chg=!G.chg;sync()};choose(chosen);sync();
// the arrow in the install window: dots marching to the folder
add({cv:$('arrow'),draw(dt){const cv=this.cv,r=size(this,2);if(!r)return;const x=cv.getContext('2d'),w=cv.clientWidth,h=cv.clientHeight,p=max(6,h/11),n=floor(w/p)-1,m=(h/p-1)/2;x.setTransform(r,0,0,r,0,0);x.clearRect(0,0,w,h);x.fillStyle=INK;
  for(let i=0;i<n;i++)for(let j=-5;j<=5;j++){const head=n-1-i;if(!(head<6?abs(j)<=head:abs(j)<2))continue;const s=.3+.2*sin(i*.55-T*5);x.beginPath();x.arc((i+1)*p,h/2+j*p,p*clamp(s+(head<6?.12:0),.1,.5),0,TAU);x.fill()}}});
requestAnimationFrame(still?refresh:loop);
if(/iPhone|iPad|Android/.test(navigator.userAgent))for(const e of $$('.needs'))e.textContent='Free. Open this page on your Mac to install.';

/* ---- how many downloads: GitHub counts them, for every version. Automatic updates use another file ---- */
const total=n=>{if(!(n>0))return;for(const e of $$('.count'))e.textContent=n.toLocaleString();for(const e of $$('.unit'))e.textContent=n==1?'download':'downloads';for(const e of $$('.total'))e.hidden=false};
const saved=v=>{try{return v?localStorage.setItem('downloads',v):+localStorage.getItem('downloads')}catch{return 0}};
fetch('https://api.github.com/repos/ruturajbayad/battery-buddies/releases?per_page=100').then(r=>r.ok?r.json():Promise.reject()).then(rs=>{
  const n=rs.flatMap(r=>r.assets).filter(a=>a.name=='Battery.Buddies.dmg').reduce((s,a)=>s+a.download_count,0);if(n)saved(n);total(n)}).catch(()=>total(saved()));
}
