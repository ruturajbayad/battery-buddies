// The notch from the app, to play with on the page. The numbers are examples; the app reads real ones from the Mac.
{
const box=document.getElementById('desk'),Q=s=>box.querySelector(s),INK='#000',W='#f1eee8',D='#97938e',H='#3b393d',A='#e9a23b',still=matchMedia('(prefers-reduced-motion: reduce)').matches;
const clamp=(v,a=0,b=1)=>Math.min(b,Math.max(a,v)),lerp=(a,b,t)=>a+(b-a)*t;
let K=1,VW=1000,VH=700,C=500,small=false; // small: a phone, with a narrower panel and fewer buttons

/* ---- little drawing helpers (SVG strings) ---- */
const T=(s,x,y,z=17,o={})=>`<text x="${x}" y="${y}" font-size="${z}" font-weight="${o.w||500}" fill="${o.c||W}" text-anchor="${o.a||'start'}" letter-spacing="${o.l??-.012*z}">${s}</text>`;
const L=(x1,y1,x2,y2,c=W,w=2,e='')=>`<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" stroke="${c}" stroke-width="${w}" stroke-linecap="round" ${e}/>`;
const R=(x,y,w,h,r,f,e='')=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${f}" ${e}/>`;
const mc=document.createElement('canvas').getContext('2d'),wide=(s,z=16,w=600)=>{mc.font=`${w} ${z}px system-ui,-apple-system,sans-serif`;return mc.measureText(s).width*.988};
const btn=(a,s,x,y,main=true)=>{const w=wide(s)+36;return{w,s:`<g data-a="${a}" role="button" tabindex="0" aria-label="${s}">${R(x,y,w,38,19,main?W:'#29282b','class="f"')}${T(s,x+w/2,y+24.500,16,{a:'middle',w:600,c:main?INK:W})}</g>`}};
const walk=(x,y,k,c=W,f=INK)=>`<g transform="translate(${x-48*k} ${y-58*k}) scale(${k})" stroke="${c}" stroke-linecap="round" stroke-linejoin="round" fill="none"><path d="M15,31C4,27 3,14 9,5" stroke-width="6"/><path d="M22,33H58" stroke-width="20"/><path d="M19,38L14,54.500M27,40L31,54.500M55,40L50,54.500M62,38L68,54.500" stroke-width="7"/><path d="M61,25L61,6Q61,3 64,5L72,11Q77,9.500 83,11L91,5Q94,3 94,6V24C94,33 87,37 78,37C69,37 61,34 61,25Z" fill="${c}" stroke="none"/><path d="M72.500,21q2.500,-3 5,0M83.500,21q2.500,-3 5,0" stroke="${f}" stroke-width="2.300"/></g>`;
const shape=(w,h,r,f=11)=>`M${C-w/2-f},0Q${C-w/2},0 ${C-w/2},${f}V${h-r}C${C-w/2},${h-r*.32} ${C-w/2+r*.32},${h} ${C-w/2+r},${h}H${C+w/2-r}C${C+w/2-r*.32},${h} ${C+w/2},${h-r*.32} ${C+w/2},${h-r}V${f}Q${C+w/2},0 ${C+w/2+f},0Z`;

/* ---- what the Mac is doing. Sample data: the real app would read all of this from macOS ---- */
const fresh=()=>({lvl:68,chg:false,hog:true,saver:false,awake:false});
const S=fresh(),cfg={eyes:'pill',colour:W,right:'left',tail:true,by:'hover',move:'playful'};
const born=new Date(),h0=born.getHours(),meet={name:'Design review',a:0,b:0},now=()=>{const d=new Date();return h0+(d-new Date(born.getFullYear(),born.getMonth(),born.getDate(),h0))/36e5};
const mins=()=>S.lvl*((S.hog?2.6:3.3)*(S.saver?1.3:1)),runOut=()=>now()+mins()/60,full=()=>now()+(100-S.lvl)*.9/60;
const clock=h=>{const m=Math.round(h*60),k=Math.floor(m/60)%12||12;return k+':'+String(m%60).padStart(2,'0')},span=m=>{m=Math.round(m);return m<60?m+' min':Math.floor(m/60)+' h '+(m%60?m%60+' min':'')};
const about=m=>m<20?Math.max(1,Math.round(m)):Math.round(m/5)*5,aboutClock=h=>clock(Math.round(h*12)/12);
meet.b=runOut()+.42;meet.a=meet.b-1.75; // a meeting that is just too long for this battery
let focus=null,mode='idle',note=null,pin=0; // focus: {total,left} in seconds

/* ---- the views inside the notch, each drawn around the middle C ---- */
const SIZE={idle:()=>[310,50,18],alert:()=>[small?440:640,note?.btn?206:158,40],open:()=>[small?448:720,356,44],about:()=>[small?448:720,small?372:366,44],custom:()=>[720,400,44],drop:()=>[440,128,36]};
const ruler=(l,x,y,w)=>{let t='';for(let i=0;i<=12;i++)t+=L(x+i*w/12,y-7,x+i*w/12,y+7,i/12<=l?W:H,2);return t};
const VIEW={
 idle(){const x=C+142;let r='';if(focus){const s=Math.ceil(focus.left);r=T(Math.floor(s/60)+':'+String(s%60).padStart(2,'0'),x,31,17,{a:'end',w:600})}
  else if(cfg.right=='left')r=S.chg?T(S.lvl>=100?'Full':S.lvl+'%',x,31,17,{a:'end',w:600}):T(mins()<60?Math.round(mins())+' min':Math.floor(Math.round(mins())/60)+'h '+String(Math.round(mins())%60).padStart(2,'0'),x,31,17,{a:'end',w:600,c:S.lvl<=20?A:W});
  else if(cfg.right=='percent')r=T(Math.round(S.lvl)+'%',x,31,17,{a:'end',w:600,c:S.lvl<=20&&!S.chg?A:W});else if(cfg.right=='meter')r=ruler(S.lvl/100,C+88,25,53);return r},
 alert(){if(!note)return'';const x=C-(small?112:148);let t=T(note.t,x,98,small?19.5:22,{w:600})+T(note.s,x,126,small?16:17,{c:D});if(note.btn){const b=btn(note.act,note.btn,x,146);t+=b.s;if(note.no)t+=`<g data-a="close" role="button" tabindex="0" aria-label="Not now">${R(x+b.w+6,146,84,38,19,'#0000','class="f"')}${T('Not now',x+b.w+22,170.500,16,{c:D})}</g>`}return t},
 open(){const n=now(),s=Math.floor(n),half=small?194:302,x0=C-half,X=h=>x0+(h-s)*(half/3),y=218,end=runOut(),e=Math.min(end,s+6),ok=S.chg||end>=meet.b,late=Math.round((meet.b-end)*60);
  let t=T(S.chg?(S.lvl>=100?'Fully charged':'Full at '+clock(full())):'You’ll last until about '+aboutClock(end),C-half+88,small?93:96,small?23:30,{w:600})+T(S.chg?'Plugged in, '+Math.round(S.lvl)+'%':ok?'Long enough for your '+meet.name.toLowerCase():(end<=meet.a?'Out before your '+meet.name.toLowerCase()+' starts':'About '+span(about(late))+' short of your '+meet.name.toLowerCase()),C-half+88,small?118:125,small?16:17,{c:D});
  if(!S.chg){const z=small?23:30,ix=C-half+88+(small?18:24),iy=small?85:86;t+=`<g class="why" data-a="about" role="button" tabindex="0" aria-label="How this time is worked out"><circle cx="${ix}" cy="${iy}" r="18" fill="#0000"/><circle class="f" cx="${ix}" cy="${iy}" r="10.5" fill="#29282b"/><circle cx="${ix}" cy="${iy-4.6}" r="1.5" fill="${W}"/>`+L(ix,iy-.6,ix,iy+5,W,2.2)+'</g>'}if(!small)t+=T(Math.round(S.lvl)+'%',C+306,96,30,{a:'end',w:600,c:S.lvl<=20&&!S.chg?A:W});for(let h=0;h<=6;h++)t+=T((s+h)%12||12,X(s+h),y+34,15,{c:D,a:'middle'});
  const nx=X(n),ex=S.chg?X(s+6):X(e),a=X(meet.a),b=X(meet.b),cut=S.chg?b:clamp(X(end),a,b);t+=L(X(s),y,nx,y,H,4);if(ex<X(s+6)-10)t+=L(ex+9,y,X(s+6),y,'#4f4c51',4,'stroke-dasharray="0 10"');t+=L(nx,y,Math.max(nx,ex),y,W,4);
  t+=`<clipPath id="mt">${R(a,y-44,b-a,30,8,W)}</clipPath><g clip-path="url(#mt)">${R(a,y-44,b-a,30,0,'#29282b')}${cut<b?R(cut,y-44,b-cut,30,0,A):''}</g>`+T(meet.name,a+(small?9:13),y-24,small?14:15,{c:cut<a+(small?60:110)?INK:W})+walk(Math.max(nx,x0+22),y-1,.7);
  let x=C-half-4;const put=(a,s,m)=>{const b=btn(a,s,x,290,m);t+=b.s;x+=b.w+10};if(S.hog&&!S.chg)put('quit',focus&&!small?'Quit Chrome':'Quit Chrome, +'+Math.round(S.lvl*.7*(S.saver?1.3:1))+' min',true);put('saver',S.saver&&!small&&!focus?'Battery Saver on':'Battery Saver',S.saver);const tight=focus&&S.hog&&!S.chg;if(small){if(focus&&!S.hog)put('stop','Stop timer',false);return t}put('awake',tight?'Screen on':S.awake?'Screen stays on':'Keep screen on',S.awake);if(focus)put('stop','Stop timer',false);
  const u=C+287,v=309;t+=`<g data-a="custom" role="button" tabindex="0" aria-label="Customise"><title>Customise</title>${R(C+268,290,38,38,19,'#29282b','class="f"')}`+L(u-8,v-5,u+8,v-5)+L(u-8,v+5,u+8,v+5)+`<circle cx="${u+3}" cy="${v-5}" r="3.4" fill="#29282b" stroke="${W}" stroke-width="2"/><circle cx="${u-3}" cy="${v+5}" r="3.4" fill="#29282b" stroke="${W}" stroke-width="2"/></g>`;return t},
 about(){const half=small?194:302;let y=small?152:166,t=T('How long you’ll last',C-half+88,small?100:106,small?21:26,{w:600});['You’re using about 9% an hour, measured over about the last 40 minutes.','The time comes from how much charge your battery really lost over about the last hour, and from how you usually use this Mac.','It’s an estimate, so it can be wrong. A video call, a game or a brighter screen uses more, and the time drops. macOS may show a different time.'].forEach((s,i)=>{let l='';for(const w of[...s.split(' '),0]){if(!w||wide(l+' '+w,small?16:17,500)>half*2){t+=T(l,C-half-4,y,small?16:17,{c:i?D:W});y+=small?22:25;l=w||''}else l+=(l?' ':'')+w}y+=small?8:11});return t+btn('back','Done',C+half+4-wide('Done')-36,small?74:76).s},
 custom(){let t=T('Make it yours',C-214,96,26,{w:600}),y=142;const row=(name,k,list)=>{t+=T(name,C-306,y+20,16,{c:D});let x=C-150;for(const[v,s]of list){const on=cfg[k]===v,w=Array.isArray(s)?58:wide(s,15.500,on?600:500)+30;t+=`<g data-a="set" data-k="${k}" data-v="${v}" role="button" tabindex="0" aria-pressed="${on}" aria-label="${name}: ${Array.isArray(s)?s[1]:s}">${R(x,y-3,w,36,18,on&&!Array.isArray(s)?W:on?'#3b393e':'#1d1c1f','class="f"')}${Array.isArray(s)?s[0](x+w/2,y+15):T(s,x+w/2,y+20.500,15.500,{a:'middle',w:on?600:500,c:on?INK:W})}</g>`;x+=w+8}y+=46};
  const eye=k=>(x,y)=>still1(k,x,y,.5,cfg.colour),dot=c=>(x,y)=>`<circle cx="${x}" cy="${y}" r="9" fill="${c}"/>`;
  row('Eyes','eyes',[['pill',[eye('pill'),'Tall']],['round',[eye('round'),'Round']],['cat',[eye('cat'),'Cat']],['square',[eye('square'),'Square']],['dash',[eye('dash'),'Wide']]]);
  row('Colour','colour',[[W,[dot(W),'White']],['#b9c7b0',[dot('#b9c7b0'),'Sage']],['#aebfd0',[dot('#aebfd0'),'Mist']],['#d8b4a6',[dot('#d8b4a6'),'Clay']]]);
  row('On the right','right',[['left','Time left'],['percent','Percent'],['meter','Meter'],['none','Nothing']]);row('Tail','tail',[[true,'Hanging'],[false,'Hidden']]);row('Opens when you','by',[['hover','Hover'],['click','Click']]);
  return t+btn('back','Done',C+306-wide('Done')-36,66).s},
 drop(){return T('Drop it in',C-46,86,22,{w:600})+T('I’ll hold on to it.',C-46,110,16,{c:D})}
};
const draw=v=>{Q('#'+v).innerHTML=VIEW[v]();const i=Q('#'+v+' .why');if(i)i.setAttribute('transform',`translate(${Q('#'+v+' text').getComputedTextLength()} 0)`)},drawAll=()=>Object.keys(VIEW).forEach(draw);

/* ---- springs ---- */
const sp=(v,k=260,d=25)=>({v,t:v,s:0,k,d}),run=(o,dt)=>{if(still){o.v=o.t;return}o.s+=((o.t-o.v)*o.k-o.s*o.d)*dt;o.v+=o.s*dt};
const N={w:sp(310,300,27),h:sp(50,300,27),r:sp(18,300,34)},E={x:sp(-122,240,25),y:sp(25,240,25),k:sp(.56,240,27),lx:sp(0,170,20),ly:sp(0,170,20),h:sp(1,300,24),tilt:sp(0,200,22)};
function go(m){if(m==mode)return;mode=m;for(const v in VIEW)Q('#'+v).classList.toggle('on',v==m);draw(m);place()}
function place(){const[w,h,r]=SIZE[mode]();N.w.t=w;N.h.t=h;N.r.t=r;const p={idle:[-122,25,.56],alert:[small?-168:-232,mode=='alert'&&note?.btn?118:106,1.4],open:[small?-162:-278,98,small?1:1.15],about:[small?-162:-278,small?94:98,small?1:1.15],custom:[-278,88,1.15],drop:[-124,86,1.3]}[mode];[E.x.t,E.y.t,E.k.t]=p}
let noteEnd=0;function say(n,ms=7000){note=n;noteEnd=performance.now()+ms;if(mode=='alert'){draw('alert');place();blink()}else go('alert')}
const NOTES={plug:()=>({t:'Charging',s:S.lvl>=100?'Already full':'Full at '+clock(full()),m:'happy'}),unplug:()=>({t:'The charger came out',s:Math.round(S.lvl)+'% left, enough until about '+aboutClock(runOut()),m:'wide'}),
 low:()=>({t:Math.round(S.lvl)+'% left',s:'About '+span(about(mins()))+(S.saver?'. Plug in when you can.':'. Battery Saver adds '+Math.max(1,Math.round(mins()*.3))+'.'),btn:S.saver?'':'Turn on Battery Saver',act:'saverNote',no:1,m:'half'}),
 hog:()=>({t:'Chrome is draining your battery',s:'Quit it and you get '+Math.round(S.lvl*.7)+' minutes back.',btn:'Quit Chrome',act:'quit',no:1,m:'side'}),
 meet:()=>({t:meet.name+' in 5 minutes',s:S.chg||mins()>125?'Your battery will last the whole call.':'You need about '+span(about(125-mins()))+' more battery for this.',btn:'Join',act:'join',no:1,m:'wide'}),
 done:()=>({t:'That’s '+(focus?Math.round(focus.total/60):25)+' minutes',s:'Look at something far away for a bit.',btn:'Take five',act:'rest',no:1,m:'happy'})};

/* ---- eyes ---- */
const EYE={pill:[14,30,7],round:[23,23,11.5],cat:[25,27,12.5],square:[19,22,4.5],dash:[23,11,5.5]},GAP={pill:17,round:18,cat:19,square:17,dash:18};
const still1=(k,x,y,s,c)=>{const[w,h,r]=EYE[k];return[-1,1].map(i=>R(x+i*GAP[k]*s-w*s/2,y-h*s/2,w*s,h*s,r*s,c)+(k=='cat'?R(x+i*GAP[k]*s-2.2*s,y-8*s,4.4*s,16*s,2.2*s,INK):'')).join('')};
let shut=0,shutAt=0,nextBlink=2,mood='open',shown='open',glad=0,stir=performance.now();const blink=()=>{shutAt=performance.now()};
function feel(t){if(mode=='alert'&&note)return note.m;if(mode=='drop'||pull)return'wide';if(t<glad)return'happy';if(S.lvl<=20&&!S.chg)return'half';if(mode=='idle'&&t-stir>25000)return'sleep';if(focus)return'focus';return'open'}
function eyes(t){const want=feel(t);if(want!=mood){mood=want;blink()}if(shut>.8||still)shown=mood;
 const k=E.k.v,x=C+E.x.v+E.lx.v*k,y=E.y.v+E.ly.v*k,[w,h,r]=EYE[cfg.eyes],g=GAP[cfg.eyes],c=S.lvl<=20&&!S.chg&&mood=='half'?A:cfg.colour,f={open:1,side:1,wide:1.18,half:.5,focus:.66}[shown]||1,tilt=shown=='focus'?-9:0;
 Q('#eyes').innerHTML=[-1,1].map(s=>{const X=x+s*g*k;if(shown=='happy'&&shut<.5)return`<path d="M${X-9*k},${y+5*k}Q${X},${y-11*k} ${X+9*k},${y+5*k}" fill="none" stroke="${c}" stroke-width="${5.4*k}" stroke-linecap="round"/>`;
  if(shown=='sleep')return L(X-7*k,y+5*k,X+7*k,y+5*k,c,4.6*k);const hh=Math.max(4,h*f*(1-shut)),yy=y+(shown=='half'?6*k:0);return`<g transform="rotate(${s*tilt} ${X} ${yy})">${R(X-w*k/2,yy-hh*k/2,w*k,hh*k,Math.min(r,hh/2)*k,c)}${cfg.eyes=='cat'&&hh>9?R(X-2.2*k+E.lx.v*k*.45,yy-hh*.3*k,(shown=='wide'?8:4.4)*k,hh*.6*k,2.2*k,INK):''}</g>`}).join('')}

/* ---- the tail: a rope of 13 points. Pull it and every 5 minutes is one notch on the ruler ---- */
const M=13,rope=[...Array(M)].map((_,i)=>({x:0,y:40+i*3,a:0,b:40+i*3})),REST=44,STEP=20;let pull=null,len=REST,wag=0;
const rootX=()=>C+104,tailLen=()=>!cfg.tail||mode!='idle'?0:focus?REST+focus.left/60*2.4:REST;
function tail(dt,t){len=lerp(len,pull?len:tailLen(),1-Math.exp(-dt*9));const ry=N.h.v-14,seg=Math.max(.6,(len+14)/(M-1)),n=Math.max(1,Math.round(dt/.008));
 for(let q=0;q<n;q++){const d=dt/n;for(let i=1;i<M;i++){const p=rope[i],u=i/(M-1),vx=(p.x-p.a)*.985,vy=(p.y-p.b)*.985,sway=cfg.move=='playful'?Math.sin(t*.0014+u*1.5)*150+(wag>0?Math.sin(t*.022)*1500*wag:0):0,curl=u>.65&&!pull?(u-.65)*2600:0;p.a=p.x;p.b=p.y;p.x+=vx+(sway*u+curl)*d*d;p.y+=vy+(1500-curl*.5)*d*d}
  for(let z=0;z<14;z++){rope[0].x=rootX();rope[0].y=ry;if(pull){rope[M-1].x=pull.x;rope[M-1].y=pull.y}for(let i=1;i<M;i++){const a=rope[i-1],b=rope[i],dx=b.x-a.x,dy=b.y-a.y,l=Math.hypot(dx,dy)||1,e=(l-seg)/l,fa=i==1?0:.5,fb=i==1?1:.5;a.x+=dx*e*fa;a.y+=dy*e*fa;b.x-=dx*e*fb;b.y-=dy*e*fb}}}
 wag=Math.max(0,wag-dt*.9);let d=`M${rope[0].x},${rope[0].y}`;for(let i=1;i<M-1;i++)d+=`Q${rope[i].x},${rope[i].y} ${(rope[i].x+rope[i+1].x)/2},${(rope[i].y+rope[i+1].y)/2}`;d+=`L${rope[M-1].x},${rope[M-1].y}`;for(const e of document.querySelectorAll('#tail path'))e.setAttribute('d',d);Q('#tail').style.display=len<6?'none':''}
const pulled=()=>pull?clamp(Math.round((len-REST-6)/STEP),0,12)*5:0;let ruled=-1;
function rule(){const m=pull?pulled():-1;if(m==ruled)return;ruled=m;if(!pull){Q('#rule').innerHTML='';return}const x=rootX()+(small?-62:74),y=v=>N.h.t+REST+6+v/5*STEP,s=String(m),w=wide(s,40,300)+78,bx=small?x-34-w:x+34;let t=R(x-22,y(0)-22,44,y(60)-y(0)+44,22,INK);for(let i=0;i<=60;i+=5){const h=i==m?13:i%15?6:10;t+=L(x-h,y(i),x+h,y(i),i<=m?W:'#6b676c',i==m?3.4:1.8)}
 Q('#rule').innerHTML=t+(m?R(bx,y(m)-29,w,58,20,INK)+T(s,bx+17,y(m)+14,40,{w:300,l:-1})+T('min',bx+w-17,y(m)+13,17,{a:'end',c:D}):'')}

/* ---- files: sheets of paper on the desk, or tucked up under the notch ---- */
const line=(x,y,w)=>R(x,y,w,5,2.5,'#d3cfc9'),PAPER={pdf:[132,172,[-150,-136,-122,-108,-94].map((y,i)=>line(-50,y,[74,92,84,96,48][i])).join('')],img:[140,160,`<rect x="-58" y="-148" width="116" height="112" rx="2" fill="url(#ph)"/><path d="M-58,-58L-24,-94L4,-68L26,-88L58,-56V-38a2,2 0 0 1 -2,2H-56a2,2 0 0 1 -2,-2Z" fill="#55524f"/><circle cx="30" cy="-122" r="9" fill="#f4f1eb"/>`],sheet:[136,172,R(-52,-152,52,5,2.5,'#77737a')+[0,1,2,3,4].map(i=>[0,1,2].map(j=>R(-52+j*36,-134+i*20,32,15,2,i==1&&j==2?'#8b8781':'#e9e6e0')).join('')).join('')]};
let files=[],held=null,peek=false,peekAt=0,settled=true; // settled: the pointer has left since the last drop, so it may open things again
 const newFiles=()=>[['Contract.pdf','pdf',-3],['Lake.jpg','img',2],['Budget.xlsx','sheet',-1.5]].map(([name,kind,r],i)=>({name,kind,r,i,where:'desk',px:0,py:0,x:sp(0,230,24),y:sp(0,230,24),q:sp(r,200,18),k:sp(.62,260,24)}));
function layFiles(){const g=Q('#files');g.innerHTML='';for(const f of files){const[w,h,b]=PAPER[f.kind],e=document.createElementNS('http://www.w3.org/2000/svg','g');e.setAttribute('class','file');e.innerHTML=`<rect x="${-w/2}" y="${-h}" width="${w}" height="${h}" rx="6" fill="#fdfcfa" filter="url(#pp)"/>${b}${T(f.name,-w/2+14,-13,17,{c:'#2f2c31'})}`;f.el=e;g.append(e);e.onpointerdown=ev=>grab(ev,f)}home(true)}
function home(jump){for(const f of files)if(!f.px){f.px=(.5+(f.i-1)*(small?.29:.15)-(small?0:.2))*VW;f.py=VH-(small?26:44)}if(jump)for(const f of files){f.x.v=f.x.t=f.px;f.y.v=f.y.t=f.py}}
const kept=()=>files.filter(f=>f.where=='notch');
function fileGoals(){const k=kept(),reveal=peek&&mode=='idle';k.forEach((f,i)=>{if(f==held)return;const n=k.length;f.x.t=C-52+(i-(n-1)/2)*(reveal?96:62);f.y.t=50+(reveal?122:22)+(i%2)*5;f.q.t=reveal?[-3,2,-1][i%3]:[-2,1.5,-1][i%3];f.k.t=reveal?.66:.44});for(const f of files)if(f.where=='desk'&&f!=held){f.x.t=f.px;f.y.t=f.py;f.q.t=f.r;f.k.t=.62}}
const near=()=>held&&mouse.y<N.h.t+96&&Math.abs(mouse.x-C)<290&&held.armed;
function grab(e,f){e.preventDefault();f.el.parentNode.append(f.el);f.el.setPointerCapture(e.pointerId);held=f;const was=f.where,from={x:mouse.x,y:mouse.y};f.armed=was=='desk';f.dx=f.x.v-mouse.x;f.dy=f.y.v-mouse.y;box.classList.add('holding');f.where='desk';
 f.el.onpointermove=()=>{f.x.t=mouse.x+f.dx;f.y.t=mouse.y+f.dy;f.k.t=.7;f.q.t=clamp(f.x.s*.012,-14,14);if(mouse.y>N.h.t+120)f.armed=true;if(near()){if(mode!='drop')go('drop')}else if(mode=='drop')go('idle')};
 f.el.onpointerup=f.el.onpointercancel=()=>{f.el.onpointermove=null;box.classList.remove('holding');if(was=='notch'&&Math.hypot(mouse.x-from.x,mouse.y-from.y)<6)f.where='notch';else if(near()){f.where='notch';settled=false;glad=performance.now()+1500;pin=performance.now()+700}else{f.px=clamp(f.x.t,60,VW-60);f.py=clamp(f.y.t,190,VH-30)}held=null;if(mode=='drop')go('idle')}}

/* ---- pointer ---- */
const mouse={x:-999,y:-999};let inSince=0,outSince=0;
const over=(m=0)=>Math.abs(mouse.x-C)<N.w.v/2+m&&mouse.y<N.h.v+m&&mouse.y>=0;
const at=e=>{const b=box.getBoundingClientRect();mouse.x=(e.clientX-b.left-box.clientLeft)/K;mouse.y=(e.clientY-b.top-box.clientTop)/K};
addEventListener('pointermove',e=>{if(e.pointerType=='touch'&&!held&&!pull)return;at(e);if(mode=='idle'||over(40)||performance.now()-stir>5000)stir=performance.now()},true);addEventListener('pointerdown',e=>{at(e);stir=performance.now()},true);document.documentElement.addEventListener('pointerleave',()=>{if(!held&&!pull)mouse.x=mouse.y=-999});
Q('#tail').onpointerdown=e=>{e.preventDefault();const el=Q('#tail'),start={x:mouse.x,y:mouse.y};el.setPointerCapture(e.pointerId);box.classList.add('holding');const to=()=>{const ry=N.h.t-14,dx=mouse.x-rootX(),dy=Math.max(30,mouse.y-ry),l=Math.hypot(dx,dy)||1,m=clamp(l,REST+14,REST+STEP*12+24);len=m-14;pull={x:rootX()+dx/l*m,y:ry+dy/l*m}};to();
 el.onpointermove=to;el.onpointerup=el.onpointercancel=ev=>{const m=ev.type=='pointercancel'?0:pulled(),moved=Math.hypot(mouse.x-start.x,mouse.y-start.y);pull=null;el.onpointermove=el.onpointerup=null;box.classList.remove('holding');if(m){focus={total:m*60,left:m*60};glad=performance.now()+900;0}else if(moved<6){wag=1;glad=performance.now()+1200}else if(focus)focus=null;draw('idle')}};
const ACT={close(){note=null;go('idle');pin=performance.now()+500},quit(){const g=Math.round(S.lvl*.7);S.hog=false;if(mode=='open'){glad=performance.now()+1400;draw('open')}else say({t:'Chrome is closed',s:'You’re good until about '+aboutClock(runOut())+'.',m:'happy'},3200)},saver(){S.saver=!S.saver;draw('open')},saverNote(){S.saver=true;say({t:'Battery Saver is on',s:'That gets you to about '+aboutClock(runOut())+'.',m:'happy'},3200)},stop(){focus=null;draw('open')},awake(){S.awake=!S.awake;draw('open')},about(){go('about')},custom(){go('custom')},back(){go('open')},join(){say({t:'Opening your call',s:'Good luck.',m:'happy'},2400)},rest(){focus={total:300,left:300};note=null;go('idle');pin=performance.now()+500},
 set(e){const{k,v}=e.dataset;cfg[k]=v=='true'?true:v=='false'?false:v;blink();const f=`[data-k="${k}"][data-v="${v}"]`,had=document.activeElement==e;draw('custom');if(had)Q(f)?.focus()}};
const act=e=>{const b=e.target.closest?.('[data-a]');if(b){ACT[b.dataset.a](b);return true}};
Q('#s').addEventListener('click',e=>{if(act(e))return;if(mode=='idle'&&over())go('open');else if(mode!='idle'&&cfg.by=='click'&&!over())go('idle')});
box.addEventListener('keydown',e=>{if(e.key=='Escape')note=null,go('idle'),pin=performance.now()+600;if((e.key=='Enter'||e.key==' ')&&act(e))e.preventDefault()});
function hover(t){if(held||pull||t<pin)return;if(!settled){if(mouse.y<N.h.v+60&&Math.abs(mouse.x-C)<N.w.v/2+60)return;settled=true}if(mode=='idle'){if(over()&&cfg.by=='hover'){inSince||=t;if(t-inSince>110){go('open')}}else inSince=0;const k=kept().length,by=!!k&&!over()&&Math.abs(mouse.x-C+52)<k*52+26&&mouse.y>=N.h.v&&mouse.y<N.h.v+(peek?140:42);if(!by)peekAt=0,peek=false;else{peekAt||=t;if(t-peekAt>260)peek=true}}
 else{inSince=0;peekAt=0;peek=false;if(mode=='alert'){if(over())noteEnd=Math.max(noteEnd,t+1500);else if(t>noteEnd){note=null;go('idle')}}else if(over(18)||Q('#'+mode+' :focus-visible'))outSince=t;else if(cfg.by=='hover'&&t-outSince>380)go('idle')}}

/* ---- the buttons under the screen: each plays one trick, for people who don't find it (or have no mouse) ---- */
let show=null,turn=0;const home2=()=>{note=null;if(mode!='idle')go('idle')};
function play(t){if(!show)return;const q=(t-show.t)/1000;
 if(show.k=='timer'){const u=clamp(q/1.3),e=u*u*(3-2*u),l=lerp(REST,REST+6+STEP*5,e),ry=N.h.v-14;len=l;pull={x:rootX()+26*e,y:ry+l+14};if(q>2){pull=null;show=null;focus={total:1500,left:1500};glad=t+900;draw('idle')}}
 else if(show.k=='file'){const f=show.f;f.x.t=C-52;f.y.t=lerp(f.py,150,clamp(q/.7));f.k.t=.7;if(q>.35&&mode!='drop')go('drop');if(q>1.15){f.where='notch';held=null;show=null;go('idle');glad=t+1500;pin=t+700}}}
const TRICK={last(){home2();go('open');pin=performance.now()+6000},timer(){home2();focus=null;show={k:'timer',t:performance.now()}},
 file(){home2();let f=files.find(f=>f.where=='desk');if(!f){for(const g of files){g.where='desk';g.px=0}home();return}held=f;f.armed=true;show={k:'file',f,t:performance.now()}},
 warn(){const k=['low','hog','meet'][turn++%3];S.chg=false;S.saver=false;S.hog=true;S.lvl=k=='low'?12:68;pin=0;say(NOTES[k](),7000)}};
document.querySelector('.tricks').onclick=e=>{const b=e.target.closest('button');if(!b||held||pull)return;if(b.dataset.t!='warn'&&S.lvl<20)S.lvl=68;mouse.x=mouse.y=-999;stir=performance.now();TRICK[b.dataset.t]()};

/* ---- every frame ---- */
let last=performance.now(),sec=0,glance={x:0,y:0,at:0},lastPath='';
let seen=false,ticking=false;function frame(t){ticking=seen;if(!seen)return;requestAnimationFrame(frame);const dt=Math.min(.033,(t-last)/1000);last=t;play(t);hover(t);
 if(focus){focus.left-=dt;if(focus.left<=0){focus.left=0;const n=NOTES.done();focus=null;say(n,12000)}}
 if(t-sec>1000){sec=t;if(mode=='idle'||mode=='open')draw(mode=='open'&&Q('#open :focus-visible')?'idle':mode);bar()}
 let gx=0,gy=0;const ex=C+E.x.v,ey=E.y.v;if(mode=='alert'&&note){gx=5;gy=note.btn&&t%5200>2600?3:0}else if(mouse.x>-900&&t-stir<4000){const dx=mouse.x-ex,dy=mouse.y-ey,l=Math.hypot(dx,dy)||1,m=Math.min(1,l/70);gx=dx/l*7*m;gy=dy/l*6*m}else if(cfg.move=='playful'){if(t>glance.at)glance={x:[0,-6,6,0,4][Math.random()*5|0],y:[0,0,3][Math.random()*3|0],at:t+1500+Math.random()*3500};gx=glance.x;gy=glance.y}
 E.lx.t=gx;E.ly.t=gy;if(t/1000>nextBlink){blink();nextBlink=t/1000+2.4+Math.random()*4}const b=(t-shutAt)/170;shut=b<1?Math.sin(b*Math.PI):0;if(b>.3&&b<.8)shown=mood;
 fileGoals();for(let q=0;q<2;q++){for(const o of[...Object.values(N),...Object.values(E)])run(o,dt/2);for(const f of files)for(const o of[f.x,f.y,f.q,f.k])run(o,dt/2)}
 const d=shape(N.w.v,Math.max(40,N.h.v),clamp(N.r.v,8,60));if(d!=lastPath){lastPath=d;Q('#n').setAttribute('d',d);Q('#cp path').setAttribute('d',d);Q('#n').setAttribute('filter',N.h.v>62?'url(#sh)':'')}
 eyes(t);tail(dt,t);rule();for(const f of files){f.el.setAttribute('transform',`translate(${f.x.v} ${f.y.v}) rotate(${f.q.v}) scale(${f.k.v})`);}}

/* ---- the desktop and the test controls ---- */
function bar(){Q('#bar').innerHTML=small?'':T('Finder',26,31,17,{c:'#15131c',w:650})+T('File',98,31,17,{c:'#15131c'})+T(new Date().toLocaleTimeString([],{hour:'numeric',minute:'2-digit'}),VW-26,31,17,{c:'#15131c',a:'end'})}
// the wallpaper: orange, with dots in the page's own colour that grow until the picture has become the page
function wall(){const c=Q('#w'),r=Math.min(2,devicePixelRatio||1),w=box.clientWidth,h=box.clientHeight,p=clamp(w/70,8,14);c.width=w*r;c.height=h*r;const x=c.getContext('2d');x.scale(r,r);x.fillStyle='#ff6a13';x.fillRect(0,0,w,h);x.fillStyle=getComputedStyle(document.body).backgroundColor;x.beginPath();
 for(let j=0;j*p<h+p;j++)for(let i=-1;i*p<w+p;i++){const X=(i+(j&1)*.5)*p,Y=j*p,u=X/w,hill=.8+Math.sin(u*3.1+.5)*-.14+Math.sin(u*7+1)*.03,s=clamp((Y/h-hill+.3)/.4);if(s<.04)continue;const a=p*.74*Math.sqrt(s);x.moveTo(X+a,Y);x.arc(X,Y,a,0,7)}x.fill()}
let fitted='';function fit(){const now=box.clientWidth+'x'+box.clientHeight;if(!box.clientWidth||now==fitted)return;fitted=now;const o=C,w=box.clientWidth;small=w<640;K=small?w/480:clamp(w/1000,.6,1.15);VW=w/K;VH=box.clientHeight/K;const mini=Q('#mini').style;mini.width=(small?62:Math.max(56,80*K))+'px';mini.right=(small?0:84*K)+'px';C=VW/2;Q('#s').setAttribute('viewBox',`0 0 ${VW} ${VH}`);for(const p of rope){p.x+=C-o;p.a+=C-o}for(const f of files)f.px=0;home(true);wall();bar();drawAll();place();fileGoals();for(const f of files)if(f!=held)for(const o of[f.x,f.y,f.q,f.k]){o.v=o.t;o.s=0}}
files=newFiles();fit();layFiles();new ResizeObserver(fit).observe(box);new MutationObserver(wall).observe(document.documentElement,{attributeFilter:['data-theme']});Q('#idle').classList.add('on');for(const p of rope)p.x=p.a=rootX();new IntersectionObserver(([e])=>{seen=e.isIntersecting;if(seen&&!ticking){ticking=true;last=performance.now();requestAnimationFrame(frame)}},{rootMargin:'40px'}).observe(box);
window.NOTCH=S; // the character in the menu bar shows the same battery
}
