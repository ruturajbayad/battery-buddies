const W=90,H=66;let BAR=false;const B={x:24,y:20,w:38,h:18},TAU=Math.PI*2,{sin,cos,PI,abs,min,max,floor,hypot,atan2,round,sqrt}=Math;
// PU: screen pixels per unit. Moving pixel art snaps to those, so it glides instead of jumping a whole square
let PU=8;const sn=v=>round(v*PU)/PU,q8=v=>PU==8?round(v*8)/8:v;
let G={lvl:68,chg:false,dark:false},mouse={x:0,y:0};
const lerp=(a,b,k)=>a+(b-a)*k,clamp=(v,a=0,b=1)=>max(a,min(b,v)),ease=k=>k*k*(3-2*k);
// short bump once per period: ear twitches, blinks, tail flicks
const pulse=(t,per,dur,off=0)=>{const k=((t+off)%per)/dur;return k<1?sin(k*PI):0};
let c;
function el(x,y,rx,ry,f,r=0){c.beginPath();c.ellipse(x,y,max(.01,rx),max(.01,ry),r,0,TAU);c.fillStyle=f;c.fill()}
function rr(x,y,w,h,r,f){c.beginPath();c.roundRect(x,y,max(0,w),h,r);if(f){c.fillStyle=f;c.fill()}}
function ln(pts,w,col){c.beginPath();c.moveTo(pts[0],pts[1]);
 if(pts.length==4)c.lineTo(pts[2],pts[3]);else if(pts.length==6)c.quadraticCurveTo(...pts.slice(2));else c.bezierCurveTo(...pts.slice(2));
 c.lineWidth=w;c.lineCap='round';c.lineJoin='round';c.strokeStyle=col;c.stroke()}
function pg(p,f){c.beginPath();for(let i=0;i<p.length;i+=2)c.lineTo(p[i],p[i+1]);c.closePath();c.fillStyle=f;c.fill();c.strokeStyle=f;c.lineWidth=.7;c.lineJoin='round';c.stroke()}
function rg(x,y,r,a,b){const g=c.createRadialGradient(x-r*.35,y-r*.45,r*.1,x,y,r*1.15);g.addColorStop(0,a);g.addColorStop(1,b);return g}
function at(x,y,r,s,f){c.save();c.translate(x,y);c.rotate(r);c.scale(s,s);f();c.restore()}
function bolt(x,y,s,f){pg([1,-4,-2.6,.6,-.3,.6,-1,4,2.6,-.8,.3,-.8].map((v,i)=>i%2?y+v*s:x+v*s),f)}
const inkc=()=>G.dark?'#f4f2fb':'#24222e';
const fillc=(S,a)=>S.low>.5?'#ff5d55':S.chg>.5?'#3ccf74':a;
function battery(S,a,{text=true,fill=true}={}){
 const k=inkc();c.globalAlpha=.85;rr(B.x+B.w+1.4,B.y+5.8,2.2,6.4,1.1,k);c.globalAlpha=1;
 rr(B.x,B.y,B.w,B.h,5.4,G.dark?'#1b1a24':'#fff');c.strokeStyle=k;c.lineWidth=1.3;c.stroke();
 if(fill){const w=(B.w-4)*S.lvl/100,g=c.createLinearGradient(0,B.y,0,B.y+B.h),f=fillc(S,a);c.save();rr(B.x+2,B.y+2,B.w-4,B.h-4,3.6);c.clip();
  g.addColorStop(0,f);g.addColorStop(1,f+'c8');c.fillStyle=g;c.fillRect(B.x+2,B.y,w,B.h);
  c.globalAlpha=.3;rr(B.x+3.4,B.y+3.2,max(0,w-3),2,1,'#fff');
  if(S.chg>.05){const s=(S.t*22)%60-10;c.globalAlpha=.35*S.chg;c.fillStyle='#fff';c.beginPath();c.moveTo(B.x+s,B.y);c.lineTo(B.x+s+6,B.y);c.lineTo(B.x+s,B.y+B.h);c.lineTo(B.x+s-6,B.y+B.h);c.save();c.clip();c.fillRect(B.x,B.y,w+2,B.h);c.restore()}
  c.restore()}
 if(text)label(S,B.x+B.w/2)}
function label(S,x,col,plain){const z=BAR?plain?1.12:1.42:1;c.font=`800 ${9*z} ui-rounded,-apple-system,system-ui`.replace(' ui','px ui');c.textAlign='center';c.textBaseline='middle';const s=round(S.lvl)+'';if(BAR&&!plain&&S.chg>.05)x-=3*S.chg;
 c.lineWidth=2;c.lineJoin='round';c.strokeStyle=G.dark?'#1b1a24b0':'#ffffffc0';if(!col)c.strokeText(s,x,B.y+B.h/2+.5);c.fillStyle=col||inkc();c.fillText(s,x,B.y+B.h/2+.5);
 if(S.chg>.05&&!plain)at(x+(s.length*2.9*z+4),B.y+B.h/2,0,.8*S.chg,()=>bolt(0,0,1,'#ffb300'))}
function eye(x,y,r,t,o={}){const bl=1-pulse(t,o.per||4.1,.18,o.off||0);el(x,y,r,r*max(.12,bl),o.c||'#1d1b26');if(bl>.6)el(x+r*.3,y-r*.35,r*.36,r*.36,'#fff')}
const shut=(x,y,w,col,up)=>ln([x-w,y,x,y+(up?-w:w)*1.2,x+w,y],.75,col);

/* ---------- PLUSH ---------- */
function nap(S){const t=S.t,w=max(S.chg,S.low),br=sin(t*(1.5+w))*.5,top=B.y-.3;
 battery(S,'#ffb35c');
 const f1='#fff8ec',f2='#ecd6bb',or='#f2a14e',dk='#4a4250';
 el(43,top+.4,15,1.3,'#0002');
 // body, a breathing loaf
 el(45,top-5-br*.5,12,6+br,rg(45,top-6,12,f1,f2));
 c.save();c.beginPath();c.ellipse(45,top-5-br*.5,12,6+br,0,0,TAU);c.clip();el(51,top-10,7,5,or,.3);el(42,top-11.5,4.5,3.4,dk,-.2);c.restore();
 // tail: wraps while asleep, drapes and flicks when awake
 const fl=pulse(t,5.3,1.1)*5+sin(t*(1.1+w*2.5))*(1+w*2),tx=lerp(59,64,w)+fl*.4,ty=lerp(B.y+9,B.y+13,w)-abs(fl)*.5;
 ln([55,top-3,64,top-4,61,B.y+4,tx,ty],3.4,or);el(tx,ty,1.8,1.8,dk);
 // head
 const hx=33+S.low*-1,hy=top-4.6-w*5.2-br*.35,tilt=-.16*(1-w)+sin(t*1.3)*.07*w;
 at(hx,hy,tilt,1,()=>{const tw=pulse(t,3.7,.35)*.5,ba=S.low*.5;
  for(const s of[-1,1])at(s*4.1,-4,s*(.2+ba)+(s>0?tw:0),1,()=>{pg([-1.9,.8,s*.5,-4,1.9,.8],s>0?or:dk);pg([-.8,.4,s*.3,-2.2,.8,.4],'#ffb9b4')});
  el(0,0,6.9,5.8,rg(0,0,7,'#fff','#f1dfc8'));
  c.save();c.beginPath();c.ellipse(0,0,6.9,5.8,0,0,TAU);c.clip();el(4.8,-4.4,4,3.3,or);el(-5.2,-4.5,3.5,2.9,dk);c.restore();
  if(w<.35){shut(-2.8,.5,1.35,'#3a3340');shut(2.8,.5,1.35,'#3a3340')}else if(S.chg>.5){shut(-2.8,.9,1.5,'#3a3340',1);shut(2.8,.9,1.5,'#3a3340',1)}
  else{eye(-2.8,.3,1.7,t);eye(2.8,.3,1.7,t);ln([-4.2,-2.4,-2.2,-3],.5,'#3a3340');ln([4.2,-2.4,2.2,-3],.5,'#3a3340')}
  el(-4.6,2.4,1.4,.85,'#ff9d9da0');el(4.6,2.4,1.4,.85,'#ff9d9da0');el(0,1.6,.6,.45,'#e4707e');
  ln([-1.1,2.3,-.5,3,0,2.1],.5,'#5b4a55');ln([1.1,2.3,.5,3,0,2.1],.5,'#5b4a55')});
 for(const x of[30.5,36.5])el(x,top+.1-(x>32?abs(sin(t*3))*S.chg*1.2:0),2.2,1.5,'#fff');
 for(let i=0;i<3;i++){const k=(t*.28+i/3)%1,a=sin(k*PI);c.globalAlpha=a*(1-w);c.font=`800 ${3+k*3}px ui-rounded,system-ui`;c.textAlign='center';c.fillStyle=inkc();c.fillText('z',27-k*8+sin(k*6)*1.5,top-9-k*8);
  c.globalAlpha=a*S.chg;at(26-i*1.5+sin(k*5+i)*3,top-10-k*8,0,.35+.2*k,()=>{el(-1.5,0,2,2,'#ff6f91');el(1.5,0,2,2,'#ff6f91');pg([-3,1,3,1,0,4.6],'#ff6f91')});c.globalAlpha=1}}

function jelly(S){const t=S.t;battery(S,'',{text:false,fill:false});
 const ix=B.x+2,iy=B.y+2,iw=B.w-4,ih=B.h-4,sz=max(8.5,iw*S.lvl/100),hop=S.chg*abs(sin(t*4)),sq=sin(t*2.1)*.5+S.low*sin(t*30)*.18,x2=ix+sz+sq*.7,col=S.low>.5?['#ff9a8f','#f2473f']:S.chg>.5?['#a6f7bd','#25b661']:['#8df0ec','#14a7b8'];
 const h=lerp(ih,9,S.low),y0=iy+ih-h;c.save();rr(ix,iy,iw,ih,3.6);c.clip();
 const g=c.createLinearGradient(0,y0,0,iy+ih);g.addColorStop(0,col[0]);g.addColorStop(1,col[1]);
 c.beginPath();c.moveTo(ix-2,iy+ih+1);c.lineTo(ix-2,y0+1);
 for(let i=0;i<=20;i++){const k=i/20;c.lineTo(ix+(x2-ix-4)*k,y0+.8+sin(t*3-k*9)*(.5+hop*.6)*(S.lvl>97?.3:1))}
 c.bezierCurveTo(x2+1.5+sq,y0+1,x2+1.6-sq,iy+ih-2,x2-.5,iy+ih+1);c.closePath();c.fillStyle=g;c.fill();
 for(let i=0;i<7;i++){const k=(t*(.18+.35*S.chg)+i*.31)%1,bx=ix+2+(i*37%100)/100*(sz-5);c.globalAlpha=.5*sin(k*PI);el(bx,iy+ih-k*ih,.5+i%3*.3,.5+i%3*.3,'#fff')}
 c.globalAlpha=.55;ln([ix+2,y0+3,ix+2.4,y0+1.9,ix+5,y0+1.9],1,'#fff');c.globalAlpha=1;c.restore();
 // face rides the front of the jelly and looks at the pointer
 const fx=x2-min(6.5,sz/2)-.3,fy=y0+h*.48-hop*1.2,d=hypot(mouse.x,mouse.y)||1,lx=mouse.x/d*min(1,d/80)*.6,ly=mouse.y/d*min(1,d/80)*.5;
 for(const s of[-1,1]){if(S.chg>.5)shut(fx+s*2.3,fy+.3,1.4,'#0b3b45',1);else eye(fx+s*2.3+lx,fy-.3+ly,1.6,t,{c:'#0b3b45'});el(fx+s*3.8,fy+2.2,1.1,.7,'#ff8fa8b0')}
 if(S.low>.5)shut(fx+lx,fy+2.8,.8,'#0b3b45',1);else shut(fx+lx*.7,fy+1.7,.9+S.chg*.4,'#0b3b45');
 // spill over the rim
 for(const[i,x]of[29,34.5].entries()){const L=(3+i*1.6+sin(t*1.3+i*2)*1)*(1-S.low);if(L>.3){ln([x,B.y+B.h-.3,x,B.y+B.h+L],2.6-i*.5,col[1]);el(x,B.y+B.h+L,1.6-i*.2,1.8,col[1])}}
 const dk=(t*.45)%1;if(S.low<.5&&dk>.4){const k=(dk-.4)/.6;c.globalAlpha=1-k;el(34.5,B.y+B.h+5.5+k*k*20,.9,1.2,col[1]);c.globalAlpha=1}
 const right=ix+iw-6;if(sz<iw-9.5)label(S,right,0,1);else label(S,ix+(S.lvl>=99.5?9:7),'#06343d',1)}

/* ---------- INK ---------- */
function koi(S){const t=S.t,k=inkc();S.k=(S.k||0)+S.dt*lerp(.75+S.chg*1.1,.28,S.low);
 const P=a=>[45.5+cos(a)*24,B.y+B.h/2+3+sin(a)*16.5+sin(a*3)*1.2];
 const fish=(a0,main,front)=>{if((sin(a0-.15)>0)!==front)return;const n=16,L=main?.46:.38,sc=main?1.15:.88,pts=[];
  for(let i=0;i<=n;i++){const v=i/n,a=a0-v*L,[x,y]=P(a),[x2,y2]=P(a+.02),an=atan2(y2-y,x2-x),w=sin(S.k*9-v*4.5)*v*v*2.2;pts.push([x-sin(an)*w,y+cos(an)*w,an])}
  const wd=v=>sc*(v<.3?3.3*sqrt(clamp(.35+v/.3*.65)):lerp(3.3,.8,ease((v-.3)/.7))),T=pts[n],H=pts[1],col=main?(S.low>.5?'#e8685f':'#ff7a3d'):ip().b,fin=main?'#ffb38a':ip().soft;
  const lobe=(X,Y,an,len,wide,f)=>at(X,Y,an,1,()=>{c.beginPath();c.moveTo(0,0);c.bezierCurveTo(len*.4,-wide,len*.9,-wide*.9,len,0);c.bezierCurveTo(len*.8,wide*.5,len*.4,wide*.6,0,0);c.closePath();c.fillStyle=f;c.fill();ln([len*.2,0,len*.75,-wide*.15],.3,'#ffffff60')});
  const tw=sin(S.k*9-5.4)*.45;for(const s of[-1,1])lobe(T[0],T[1],T[2]+PI+s*.42+tw,6.6*sc,2.1*sc*s,fin);
  const F=pts[5];for(const s of[-1,1])lobe(F[0]-sin(F[2])*s*2.2*sc,F[1]+cos(F[2])*s*2.2*sc,F[2]+PI-s*(.95+sin(S.k*7)*.25),4.6*sc,1.6*sc*s,fin);
  c.beginPath();for(let i=0;i<=n;i++){const p=pts[i],w=wd(i/n);c.lineTo(p[0]-sin(p[2])*w,p[1]+cos(p[2])*w)}for(let i=n;i>=0;i--){const p=pts[i],w=wd(i/n);c.lineTo(p[0]+sin(p[2])*w,p[1]-cos(p[2])*w)}
  c.arc(pts[0][0],pts[0][1],wd(0),pts[0][2]-PI/2,pts[0][2]+PI/2);c.closePath();c.fillStyle=main?'#fffaf2':rg(H[0],H[1],7,ip().a,ip().b);c.fill();if(!main){c.save();c.clip();el(pts[6][0],pts[6][1]-1,1.7,1.1,ip().soft+'90');el(pts[11][0],pts[11][1],1.1,.8,ip().soft+'90');c.restore();c.lineWidth=.3;c.strokeStyle=ip().rim+'b0';c.stroke()}
  if(main){c.save();c.clip();el(pts[1][0],pts[1][1],2.5,2.1,col,H[2]);el(pts[7][0]-sin(H[2])*1.2,pts[7][1]+cos(H[2])*1.2,2.5,2,col);el(pts[12][0],pts[12][1],1.7,1.6,col);c.restore();c.lineWidth=.3;c.strokeStyle='#c9683c90';c.stroke()}
  for(const s of[-1,1]){const ex=H[0]+cos(H[2])*.7-sin(H[2])*s*2.1*sc,ey=H[1]+sin(H[2])*.7+cos(H[2])*s*2.1*sc,e='#211e2e';if(!main)el(ex,ey,1.2*sc,1.2*sc,'#ffd98a');el(ex,ey,(main?1.05:.8)*sc,(main?1.05:.8)*sc,e);el(ex+.28,ey-.32,.36,.36,'#fff');
   el(H[0]-cos(H[2])*1.2-sin(H[2])*s*2.4*sc,H[1]-sin(H[2])*1.2+cos(H[2])*s*2.4*sc,.65,.5,'#ff9fb0b0')}};
 for(let i=0;i<3;i++){const v=(t*.33+i/3)%1;c.globalAlpha=.4*(1-v);c.beginPath();c.ellipse(25+i*20,54-i*5%9,1+v*7,.5+v*2.6,0,0,TAU);c.lineWidth=.45;c.strokeStyle=G.dark?'#8fc5ff':'#4b7fb8';c.stroke()}c.globalAlpha=1;
 fish(S.k,1,false);fish(S.k+PI,0,false);battery(S,'#ff9a5c');fish(S.k,1,true);fish(S.k+PI,0,true)}

/* ---------- PIXEL: drawn on a real pixel grid ---------- */
const PC=document.createElement('canvas');PC.width=W*8;PC.height=H*8;const px=PC.getContext('2d');if(px.setTransform)px.setTransform(8,0,0,8,0,0);
const dotp=(x,y,f,w=1,h=1)=>{px.fillStyle=f;px.fillRect(q8(x),q8(y),w,h)},dotg=(x,y,f,w,h)=>dotp(round(x),round(y),f,w,h);
const spr=(rows,pal,x,y,flip)=>rows.forEach((r,j)=>[...r].forEach((ch,i)=>{if(pal[ch])dotp(sn(x)+(flip?r.length-1-i:i),sn(y)+j,pal[ch])}));
const DIG=['757','262','717','717','557','747','747','711','757','757'].map((_,i)=>[[7,5,5,5,7],[2,6,2,2,7],[7,1,7,4,7],[7,1,3,1,7],[5,5,7,1,1],[7,4,7,1,7],[7,4,7,5,7],[7,1,1,2,2],[7,5,7,5,7],[7,5,7,1,7]][i]);
function pbat(S,a){const k=inkc(),{x,y,w,h}=B;dotg(x+1,y,k,w-2,1);dotg(x+1,y+h-1,k,w-2,1);dotg(x,y+1,k,1,h-2);dotg(x+w-1,y+1,k,1,h-2);dotg(x+w+1,y+6,k,2,6);dotg(x+1,y+1,G.dark?'#1b1a24':'#fff',w-2,h-2);
 const n=9,on=max(1,round(S.lvl/100*n)),f=fillc(S,a);for(let i=0;i<n;i++){const lit=i<on||(S.chg>.5&&i==on&&S.t%0.8<.4);if(lit){dotg(x+2+i*4-(i?0:0),y+2,f,3,h-4);dotg(x+2+i*4,y+2,'#ffffff66',3,2)}}
 // the number sits straight on the bars, with a thin outline and no box behind it
 const s=round(S.lvl)+'',z=BAR?2:1,tw=s.length*z*4-z,sx=round(x+w/2-tw/2),sy=y+(BAR?4:7),put=(o,f)=>[...s].forEach((d,i)=>DIG[d].forEach((r,j)=>{for(let b=0;b<3;b++)if(r>>(2-b)&1)dotp(sx+(i*4+b)*z-o,sy+j*z-o,f,z+o*2,z+o*2)}));put(.5,G.dark?'#0c0b12':'#fff');put(0,k)}
function pixel(fn){return S=>{px.clearRect(0,0,W,H);fn(S);c.imageSmoothingEnabled=false;c.drawImage(PC,0,0,W,H)}}
const pel=(x,y,rx,ry,f)=>{px.fillStyle=f;const X=round(x*2)/2,Y=round(y*2)/2,dx=q8(x-X),dy=q8(y-Y);x=X;y=Y;for(let j=floor(y-ry);j<=y+ry;j++)for(let i=floor(x-rx);i<=x+rx;i++)if(((i+.5-x)/rx)**2+((j+.5-y)/ry)**2<=1)px.fillRect(i+dx,j+dy,1,1)};
const chub=(list,o)=>{for(const[x,y,a,b]of list)pel(x,y,a+1,b+1,o);for(const[x,y,a,b,f]of list)pel(x,y,a,b,f)};
const peye=(x,y,shutd,k,happy)=>{if(shutd)dotp(x,y+1,k,2,1);else if(happy){dotp(x-1,y+1,k);dotp(x,y,k,2,1);dotp(x+2,y+1,k)}else{dotp(x,y-1,k,2,3);dotp(x,y-1,'#fff')}};
const hamster=pixel(S=>{const t=S.t,lo=S.low>.5,sp=lerp(9+S.chg*13,1,S.low);S.r=(S.r||0)+S.dt*sp;
 // battery and wheel sit side by side, together no wider than the space in the menu bar
 B.x-=8;pbat(S,'#f7b267');B.x+=8;const cx=65,cy=29,R=11,m=G.dark?'#8d8aa3':'#9a96ad';
 for(let i=0;i<8;i++){const a=S.r*.16+i*TAU/8;for(let q=R-2;q<R;q++)dotp(cx+cos(a)*q-.5,cy+sin(a)*q-.5,m)}for(let i=0;i<90;i++){const a=i/90*TAU;dotp(cx+cos(a)*R-.5,cy+sin(a)*R-.5,m)}dotp(cx-1,cy+R,m,2,4);dotp(cx-7,cy+R+4,m,14,1);
 const f=floor(S.r*.9)%4,b=lo?1:f%2?-1:0,y=cy+4+b,o='#8a4f22',c1='#f4a953',c2='#fff3dc';
 // feet first so the round body sits over them
 const ft=lo?[-4,3]:[[-6,4],[-3,1],[-1,-2],[-4,3]][f];for(const q of ft)dotp(cx+q,cy+9,'#f08a96',3,1);
 chub([[cx-5,y-6.5+(lo?1:0),0,0,c1]],o);pel(cx-1.5,y-5.5,2.6,2.6,o);pel(cx-1.5,y-5.5,1.6,1.6,'#ffb0b8');
 chub([[cx-2.5,y,6,4.6,c1],[cx+2.5,y-1,5,4.6,c1]],o);pel(cx-2,y+3,4.6,1.7,c2);pel(cx+4.5,y+1,3,2.4,c2);dotp(cx-8,y-3,c2,1,2);dotp(cx-5,y-3,'#ffc67d',4,1);
 peye(cx+3,y-2,lo||t%3.4<.15,'#33201a',S.chg>.5);dotp(cx+7,y-1,'#f08a96');dotp(cx+1,y+1,'#ff9f9f',2,1);dotp(cx+5,y+2,'#b5735a',2,1);
 if(S.chg>.5)for(let i=0;i<4;i++){const q=(t*2+i*.25)%1;dotp(cx-R-1-q*9,B.y+3+i*4,i%2?'#ffb52e':'#ffd95c',2,1)}
 if(lo){const q=t%1.1;dotp(cx+7,y-6+q*5,'#6cc7ff',1,2)}});
const UFO=['.....cccccc.....','...ccCWcccCcc...','..ccCgggggGcCc..','..cCgKggKggcCc..','..cCgKggKggcCc..','..cCpgkkgpgcCc..','.mMMMMMMMMMMMMm.','mddddddddddddddm','..mmmmmmmmmmmm..'];
const ufo=pixel(S=>{const t=S.t,hx=43+sin(t*.8)*(10-S.low*4),x=sn(hx-8),y=sn((BAR?6.6:1)+sin(t*2.1)*1.2+S.low*(BAR?1:2));
 pbat(S,'#6ea8ff');const top=floor(min(y+9,B.y-1)),bm=S.low>.5?'#ff8f7a':S.chg>.5?'#ffe066':'#8dffb0';
 for(let yy=top;yy<B.y;yy++){const w=4+(yy-top)*.55;for(let xx=-round(w);xx<=w;xx++)if((xx+yy+floor(t*8))%3)dotp(hx+xx,yy,bm+'88')}
 if(S.low<.5)for(let i=0;i<5;i++){let k=(t*.8+i/5)%1;if(S.chg<.5)k=1-k;dotp(hx-4+i*2,top+k*(B.y+6-top),S.chg>.5?'#ffb300':'#2fbf71',2,2)}
 if(S.low>.5&&t%.9<.35)px.globalAlpha=.55;spr(UFO,{c:'#9fdcf5',C:'#d8f4ff',W:'#fff',g:'#6fdc6f',G:'#a9f59b',K:'#123018',k:'#2f7a3c',p:'#ff9fb8',m:'#7c79a8',M:'#c9c6e8',d:'#a3a0cc'},x,y);px.globalAlpha=1;
 if(t%3.1<.15)dotp(x+5,y+3,'#6fdc6f',4,1);for(let i=0;i<4;i++)dotp(x+2+i*3.6,y+7,floor(t*6)%4==i?['#ffe066','#ff7a9c','#7affd0','#ffe066'][i]:'#5b588a',2,1)});
const drake=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5;pbat(S,'#ff9f68');const b=lo?1:floor(t*2.4)%2,o='#256b45',g='#63cf86',l='#d5f7b8',w='#ff9a5c',hx=37,hy=B.y-(BAR?8:9)+b,up=ch?floor(t*10)%2:floor(t*1.6)%2;
 // tail with a little flame-shaped tip that wags
 const tg=floor(t*2)%2;chub([[27,B.y-2,2.6,1.4,g],[24,B.y-3.5-tg,1.4,1.6,w]],o);
 // wing
 const wy=B.y-8-up*2;pel(27.5,wy,3.4,2.9,'#b5552a');pel(27.5,wy,2.4,1.9,w);
 chub([[31.5,B.y-3.6,4,3.4,g]],o);pel(33.5,B.y-3,2.2,2.6,l);dotp(30,B.y-1,g,2,1);dotp(34,B.y-1,g,2,1);
 for(const[q,v]of[[-3,-6],[1,-7]]){dotp(hx+q,hy+v,o,3,3);dotp(hx+q+1,hy+v+1,'#ffe6a8',1,2)}
 chub([[hx,hy,5.2,4.6,g],[hx+4,hy+1.7,2.7,2,g]],o);pel(hx+4,hy+2.4,2.5,1.4,l);dotp(hx-3,hy-3,'#a4ecb6',3,1);
 peye(hx+1,hy-1,lo||t%3.6<.15,'#15301f',ch);dotp(hx-1,hy+2,'#ff9f9f',2,1);dotp(hx+5,hy+1,o);if(!ch)dotp(hx+3,hy+3,'#5aa06a',2,1);
 const mx=hx+8,my=hy+2;if(ch){for(let i=0;i<34;i++){const q=(t*1.9+i*.137)%1,sp=q*4.2;dotp(mx+q*18,my+sin(i*2.4+t*6)*sp+q*1.2,q<.3?'#fff3b0':q<.6?'#ffc933':q<.85?'#ff7a2f':'#d8432b',q<.75?2:1,q<.75?2:1)}}
 else{const q=(t*.45)%1;if(q<.8)for(let i=0;i<(lo?1:3);i++){px.globalAlpha=1-q;dotp(mx+i*2+q*6,my-q*9-i%2,G.dark?'#c9c6d8':'#8f8ba0',1+(q>.4),1+(q>.4))}px.globalAlpha=1}});

/* ---------- MORE PLUSH ---------- */
// walk around the battery's edge: distance -> point and heading
function rim(s){const r=5.4,{x,y,w,h}=B,q=r*PI/2,a=w-2*r,b=h-2*r,T=2*(a+b)+4*q;s=((s%T)+T)%T;
 for(const[L,X,Y,A]of[[a,x+r,y,0],[b,x+w,y+r,PI/2],[a,x+w-r,y+h,PI],[b,x,y+h-r,PI*1.5]]){if(s<=L)return[X+cos(A)*s,Y+sin(A)*s,A,T];s-=L;
  if(s<=q){const k=s/r,ex=X+cos(A)*L,ey=Y+sin(A)*L,ox=ex-sin(A)*r,oy=ey+cos(A)*r;return[ox+sin(A+k)*r,oy-cos(A+k)*r,A+k,T]}s-=q}return[x+r,y,0,T]}
function snail(S){const t=S.t,T=rim(0)[3],s=S.lvl/100*(T-6)+sin(t*.9)*.8;battery(S,'#b7a6ff');
 for(let i=0;i<s;i+=.9){const[p,q]=rim(i),v=.5+.5*sin(i*.35-t*(3+S.chg*6));c.globalAlpha=.55+.45*v;el(p,q,1.05,1.05,S.chg>.5?'#ffc83d':S.low>.5?'#ff9d95':'#8fe3d0');if(v>.95){c.globalAlpha=.9;el(p,q,.5,.5,'#fff')}}c.globalAlpha=1;
 let[x,y,a]=rim(s);const right=x>B.x+B.w-1&&abs(y-29)<6.5?(1-abs(y-29)/6.5)*3.8:0;x+=right;
 at(x,y,a,1,()=>{const st=sin(t*(2+S.chg*5))*.8,hide=S.low;
  c.beginPath();c.moveTo(-6-st*.4,-.2);c.quadraticCurveTo(-3,-2.6,1,-2.2);c.quadraticCurveTo(3.4,-2.4,4+st*(1-hide),-4.2);c.quadraticCurveTo(6.8+st,-5,6.6+st,-2.2);c.quadraticCurveTo(6.4+st,-.1,4,-.1);c.closePath();c.fillStyle='#ffd9a8';c.fill();
  for(const[o,l]of[[4.4,3.2],[6,2.7]]){const L=l*(1-hide*.75),w=sin(t*1.7+o)*.5;ln([o+st,-4,o+st+.5+w,-4-L],.6,'#f2bb80');el(o+st+.5+w,-4.2-L,.85,.85,'#3a2f45');el(o+st+.75+w,-4.5-L,.28,.28,'#fff')}
  shut(5.8+st,-2.5,.6,'#7a4a35',hide>.5);el(4.6+st,-2.3,.6,.4,'#ff9d8a90');
  at(-1.2,-4.9+abs(st)*.15,S.chg*0+sin(t*1.2)*.05,1,()=>{el(0,0,4.5,4.3,rg(0,0,4.5,'#ffb3cf','#d95f92'));c.beginPath();const sp=S.chg*t*4;for(let i=0;i<=44;i++){const k=i/44,an=k*TAU*1.9+.6+sp;c.lineTo(cos(an)*k*3.7+.1,sin(an)*k*3.5+.1)}c.lineWidth=.75;c.strokeStyle='#fff0f6';c.stroke()})})}

/* ---------- DOODLE: redrawn a few times a second, like a flipbook ---------- */
let JT=0;const J=(s,a=.32)=>((abs(sin(JT*12.9898+s*78.233))*43758.5453)%1-.5)*2*a;
function sk(p,w,col,seed=1,close){c.beginPath();const q=[];for(let i=0;i<p.length;i+=2)q.push([p[i]+J(seed+i),p[i+1]+J(seed+i+.5)]);if(close)q.push(q[0]);c.moveTo(...q[0]);for(let i=1;i<q.length-1;i++)c.quadraticCurveTo(...q[i],(q[i][0]+q[i+1][0])/2,(q[i][1]+q[i+1][1])/2);c.lineTo(...q[q.length-1]);if(close)c.closePath();c.lineWidth=w;c.lineCap=c.lineJoin='round';c.strokeStyle=col;c.stroke()}
const ring=(x,y,rx,ry,n=10)=>{const p=[];for(let i=0;i<n;i++)p.push(x+cos(i/n*TAU)*rx,y+sin(i/n*TAU)*ry);return p};
function blobd(x,y,rx,ry,f,col,seed){c.beginPath();const p=ring(x,y,rx,ry,9);for(let i=0;i<p.length;i+=2)c.lineTo(p[i]+J(seed+i,.2),p[i+1]+J(seed+i+.5,.2));c.closePath();c.fillStyle=f;c.fill();sk(ring(x,y,rx,ry),.75,col,seed,1)}
function dbat(S,a){JT=floor(S.t*6);const k=inkc(),{x,y,w,h}=B,f=fillc(S,a);rr(x,y,w,h,4.5,G.dark?'#1b1a24':'#fff');c.save();rr(x+1.6,y+1.6,w-3.2,h-3.2,3);c.clip();c.beginPath();c.rect(x,y,1.6+(w-3.2)*S.lvl/100+J(3,.3),h);c.clip();c.globalAlpha=.3;c.fillStyle=f;c.fillRect(x,y,w,h);c.globalAlpha=1;for(let i=-4;i<18;i++)sk([x+i*2.6,y+h,x+i*2.6+4.5,y+h/2,x+i*2.6+9,y],1.25,f,i*3+40);c.restore();
 for(const o of[0,7]){sk([x+4,y,x+w/2,y-.2,x+w-4,y,x+w-.4,y+.8,x+w,y+5,x+w,y+h-5,x+w-.6,y+h-.6,x+w-5,y+h,x+w/2,y+h+.2,x+4,y+h,x+.5,y+h-.6,x,y+h-5,x,y+5,x+.5,y+.6],o?.45:1.05,k,11+o,1)}
 sk([x+w+1,y+6,x+w+3.4,y+6.3,x+w+3.4,y+11.7,x+w+1,y+12],1,k,60);
 const z=BAR?1.36:1;c.font=(z>1?'700 12.9px':'700 9.5px')+' "Chalkboard SE","Marker Felt","Comic Sans MS",cursive';c.textAlign='center';c.textBaseline='middle';const s=round(S.lvl)+'';c.lineWidth=2.6;c.lineJoin='round';c.strokeStyle=G.dark?'#1b1a24':'#fff';const X=x+w/2-(z>1?3*S.chg:0)+J(5,.15),Y=y+h/2+.6+J(6,.15);c.strokeText(s,X,Y);c.fillStyle=k;c.fillText(s,X,Y);if(S.chg>.05)at(X+s.length*3*z+4,y+h/2,J(8,.12),.85*S.chg,()=>bolt(0,0,1,'#ffb300'))}
const face=(x,y,g,S,k)=>{for(const s of[-1,1])if(S.chg>.5)shut(x+s*g,y,.7,k,1);else el(x+s*g,y,.5,.65*max(.15,1-pulse(S.t,3.2,.2)),k)};

function mover(S){const t=S.t;dbat(S,'#7cc4ff');const k=inkc(),w=S.low,ch=S.chg,top=B.y-.5,mx=clamp(B.x+1.6+(B.w-3.2)*S.lvl/100,B.x+5,B.x+B.w-3)+ch*sin(t*6)*.5;
 // a flag he carries along the top edge: it marks the battery level
 const fw=sin(t*5);ln([mx,top,mx+ch*.8,top-11],.9,k);const fc=w>.5?'#ff6b61':ch>.5?'#ffc93c':'#59b4ff';c.beginPath();c.moveTo(mx+ch*.8,top-11);c.quadraticCurveTo(mx+3,top-12+fw*.7,mx+6.5,top-9.6+fw*.5);c.quadraticCurveTo(mx+3,top-7+fw*.7,mx+ch*.5,top-6.6);c.closePath();c.fillStyle=fc;c.fill();sk([mx+ch*.8,top-11,mx+3.3,top-11.3+fw*.5,mx+6.5,top-9.6+fw*.5,mx+3,top-7.3+fw*.5,mx+ch*.5,top-6.6],.6,k,90);
 const px=mx-lerp(3.6,5.6,ch)-w*3.6,run=t*11,le=lerp(.12,.5,ch);
 if(w>.5)at(px+1,top-2.3,0,1,()=>{blobd(0,0,4,2.2+sin(t*2)*.25,G.dark?'#4a4766':'#fff',k,100);sk([-3.4,1.4,-6,1.8,-7,1.2],.8,k,110);shut(2,-.2,.5,k);shut(3.2,-.1,.4,k);sk([1,1.8,4,2.2,5.6,1.9],.8,k,115);const q=(t*.6)%1;c.globalAlpha=1-q;el(4+q*2,-2.6-q*5,.5+q*.6,.5+q*.6,k);c.globalAlpha=1});
 else{for(const s of[0,PI]){const a=sin(run+s)*ch,b=max(0,cos(run+s))*ch;sk([px-.4*ch,top-4,px-ch*1.6+a*1.4,top-2,px+(s?1.2:-1.2)*(1-ch)-ch*1.8+a*2.6,top-.1-b*1.5],.85,k,120+s)}
  at(px,top-6.4-abs(sin(run))*.4*ch,le,1,()=>{blobd(0,0,3.5,3.9,G.dark?'#4a4766':'#fff',k,130);face(.8,-1,1.3,S,k);for(const s of[-1,1])el(.8+s*2,.2,.6,.4,'#ff9fb0');if(ch>.5)sk([.2,.6,.8,.3,1.5,.6],.5,k,140);else{el(1.6,.4,.5,.5,k)}});
  sk([px+1.6,top-6.4,px+3,top-lerp(5.4,6.4,ch),mx-.2,top-lerp(8,6.8,ch)],.85,k,150);sk([px+(ch>.5?1:-2.2),top-5.2,px+lerp(-3.8,2.6,ch),top-lerp(4.4,4.4,ch),px+lerp(-2.4,5.1,ch),top-lerp(3,4.8,ch)],.85,k,155);
  if(ch>.5)for(let i=0;i<3;i++){const q=(t*1.8+i/3)%1;c.globalAlpha=1-q;ln([px-4-q*5,top-8+i*2.6,px-6-q*7,top-8+i*2.6],.5,k);c.globalAlpha=1}
  else{const q=(t*.4)%1;c.globalAlpha=sin(q*PI);c.font='700 4.5px "Chalkboard SE",cursive';c.fillStyle=k;c.fillText('♪',px-4-q*5+sin(q*8),top-10-q*4);c.globalAlpha=1}}}

function nimbus(S){const t=S.t;dbat(S,'#63b3ff');const k=inkc(),x=43+sin(t*.5)*6,y=8.4+sin(t*1.1)*.7,fl=S.chg>.5&&t%1.5<.22,sun=clamp((S.lvl-60)/30)*(1-S.low)*(1-S.chg);
 if(sun>.02){const sx=x+7,sy=y-2.6+(1-sun)*5;c.globalAlpha=sun;for(let i=0;i<9;i++){const a=i/9*TAU+t*.4;sk([sx+cos(a)*5.2,sy+sin(a)*5.2,sx+cos(a)*6.2,sy+sin(a)*6.2,sx+cos(a)*7,sy+sin(a)*7],.8,'#ffb52e',170+i)}blobd(sx,sy,4,4,'#ffd95c','#e89b1c',180);c.globalAlpha=1}
 const n=S.low>.5?1:6,sp=S.low>.5?.5:1.1;if(S.chg<.5)for(let i=0;i<n;i++){const q=(t*sp+i*.37)%1,rx=x-7+(n==1?7:i*2.8);c.globalAlpha=q>.9?0:1;sk([rx,y+4+q*8,rx-.3,y+5+q*8,rx-.6,y+6+q*8],.85,S.low>.5?'#8f8ba0':'#3f97ee',190+i);c.globalAlpha=1;if(q>.86)sk([rx-1.5,B.y-1.3,rx-.6,B.y-.6,rx+.6,B.y-1.4],.5,'#3f97ee',200+i)}
 if(S.chg>.3){const u=t%1.5;if(u<.4){const bx=x+(floor(t/1.5)%3-1)*4;c.globalAlpha=1-u/.4;const p=[bx,y+3,bx-2,y+7,bx+.6,y+7.2,bx-1.6,B.y+.5];for(const[w,f]of[[2.4,'#ffe98a'],[1.1,'#ffb300']]){c.beginPath();for(let i=0;i<p.length;i+=2)c.lineTo(p[i],p[i+1]);c.lineWidth=w;c.strokeStyle=f;c.lineJoin='miter';c.stroke()}for(let i=0;i<5;i++){const a=PI+(i+.5)/5*PI,r=2+u*12;ln([bx-1.6+cos(a)*r,B.y+sin(a)*r*.7,bx-1.6+cos(a)*(r+1.4),B.y+sin(a)*(r+1.4)*.7],.6,'#ffb300')}c.globalAlpha=1}}
 const cf=fl?'#fff6c9':S.low>.5?'#b9b5c6':S.chg>.5?'#9fa7c9':'#fff',R=[[-6,1,3.6],[-2.2,-2,4.5],[3,-1.2,4],[6.6,1.2,3.2]];
 c.fillStyle=k;for(const[a,b,r]of R)el(x+a+J(a,.2),y+b+J(b,.2),r+.7,r*.92+.7,k);rr(x-8,y-.4,16,5.4,2.6,k);for(const[a,b,r]of R)el(x+a+J(a,.2),y+b+J(b,.2),r,r*.92,cf);rr(x-7.4,y+.2,14.8,4.1,2,cf);
 const e='#2a2834';for(const s of[-1,1]){if(S.chg>.5)ln([x+s*3.4,y-1,x+s*1.2,y+.1],.7,e);el(x+s*2.2,y+.9,.6,.75*max(.15,1-pulse(t,3.5,.2)),e);el(x+s*4.4,y+2,.9,.55,'#ff9fb080')}shut(x,y+2.1,.8,e,S.low>.5||S.chg>.5)}

function angler(S){const t=S.t;dbat(S,'#79d0b4');const k=inkc(),w=S.low,top=B.y-.5,x=B.x+B.w-7,per=lerp(7,3,S.chg>.5?1:0),u=t%per/per,lift=w>.5?0:ease(clamp((u-.68)/.12))*(1-ease(clamp((u-.93)/.07))),nib=u>.5&&u<.68&&w<.5?sin(t*24)*.8:0,br=sin(t*1.8)*.2;
 const wy=57,tx=70.5+sin(t*.8)*.5,ty=top-9+nib*.5-lift*3+w*5,hy=lerp(wy+1.5,34,lift)+nib,hx=tx+sin(t*1.3)*(1-lift)*.8+lift*sin(t*7)*1.4;
 const wv='#4b9fe0';for(const o of[0,3.4]){const p=[];for(let i=0;i<=9;i++)p.push(57.5+i*2,wy+o+sin(i*1.5+t*2+o)*.8);sk(p,o?.5:.85,wv,210+o)}
 // catch: a bolt while charging, otherwise a small fish
 const got=u>.66&&w<.5;c.beginPath();c.moveTo(tx,ty);c.quadraticCurveTo(tx+(1-lift)*1.4*(1+w),(ty+hy)/2,hx,hy);c.lineWidth=.4;c.strokeStyle=k;c.stroke();
 if(!got){el(hx,wy-.2+nib,1.3,1.3,'#fff');c.save();c.beginPath();c.rect(hx-2,wy-2+nib,4,1.8);c.clip();el(hx,wy-.2+nib,1.3,1.3,'#ff5d55');c.restore();sk(ring(hx,wy-.2+nib,1.3,1.3,8),.4,k,220,1)}
 else if(S.chg>.5)at(hx,hy+3,sin(t*9)*.2,1,()=>{c.globalAlpha=.35;el(0,0,5,5,'#ffe066');c.globalAlpha=1;bolt(0,0,1,'#ffb300')});
 else at(hx,hy+3.2,PI/2+sin(t*16)*.25,1,()=>{pg([3,0,5.6,-1.8,5.6,1.8],'#ff9a4d');blobd(0,0,3.2,1.9,'#ff9a4d',k,230);el(-1.7,-.5,.45,.45,k)});
 if(lift>.05&&lift<.98)for(let i=0;i<5;i++)el(hx-4+i*2,wy-2-sin(lift*PI)*(3+i%2*3),.5,.7,wv);
 // the angler, sitting on the end of the battery with swinging feet
 const lean=-lift*.25+w*.25;for(const s of[0,1]){const q=sin(t*2.2+s*2)*1.2*(1-w);sk([x,top-1,x+5+s,top-1.6,x+7.4+s*.8,top+.4,x+8+s*.6+q,top+5],.9,k,240+s*9);sk([x+8+s*.6+q,top+5,x+9.8+s*.6+q,top+4.8],1.2,k,250+s)}
 at(x,top,lean,1,()=>{blobd(0,-3.6,2.7,3.6+br,'#ffd166',k,260);blobd(.6,-9+br+w*.8,3,2.7,G.dark?'#d8d4ea':'#fff',k,270);const Y=-9+br+w*.8;if(w>.5){shut(1,Y,.6,'#2a2834');shut(2.6,Y,.5,'#2a2834')}else for(const s of[1.1,2.7])el(s,Y+.1,.5,.7*max(.15,1-pulse(t,2.9,.2)),'#2a2834');shut(1.9,Y+1,.5,'#2a2834',w>.5);
  c.beginPath();c.moveTo(-1.9,Y-1.6);c.bezierCurveTo(-1.8,Y-5,3,Y-5,3.1,Y-1.6);c.closePath();c.fillStyle='#7fb8f0';c.fill();sk([-1.9,Y-1.6,-1.6,Y-3.8,.6,Y-4.3,2.8,Y-3.8,3.1,Y-1.6],.65,k,280);sk([-3.4,Y-.7,-1.6,Y-1.7,.6,Y-1.8,3,Y-1.7,4.9,Y-.8],1.5,'#5a9be0',284);el(3.9,Y+.8,.55,.4,'#ff9fb0')});
 const gx=x+5,gy=top-4.6-lift;sk([x+1,top-5,x+3,top-3.8,gx,gy],.9,k,290);c.beginPath();c.moveTo(gx-1.4,gy+.8);c.quadraticCurveTo(lerp(gx,tx,.6),ty+1.5-lift*2,tx,ty);c.lineWidth=.8;c.strokeStyle='#a8713f';c.stroke();
 if(w>.5)for(let i=0;i<2;i++){const q=(t*.35+i/2)%1;c.globalAlpha=sin(q*PI);c.font=`700 ${3+q*2.5}px "Chalkboard SE",cursive`;c.fillStyle=k;c.fillText('z',x-3-q*6,top-11-q*5);c.globalAlpha=1}}

const MORE=[['New: Doodle','Hand-drawn flipbook lines that wobble as they move.',[
 [mover,'Scoot','Moves a flag along the top to mark your level. Pushes it up while charging.'],
 [nimbus,'Nimbus','Sunny when full, rainy lower down, lightning while charging.'],
 [angler,'Finn','Fishes off the end. Reels in energy bolts while charging.']]],
['New: Plush','More soft, squishy ones.',[
  [snail,'Dawdle','Crawls round the rim. How far it has got is your battery level.']]],
['New: Ink','More simple, menu bar friendly ones.',[
 [owl,'Hoot','Looks around, sometimes all the way round. Dozes off when low.'],
 [mouse2,'Nib','Hides inside and pops out somewhere different each time.']]]];

const CAST=[['Plush','Soft shading, colour and squishy movement.',[
 [nap,'Biscuit','Sleeps on the battery. Wakes up purring when you plug in.'],
  [jelly,'Gloop','Lives inside: its size is your battery level. Watches your pointer.']]],
['Ink','Mostly one colour, so it blends in with the menu bar.',[
 [prowl,'Shadow','Prowls along the top, then sits with its tail over the edge.'],
 [bat,'Vesper','Sleeps upside down below. Flies loops while charging.'],
 [koi,'Koi & Sumi','Circle the battery. They swim faster as it charges.']]],
['Pixel','Tiny retro game sprites.',[
 [hamster,'Pip','Runs a wheel to power your Mac. Gets tired when it is low.'],
 [ufo,'Zorp','Beams energy out, then beams it back in while charging.'],
 [drake,'Cinder','Puffs smoke. Breathes fire to charge the battery.']]]];
/* ---------- INK, second version: solid bodies with soft shading and a rim light ---------- */
const ip=()=>G.dark?{a:'#e2dcff',b:'#9b92d0',far:'#7d75b0',rim:'#ffffff',soft:'#f6f2ff',line:'#5d5590',arc:'#2b2740'}:{a:'#56506f',b:'#211e2e',far:'#17151f',rim:'#a9a1d6',soft:'#8f87b4',line:'#0f0e16',arc:'#ffffff'};
const LA=document.createElement('canvas'),LB=document.createElement('canvas');
// draw a silhouette once, then shade it as one piece so joints never show
function ink(y0,y1,fn,o={}){const main=c,m=c.getTransform(),w=main.canvas.width,h=main.canvas.height,p=ip();
 for(const l of[LA,LB])if(l.width!=w||l.height!=h){l.width=w;l.height=h}
 const A=LA.getContext('2d'),Q=LB.getContext('2d');for(const x of[A,Q]){x.setTransform(1,0,0,1,0,0);x.globalCompositeOperation='source-over';x.globalAlpha=1;x.clearRect(0,0,w,h)}
 A.setTransform(m);c=A;fn('#000');c=main;A.setTransform(m);A.globalCompositeOperation='source-in';const g=A.createLinearGradient(0,y0,0,y1);g.addColorStop(0,o.a||p.a);g.addColorStop(1,o.b||p.b);A.fillStyle=g;A.fillRect(-200,-200,400,400);
 const k=hypot(m.a,m.b);Q.drawImage(LA,0,0);Q.globalCompositeOperation='source-in';Q.fillStyle=o.rim||p.rim;Q.fillRect(0,0,w,h);Q.globalCompositeOperation='destination-out';Q.drawImage(LA,.28*k,.5*k);
 c.save();c.setTransform(1,0,0,1,0,0);c.drawImage(LA,0,0);c.globalAlpha*=.6;c.drawImage(LB,0,0);c.restore()}
function ieye(x,y,r,col,S,o={}){const p=ip(),b=1-pulse(S.t,o.per||3.8,.18);if(o.shut)return shut(x,y,r,p.arc);if(S.chg>.5&&!o.open)return shut(x,y+r*.4,r*1.05,p.arc,1);
 el(x,y,r+.3,(r+.35)*max(.15,b),'#1a1825');if(b>.3){el(x,y,r,r*1.05*b,col);el(x+(o.lk||0),y,r*.56,r*.75*b,'#1a1825');el(x+r*.32+(o.lk||0),y-r*.4,r*.3,r*.3,'#fff')}}
const iris=(S,n)=>S.low>.5?'#ff8f7d':S.chg>.5?'#ffd23f':n;
function ear(x,y,r,s,f,inn){at(x,y,r,s,()=>{c.beginPath();c.moveTo(-1.7,1.2);c.quadraticCurveTo(-1.3,-1.6,.1,-3.1);c.quadraticCurveTo(1.5,-1.5,1.7,1.2);c.closePath();c.fillStyle=f;c.fill();if(inn){c.beginPath();c.moveTo(-.75,.8);c.quadraticCurveTo(-.5,-.8,.1,-1.7);c.quadraticCurveTo(.7,-.8,.8,.8);c.closePath();c.fillStyle=inn;c.fill()}})}

function prowl(S){const t=S.t;battery(S,'#8f87c9');S.p=(S.p||0)+S.dt*(1+S.chg*1.1)*(1-S.low*.75);
 const p=ip(),L=13,q=S.p%(2*L),back=q>L,u=q%L,go=ease(clamp(u/7)),sit=ease(clamp((u-7)/.8))*(1-ease(clamp((u-12.1)/.8))),mv=u<7?sin(clamp(u/7)*PI)**.4:0,x=lerp(32,54,back?1-go:go),d=back?-1:1,ph=S.p*7.5,m=(a,b)=>lerp(a,b,sit),bob=abs(sin(ph))*.35*mv,lo=S.low*1.1;
 c.save();c.translate(x,B.y-.6);c.scale(d,1);
 const R=[m(-3.7,-1.7),m(-6.1,-3.7)-bob+lo],C=[m(2.9,1.3),m(-6.2,-6.4)-bob+lo],Hd=[m(6.3,2.1),m(-9.8,-11.2)-bob*1.3+lo*1.3];
 const leg=(hx,hy,off,front)=>{const s=sin(ph+off)*mv,l=max(0,cos(ph+off))*mv*1.4,fx=front?m(hx+s*2.5,2.6+(off>3?.9:-.5)):m(hx+s*2.6-.2,1.2+(off>3?.6:0)),fy=-.55-l*(1-sit),kx=front?m(hx+s*1+.35,2.2):m(hx+s*.7-1,-1),ky=m(-2.9,-3)-l*.4;
  return f=>{ln([hx,hy,hx+(kx-hx)*.6,(hy+ky)/2,kx,ky],front?2.3:2.9,f);ln([kx,ky,fx,fy],1.75,f);el(fx+.45,fy+.05,1.35,.8,f)}};
 const w1=sin(S.p*2.6)*1.5,w2=sin(S.p*2.6-1)*2.2;
 ink(-8,0,f=>{leg(C[0]+.5,C[1]+1,PI*1.55,1)(f);leg(R[0]-.3,R[1]+.8,PI*.55,0)(f)},{a:p.far,b:p.far});
 ink(-13,0,f=>{ln([R[0]-2,R[1]+m(-.6,2),m(-9.6,-7),m(-5.6,-.4)+lo,m(-9.4+w1*.4,-7.2),m(-12,4),m(-12.6+w2*.5,-6.4+w2*.8),m(-13.6+w1,9)],1.75,f);
  el(R[0],R[1],m(3.3,3.7),m(3,3.5),f);el(C[0],C[1],2.75,m(2.8,3.7),f);
  c.beginPath();c.moveTo(R[0],R[1]-m(2.95,3.3));c.quadraticCurveTo((R[0]+C[0])/2,(R[1]+C[1])/2-m(2.4,3.3),C[0],C[1]-2.7);c.lineTo(C[0]+.6,C[1]+2.6);c.quadraticCurveTo((R[0]+C[0])/2,(R[1]+C[1])/2+m(2,3),R[0],R[1]+2.8);c.closePath();c.fillStyle=f;c.fill();
  ln([C[0]+.4,C[1]-.8,Hd[0]-.6,Hd[1]+1.2],3.9,f);leg(C[0]-.2,C[1]+1,0,1)(f);leg(R[0]-.2,R[1]+.8,PI,0)(f)});
 at(Hd[0],Hd[1],sin(t*1.1)*.05+S.low*.12,.96,()=>{const tw=pulse(t,2.9,.3)*.4;
  ink(-6,4,f=>{ear(-2.7,-2.6,-.25-tw-S.low*.4,1.05,f);ear(2.6,-2.7,.28+S.low*.4,1.05,f);el(0,0,4.5,3.75,f);el(.4,1,4.2,2.7,f)});
  for(const s of[-1,1])ear(s*2.7,-2.6,s*(.26+S.low*.4)-(s<0?tw:0),.95,'#0000','#f3a6ba');
  const lk=sit*sin(t*.8)*.3;ieye(-1.25,.1,1.2,iris(S,'#7ff0b4'),S,{lk});ieye(2.3,.1,1.2,iris(S,'#7ff0b4'),S,{lk});
  el(.55,1.55,.48,.34,'#f3a6ba');shut(.1,2,.4,p.arc);shut(1,2,.4,p.arc);el(-2.7,1.6,.75,.45,'#f58fb090');el(3.6,1.6,.7,.45,'#f58fb090')});
 // a little collar bell catches the light
 const nx=lerp(C[0],Hd[0],.52),ny=lerp(C[1],Hd[1],.52)+1;el(nx+.6,ny+1,.85,.85,S.low>.5?'#ff8f7d':'#ffd23f');el(nx+.4,ny+.75,.25,.25,'#fff');c.restore();
 if(S.chg>.1)for(let i=0;i<4;i++){const v=(t*.9+i*.25)%1;c.globalAlpha=S.chg*(1-v);bolt(x-d*(9+v*8),B.y-4-i%3*2.4,.32,'#ffb300');c.globalAlpha=1}}

function bat(S){const t=S.t;battery(S,'#8a8fff');const p=ip(),f=ease(S.chg),a=t*1.5,x=lerp(43+sin(t*1.2)*1.1,45.5+cos(a)*21,f),y=lerp(B.y+B.h+10.6,30+sin(a)*17,f),rot=lerp(PI+sin(t*1.2)*.1+S.low*sin(t*28)*.03,-sin(a)*.22,f),wa=G.dark?'#b7a6f5':'#6d5aa6',wb=G.dark?'#8573cf':'#3b2f66';
 at(x,y,rot,lerp(.96,.84,f),()=>{const o=max(f,pulse(t,9,1.8)*.5*(1-S.low)),fl=sin(t*16)*f,wing=s=>{const X=lerp(3.9,14,o),Y=lerp(1.4,-4-fl*5.5,o);c.beginPath();c.moveTo(0,-1.6);c.bezierCurveTo(s*X*.35,lerp(-2.6,-6-fl*3,o),s*X*.75,lerp(-2,-6.5-fl*5,o),s*X,Y);
   c.quadraticCurveTo(s*X*lerp(1.02,.86,o),lerp(5,.4-fl*3,o),s*X*lerp(.66,.7,o),lerp(6.3,3.4-fl*2.6,o));c.quadraticCurveTo(s*X*.52,lerp(6.4,1.4-fl*1.2,o),s*X*.38,lerp(7.6,4.4-fl,o));c.quadraticCurveTo(s*X*.2,lerp(7.4,2.8,o),0,lerp(7.8,4.8,o));c.closePath()};
  if(f<.6)for(const s of[-1,1])ln([s*1,5,s*1.1,10],.9,p.b);
  ink(-3,6,h=>{el(0,2,3.1,4,h);if(f>.4)for(const s of[-1,1])ln([s*1.1,5,s*1.3,7],.9,h)});
  for(const s of[1,-1]){wing(s);const g=c.createLinearGradient(0,-5,0,7);g.addColorStop(0,wa);g.addColorStop(1,wb);c.fillStyle=g;c.fill();c.lineWidth=.35;c.strokeStyle=p.rim+'90';c.stroke();
   const X=lerp(3.9,14,o),Y=lerp(1.4,-4-fl*5.5,o);for(const[k,e]of[[.7,lerp(6,3.2-fl*2.6,o)],[.38,lerp(7.2,4.1-fl,o)]])ln([s*X*lerp(.5,.72,o),lerp(-1.6,Y*.95-.6,o),s*X*k,e],.35,p.rim+'70')}
  if(o<.4)ln([0,-.5,.6,3,0,7],.4,p.line);
  const tw=pulse(t,3.1,.3)*.35;ink(-9,1,h=>{for(const s of[-1,1])ear(s*2.7,-5.5,s*.38+(s>0?tw:0),1.4,h);el(0,-3,4.6,3.9,h);for(let i=-2;i<=2;i++)el(i*1.25,.2-abs(i)*.35,1,1,h)});
  for(const s of[-1,1])ear(s*2.7,-5.5,s*.38+(s>0?tw:0),1.25,'#0000','#f3a6ba');
  const aw=max(f,o>.15?1:0,S.low)>.4;for(const s of[-1,1]){ieye(s*1.85,-3,1.4,iris(S,'#ffcf5a'),S,{shut:!aw,open:1});el(s*3.35,-1.5,.85,.5,'#f58fb0b0')}
  shut(0,-1.35,.7,p.arc);pg([.35,-.95,.75,-1.05,.6,-.3],'#fff')})}

function owl(S){const t=S.t,p=ip();battery(S,'#79c2a8');const f=S.chg,hop=f*abs(sin(t*5))*2,x=52,y=B.y-.5-hop,fl=sin(t*15)*f,br=sin(t*1.6)*.18,cream=G.dark?'#fff8ea':'#e9dcc4',cd=G.dark?'#b9a8d8':'#a8937a';
 const g=t%11,st=(a,b,v0,v1)=>lerp(v0,v1,ease(clamp((g-a)/(b-a))));const yaw=g<2?st(.8,1.1,0,1):g<4?st(3,3.3,1,-1):g<6.5?st(5.6,5.9,-1,0):st(7.6,8.9,0,TAU);
 at(x,y,0,.92,()=>{ink(-2,4,h=>pg([-1.9,-2,1.9,-2,1.3,2.6,0,3.4,-1.3,2.6],h));
  ink(-12,0,h=>{el(0,-4.6,4.7,4.7+br,h);el(0,-7,4,3.6,h)});
  c.beginPath();c.ellipse(0,-3.9,3.1,3.6+br,0,0,TAU);c.fillStyle=cream;c.fill();for(const[a,b]of[[-1.4,-5],[0,-4.6],[1.4,-5],[-.75,-3.3],[.75,-3.3],[0,-2]])shut(a,b,.5,cd);
  for(const s of[-1,1])ink(-9,0,h=>{const w=lerp(5.2,12,f),wy=lerp(-1,-7-fl*4.5,f);c.beginPath();c.moveTo(s*3,-8);c.quadraticCurveTo(s*w*lerp(1.12,.7,f),lerp(-7,-10.5-fl*3,f),s*w*lerp(.86,1,f),wy);c.quadraticCurveTo(s*w*.8,lerp(0,-3.6-fl*2,f),s*w*.66,lerp(-.5,-3.8-fl*1.6,f));c.quadraticCurveTo(s*w*.55,lerp(-.4,-1.8-fl,f),s*w*lerp(.52,.4,f),lerp(-1.6,-2.4-fl*.6,f));c.quadraticCurveTo(s*3,-3,s*3,-8);c.closePath();c.fillStyle=h;c.fill()});
  for(const s of[-1,1])for(const o of[1,1.9])el(s*o,-.1,.55,.65,'#f0a13a');
  const nod=S.low*(1+sin(t*.9))*.7;at(0,-10.6+nod,sin(t*.7)*.06+S.low*.1,1,()=>{ink(-6,4,h=>{for(const s of[-1,1]){c.beginPath();c.moveTo(s*.8,-3);c.quadraticCurveTo(s*3,-3.6,s*5,-5.9);c.quadraticCurveTo(s*5.2,-3,s*4.2,-.6);c.closePath();c.fillStyle=h;c.fill()}el(0,0,4.9,4,h)});
   const fc=cos(yaw),ox=sin(yaw)*2.7;if(fc>.08){for(const s of[-1,1])el(ox+s*1.75*fc,.2,2.3*fc,2.5,cream);for(const s of[-1,1])c.save(),c.translate(ox+s*1.8*fc,.1),c.scale(max(.35,fc),1),ieye(0,0,1.5,iris(S,'#ffb63d'),S,{open:1,shut:S.low>.5&&s<0,per:4.3}),c.restore();
    c.beginPath();c.moveTo(ox-.65*fc,1.1);c.lineTo(ox+.65*fc,1.1);c.lineTo(ox,2.6);c.closePath();c.fillStyle='#f0a13a';c.fill();for(const s of[-1,1])el(ox+s*3.1*fc,1.9,.6*fc,.4,'#f58fb0b0')}
   else for(const[a,b]of[[-1.5,-.6],[1.5,-.6],[0,.4]])shut(a,b,.7,p.soft)})})}

function mouse2(S){const t=S.t,p=ip();S.m=(S.m||0)+S.dt/lerp(3-S.chg*1.1,5,S.low);const sp=[[34,B.y,0],[B.x+B.w-10,B.y+B.h,PI],[44,B.y,0],[52,B.y,0],[36,B.y+B.h,PI]],i=floor(S.m)%5,u=S.m%1,[x,y,a]=sp[i],[x2,y2,a2]=sp[(i+2)%5],e=clamp(u/.16),up=(1-(1-e)**3)*(1-ease(clamp((u-.82)/.1)))+sin(e*PI)*.1,out=up*lerp(1,.68,S.low),hold=ease(clamp((u-.1)/.06))*(1-ease(clamp((u-.8)/.05)));
 at(x2,y2,a2,1,()=>{const w=sin(t*5)*1.8;ln([0,3,w*.3,-3*up,w,-5*up,-w*1.2+1,-9.5*up+1],1,'#f09bb0')});
 const lk=u>.25&&u<.7?sin((u-.25)*14):0;
 at(x,y,a,1,()=>{c.translate(sin(t*30)*S.low*.2,9-out*15);
  ink(-7,8,h=>{for(const s of[-1,1])el(s*3.7,-3.3,3.1,3.2,h);el(0,0,4.5,3.9,h);el(0,1.4,4.7,3,h);el(0,7,4.4,5,h)});
  el(0,7.4,2.9,4,p.soft);for(const s of[-1,1])at(s*3.75,-3.2,s*pulse(t,1.9,.25)*.25,1,()=>el(0,0,2,2.15,'#f7b3c2'));
  el(lk*.4,1.9,2.6,1.7,p.soft);for(const s of[-1,1]){ieye(s*1.85+lk*.4,-.2,1.15,S.low>.5?'#ff9f90':'#8fd8ff',S,{lk:lk*.3,per:2.6});el(s*3.5,1.5,.85,.55,'#f58fb0b0');for(const o of[0,1])ln([lk*.4+s*1.7,1.9+o*.5,s*5.8,1.4+o*1.4+sin(t*18)*.15],.25,p.soft)}
  el(lk*.6,1.1+sin(t*18)*.1,.7,.52,'#ff8fa8');shut(lk*.5,2.2,.45,'#2b2740');if(S.chg>.3){c.globalAlpha=S.chg;bolt(0,4.6+sin(t*18)*.25,.7,'#ffb300');c.globalAlpha=1}});
 battery(S,'#e3a3b0');
 // paws grip the rim in front of the battery
 at(x,y,a,1,()=>{for(const s of[-1,1])if(hold>.02){el(s*3,.2,1.35*hold,1*hold,p.a);for(const o of[-.6,0,.6])ln([s*3+o,.4,s*3+o,.9],.25,p.line)}})}

/* ---------- MORE PIXEL ---------- */
const zz=(x,y,t)=>{const q=(t*.5)%1;px.globalAlpha=1-q;const k=G.dark?'#d9d6ea':'#5a5670';const X=sn(x+q*3),Y=sn(y-q*4);dotp(X,Y,k,4,1);dotp(X+2,Y+1,k);dotp(X+1,Y+2,k);dotp(X,Y+3,k,4,1);px.globalAlpha=1};
const FROG=['..oo...oo...','.oWWo.oWWo..','.oWWoooWWoo.','oggggggggggo','oggkkkkkkggo','ogllllllllgo','oGGllllllGGo','oooo.oo.oooo'];
const frog=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5;pbat(S,'#7ed26d');const per=ch?.9:1.7,n=floor(t/per),q=(t/per)%1,go=!lo&&q<.4,seq=i=>{const m=((i%6)+6)%6;return m<4?m:6-m},a=seq(n),b=seq(n+1),k=go?q/.4:1,x=26+lerp(a,b,k)*7.5,h=go?sin(k*PI)*5:0,y=B.y-8-h+(lo?1:0),f=b<a;
 const fx=43+sin(t*1.3)*15,fy=9.5+sin(t*3.1)*1.5,d=Math.abs(fx-(x+6)),lick=!lo&&!go&&d<13&&q>.5&&q<.68;
 spr(FROG,{o:'#24613a',g:'#6fcf6a',G:'#4fae58',l:'#d9f7b4',W:'#fff',k:'#24613a'},x,y,f);
 const e=f?1:0;for(const i of[2,7]){const X=sn(x)+(f?10-i:i);if(lo||t%3.3<.13)dotp(X,y+1,'#6fcf6a',2,2);else dotp(X+(fx>x+6?1:0),y+1,'#1c2b22',1,2)}
 dotp(sn(x)+1+e,y+4,'#ff9fae');dotp(sn(x)+9+e,y+4,'#ff9fae');
 if(lick)for(let i=0;i<=8;i++)dotp(lerp(x+6,fx,i/8),lerp(y+4,fy,i/8),'#ff6f91');
 if(lo)zz(x+11,y-1,t);else if(!lick){const w=floor(t*14)%2;if(ch){dotp(fx,fy-1,'#ffd23f',2,1);dotp(fx-1,fy,'#ffd23f',3,1);dotp(fx-1,fy+1,'#ffb300',1,1)}else{dotp(fx,fy,G.dark?'#e8e5f5':'#2b2838');dotp(fx-1,fy-1+w,'#a9c6ff');dotp(fx+1,fy-1+w,'#a9c6ff')}}});
const PENG=['...oooo...','..obbbbo..','.obbbbbbo.','.obWWWWbo.','.obWWWWbo.','.obWyyWbo.','oobWWWWboo','obbWWWWbbo','obbWWWWbbo','.obWWWWbo.','..oooooo..'],SLIDE=['.........ooo..','..oooooobbbbo.','.obbbbbbbbbbbo','obbbbbbbbbWWyy','yobWWWWWWWWWo.','y.ooooooooooo.'];
const penguin=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5,P={o:G.dark?'#2f4478':'#1d2744',b:'#4a68b0',W:'#fff',y:'#ffae3d'};pbat(S,'#7cc4ff');
 for(let i=0;i<7;i++){const q=(t*(.16+i%3*.05)+i*.37)%1;px.globalAlpha=q>.8?(1-q)*5:1;dotp(24+((i*17+sin(t+i)*2+40)%40),6+q*13,G.dark?'#e4f0ff':'#8fb7ea')}px.globalAlpha=1;
 for(let i=0;i<7;i++)dotp(26+i*5,B.y-1+(i%2),'#eef6ff',4,1);
 if(lo){const s=floor(t*12)%2;spr(PENG,P,38+s,B.y-11);dotp(41+s,B.y-7,'#1d2744',1,1);dotp(44+s,B.y-7,'#1d2744',1,1);dotp(48+s,B.y-9+(t%1)*4,'#6cc7ff',1,2);return}
 const T=ch?3.2:7,q=(t/T)%1,sl=ch||q>.62,dir=ch?(floor(t/T)%2?-1:1):q>.62?-1:1,k=ch?q:sl?(q-.62)/.38:q/.62,e=ease(k),x=dir>0?lerp(23,50,e):lerp(50,23,e);
 if(sl){spr(SLIDE,P,x-(dir>0?0:2),B.y-6,dir<0);const X=sn(x-(dir>0?0:2));dotp(X+(dir>0?9:3),B.y-5,'#fff',2,2);dotp(X+(dir>0?10:3),B.y-5,'#141a2e',1,2);if(sin(k*PI)>.4)for(let i=0;i<4;i++)dotp(X+(dir>0?-1-i*2:14+i*2),B.y-2-(floor(t*16)+i)%3,'#fff')}
 else{const w=floor(t*5)%2;spr(PENG,P,x,B.y-12-w*0+0);const X=sn(x);for(const i of[3,6]){if(t%3.2<.14)dotp(X+i,B.y-8,'#1d2744');else dotp(X+i,B.y-9,'#141a2e',1,2)}dotp(X+2,B.y-7,'#ffb0bd');dotp(X+7,B.y-7,'#ffb0bd');dotp(X+2,B.y-1-w,'#ffae3d',2,1);dotp(X+6,B.y-2+w,'#ffae3d',2,1)}});
const BOT=['.ooooooooo.','osssssssSso','oskkkkkkkso','oskkkkkkkso','oskkkkkkkso','osssssssSso','.ooooooooo.','...osSso...','...ossso...'];
const robot=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5;pbat(S,'#8fa8c9');const w=sin(t*.55),mv=!lo&&!ch&&Math.abs(cos(t*.55))>.25,x=ch?48:lo?36:36+w*12,b=mv?floor(t*7)%2:0,y=B.y-10+(lo?0:-b*0),X=sn(x),o=G.dark?'#737ca6':'#2f3450',f=floor(t*7)%2;
 if(ch){const u='#ffc933';dotp(X+10,B.y-3,o,5,1);for(let i=0;i<8;i++)dotp(X+14+min(i,4),B.y-3+i,o,1,1);dotp(66,B.y+5,o,1,5);const k=(t*2.4)%1;dotp(lerp(66,X+11,k),lerp(B.y+7,B.y-3,k),u,2,2)}
 dotp(X+3,B.y-1,o,2,1);dotp(X+6,B.y-1,o,2,1);if(mv)dotp(X+(f?3:6),B.y-1,G.dark?'#8088a8':'#fff',1,1);
 spr(BOT,{o,s:'#c3cfe6',S:'#eef3ff',k:'#1b2036'},x,y);dotp(X+5,y-2,o,1,2);dotp(X+4,y-3,lo?(t%1<.5?'#ff5d55':'#7a3434'):ch?'#ffd23f':'#ff7a9c',3,2);
 const k=lo?'#ff8a7a':ch?'#8dff9e':'#7be8ff',l=mv?(cos(t*.55)>0?1:-1):0;
 if(lo){dotp(X+3,y+3,k,2,1);dotp(X+6,y+3,k,2,1);zz(X+11,y-1,t)}else if(ch){for(const i of[2,6]){dotp(X+i,y+3,k);dotp(X+i+1,y+2,k);dotp(X+i+2,y+3,k)}dotp(X+4,y+4,k,3,1)}else if(t%3<.13){dotp(X+3,y+3,k,2,1);dotp(X+6,y+3,k,2,1)}else{dotp(X+3+l,y+2,k,1,2);dotp(X+7+l,y+2,k,1,2);dotp(X+5+l,y+4,k,1,1)}
 if(!lo){const h=ch?floor(t*8)%2:0;dotp(X+1,y+7-h*2,o,2,1);dotp(X+8,y+7-(t%5<1&&!ch?2+floor(t*6)%2:h*2),o,2,1)}});
const WISP=['...oooo...','..owwwwo..','.owwwwwwo.','owwwwwwwwo','owwwwwwwwo','owwwwwwwwo','owwwwwwwwo','owwwwwwwwo'];
const wisp=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5,a=t*(ch?1.5:.62),x=43+sin(a)*17-5,y=lo?41+sin(t)*1:25.5+clamp(cos(a*2)*2.2,-1,1)*16.5+sin(t*2.2),X=sn(lo?38:x),Y=sn(clamp(y,8,46)),P=ch?{o:'#d99a1e',w:'#fff1b8'}:{o:G.dark?'#9d8ff0':'#7566cf',w:'#f4f0ff'};
 if(ch)for(let i=0;i<8;i++){const q=(t*1.1+i/8)%1;px.globalAlpha=1-q;dotp(X+5+cos(i*2.4)*(5+q*7),Y+5+sin(i*2.4)*(5+q*7),'#ffc933',q<.5?2:1,q<.5?2:1)}
 px.globalAlpha=lo?.4+.25*sin(t*3):1;spr(WISP,P,X,Y);for(let i=0;i<3;i++){const u=(i+floor(t*5))%3;dotp(X+i*3,Y+8,P.o,1,2);dotp(X+1+i*3,Y+8,P.w,2,u?1:2);dotp(X+1+i*3,Y+9+(u?0:1),P.o,2,1)}dotp(X+9,Y+8,P.o,1,2);
 const l=cos(a)>0?1:0;if(lo||t%3.7<.14){dotp(X+2+l,Y+5,'#2b2348',2,1);dotp(X+6+l,Y+5,'#2b2348',2,1)}else{for(const i of[2,5]){dotp(X+i+l,Y+3,'#2b2348',2,3);dotp(X+i+l,Y+3,'#fff')}}
 dotp(X+1,Y+6,'#ffb0d0',2,1);dotp(X+7,Y+6,'#ffb0d0',2,1);if(ch)dotp(X+4,Y+6,'#2b2348',2,1);px.globalAlpha=1;pbat(S,'#a79bf2')});
const SUBM=['.......oooooo.......','.......oyyyyo.......','..oooooyyyyyyoooo...','.oyyyyyyyyyyyyyyyo..','oyYYyyyyyyyyyyyyyyo.','oyyyyyyyyyyyyyyyyyo.','odddddddddddddddddo.','.odddddddddddddddo..','..ooooooooooooooo...'];
const submarine=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5;pbat(S,'#58c3e8');const a=t*(ch?.8:.35),L=cos(a)<0,x=sn(33+sin(a)*(lo?2:12)),y=sn(42+sin(t*1.4)*.9+S.low*7),m=i=>x+(L?19-i:i),dm=(i,j,f,w=1,h=1)=>dotp(L?x+20-i-w:x+i,y+j,f,w,h),o='#7a4a14';
 for(let i=3;i<18;i++)dotp(4+i*4+floor(t*2)%2,58+(i%2),G.dark?'#5b8fd8':'#7fb2ee',3,1);
 if(!lo){dm(10,-3,'#5b6480',1,3);dm(10,-3,'#5b6480',3,1);dm(13,-3,'#9fe4ff',1,1)}
 const w=floor(t*(ch?22:lo?2:9))%2;dm(-1,3+w,'#8892ad',1,4-w*2);dm(-2,w?4:3,'#b9c2d8',1,w?2:4);
 spr(SUBM,{o,y:'#ffcf3f',Y:'#fff0a8',d:'#f0a52c'},x,y,L);
 pel(m(13.5)+.5,y+5,3.2,2.9,o);pel(m(13.5)+.5,y+5,2.3,2,'#a9ecff');const e=sn(m(13.5));if(lo||t%3.1<.13){dotp(e-1,y+5,'#1f3348');dotp(e+1,y+5,'#1f3348')}else{dotp(e-1,y+4,'#1f3348',1,2);dotp(e+1,y+4,'#1f3348',1,2)}
 dm(4,4,o,3,3);dm(5,5,ch?'#fff3b0':'#a9ecff');dm(8,1,'#fff0a8',2,1);
 if(ch)for(let j=0;j<8;j++)for(let i=-j/2;i<j/2+1;i++)if((sn(i)+j)%2)dm(19+j,5+sn(i),'#ffe27a99');
 for(let i=0;i<(ch?6:lo?1:3);i++){const q=(t*(.5+i*.07)+i*.31)%1;px.globalAlpha=1-q*.6;const X=m(-2)+(L?1:-1)*q*8+sin(t*3+i)*1.5;dotp(X,y+4-q*(y+4-B.y-B.h-1),G.dark?'#bfe8ff':'#5fb4e8',i%2+1,i%2+1)}px.globalAlpha=1});
const WIZ=['......oo...','.....opPo..','....oppPo..','...oppppPo.','.oooooooooo','..offffffo.','..offffffo.','..oWWWWWWo.','.opWWWWWWpo','.oppWWWWppo','.oppppppppo'];
const wizard=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5;pbat(S,'#a98bf5');const cyc=t%4.4,cast=ch||(!lo&&cyc>2.6),b=!lo&&!cast?floor(t*2)%2:0,X=26,y=B.y-11,o='#33235e',star='#ffd94a';
 spr(WIZ,{o,p:'#7a5be0',P:'#a78cf7',f:'#ffd9b8',W:'#fff'},X,y);dotp(X+5,y+3,star);dotp(X+4,y+9,star);dotp(X+3,y+4,'#ffd94a',6,1);
 for(const i of[4,7]){if(lo||t%3.5<.14)dotp(X+i,y+6,o);else if(cast){dotp(X+i,y+5,o,1,1)}else dotp(X+i,y+5,o,1,2)}dotp(X+3,y+7,'#ffb0a0');dotp(X+8,y+7,'#ffb0a0');dotp(X+5,y+7,'#ffb48f',2,1);
 const up=cast?-2:b,sx=X+13;for(let j=0;j<9;j++)dotp(sx,B.y-9+j+(cast?up:0),'#8a5a34');dotp(sx-2,B.y-5+up,'#7a5be0',3,2);const orb=lo?'#6b6680':ch?'#ffd23f':cast?'#7dffd8':'#8fd8ff';dotp(sx-1,B.y-11+up,orb,3,3);dotp(sx-1,B.y-11+up,'#fff');
 if(lo){zz(X+12,y-1,t);return}
 if(cast)for(let i=0;i<(ch?14:8);i++){const q=(t*(ch?1.1:.8)+i*.137)%1,tx=46+(i*7)%15,ty=B.y+6;const xx=lerp(sx+1,tx,q),yy=lerp(B.y-11,ty,q*q)-sin(q*PI)*3,f=['#ffd23f','#ff8fd0','#7dffd8','#a9c6ff'][i%4];if(yy<7)continue;if(i%3==0&&q<.75){dotp(xx,yy-1,f,1,3);dotp(xx-1,yy,f,3,1)}else dotp(xx,yy,f)}
 else if(cyc<2.2){const q=(t*.8)%1;px.globalAlpha=1-q;dotp(sx+2+q*3,B.y-11-q*2,star);px.globalAlpha=1}});
const ENG=['ooooo..dddd..','orrro...dd...','obbro...dd...','obbroooorrro.','orrrrrrrrrrro','orrrrrrrrryyo','odddddddddddo','.oWo.oWo.oWo.'],WAG=['oooooooo','occcccco','occcccco','oooooooo','.oWooWo.'];
const train=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5;pbat(S,'#ff8f7a');const n=lo?1:ch?3:max(1,Math.ceil(S.lvl/34));S.d=(S.d??30)+S.dt*lerp(ch?26:12,0,S.low);const L=13+n*9,span=40+L,q=lo?34:23+(S.d%span),x=sn(q)-(lo?0:0),base=B.y-8,real=px.fillRect;
 const cl=(rows,pal,X,Y)=>rows.forEach((r,j)=>[...r].forEach((k,i)=>{if(pal[k]&&X+i>=27&&X+i<60)dotp(X+i,Y+j,pal[k])}));
 const mv=floor(S.d*.7)%2,j=!lo&&floor(S.d*.35)%4==0?-1:0,o=G.dark?'#7d3148':'#4a1f2c';
 cl(ENG,{o,r:'#ef5d5d',b:'#a9ecff',y:'#ffe27a',d:'#b93f4a',W:mv?'#fff':'#c9c6d8'},x-13+(lo?13:0),base+j*0);const ex=x-13+(lo?13:0);
 if(ex+8>=27&&ex+11<60){const s=lo||t%3<.13;dotp(ex+7,base+4+(s?1:0),'#2a1220',1,s?1:2);dotp(ex+10,base+4+(s?1:0),'#2a1220',1,s?1:2);dotp(ex+8,base+6,'#ffb0b0',2,1)}
 for(let i=0;i<n;i++){const X=ex-9*(i+1),f=['#ffc24a','#5fc98f','#6ea8ff'][i];cl(WAG,{o,c:f,W:mv?'#c9c6d8':'#fff'},X,base+3);if(X+5<60&&X>=26){dotp(X+2,base+2,'#ffe27a',2,2);dotp(X+5,base+2,ch?'#ffd23f':'#fff3b0',1,2)}if(X+8>=27&&X+8<60)dotp(X+8,base+6,o)}
 for(const X of[22,57]){const g='#8d8aa3',d='#6d6a86';dotp(X+2,B.y-12,g,4,1);dotp(X+1,B.y-11,g,6,1);dotp(X,B.y-10,g,8,10);dotp(X+2,B.y-11,'#c3c0d6',3,1);for(let i=0;i<4;i++)dotp(X+(i%2?4:1),B.y-9+i*2,d,3,1);dotp(X==22?X+6:X,B.y-8,'#2c2940',2,8)}
 if(!lo)for(let i=0;i<4;i++){const p=(t*(ch?1.8:.9)+i*.25)%1,X=ex+8-p*(ch?12:7);if(X<28||X>58)continue;px.globalAlpha=(1-p)*.9;dotp(X,base-1-p*4,G.dark?'#e4e1f2':'#a5a1b8',p>.4?3:2,p>.4?3:2)}else zz(ex+10,base-3,t);px.globalAlpha=1});
const CRAB=['.o.ooooooo.o.','.oorrRRrrroo.','..orrrrrrro..','..orrrrrrro..','...ooooooo...'];
const crab=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5;pbat(S,'#ff9b7a');const v=ch?1.5:.6,x=lo?37:36.5+sin(t*v)*13,X=sn(x),st=!lo&&Math.abs(cos(t*v))>.3?floor(t*9)%2:0,y=B.y-6+(lo?1:0),o='#7d2436',r='#ff6f61',R='#ffa08e';
 for(let i=0;i<3;i++){dotp(X+2+i*1-(st^i%2),y+5-(lo?1:0),o);dotp(X+9+i*1+(st^i%2)-0,y+5-(lo?1:0),o)}
 spr(CRAB,{o,r,R,l:'#ffd9c4'},X,y);
 const claw=(cx,fl,open,up)=>{const Y=y-4-up,f=fl?-1:1;dotp(cx-1,Y,o,4,4);dotp(cx,Y+1,r,2,2);dotp(cx,Y,open?'#0000':r);if(open){dotp(cx,Y+1,R);dotp(cx+(fl?0:1),Y,r)}else dotp(cx,Y,R,2,1);for(let j=Y+4;j<y+1;j++)dotp(cx,j,o,2,1)};
 const c1=floor(t*4)%4==0,c2=floor(t*4)%4==2,u=ch?2+floor(t*6)%2:lo?-2:0;claw(X,0,c1,u);claw(X+11,1,c2,ch?u:u);
 for(const i of[4,8]){dotp(X+i,y-1,o);if(lo||t%3.3<.13)dotp(X+i-1,y-2,o,3,1);else{dotp(X+i-1,y-4,o,3,3);dotp(X+i-1,y-4,'#fff',2,3);dotp(X+i,y-3,'#22131c',1,2)}}
 dotp(X+3,y+2,'#ffb8c0');dotp(X+9,y+2,'#ffb8c0');dotp(X+5,y+2,o);dotp(X+6,y+3,o);dotp(X+7,y+2,o);
 if(ch){const g=floor(t*8)%2?'#ffd23f':'#ffb300',by=y-10;dotp(X+6,by+1,g,3,1);dotp(X+5,by+2,g,3,1);dotp(X+4,by+3,g,5,1);dotp(X+6,by+4,g,2,1);dotp(X+5,by+5,g,2,1)}
 else if(lo)zz(X+13,y-3,t);else{const q=(t*.7)%1;px.globalAlpha=1-q;dotp(X+6+sin(t*4),y-3-q*5,G.dark?'#bfe8ff':'#5fb4e8',2,2);px.globalAlpha=1}});

/* ---------- NATURE ---------- */
const hash=i=>{const v=sin(i*127.1+3.7)*43758.5;return v-floor(v)};
const bez=(p,k)=>{const q=1-k,f=i=>q*q*q*p[i]+3*q*q*k*p[i+2]+3*q*k*k*p[i+4]+k*k*k*p[i+6];return[f(0),f(1)]};
const petal=(x,y,r,s,f)=>at(x,y,r,s,()=>{c.beginPath();c.moveTo(0,1.5);c.bezierCurveTo(-1.7,.4,-1.3,-1.4,-.35,-1.5);c.lineTo(0,-1.1);c.lineTo(.35,-1.5);c.bezierCurveTo(1.3,-1.4,1.7,.4,0,1.5);c.fillStyle=f;c.fill()});
function flower(x,y,s,r,a){at(x,y,r,s,()=>{for(let i=0;i<5;i++)at(sin(i*TAU/5)*1.25,-cos(i*TAU/5)*1.25,i*TAU/5,.92,()=>petal(0,0,0,1,a));el(0,0,.62,.62,'#e0527f');el(0,0,.28,.28,'#ffe08a')})}
function tide(S){const t=S.t,f=S.chg,lo=S.low,l=S.lvl/100;battery(S,'#4db8f0',{fill:false,text:false});
 const wy=lerp(B.y+B.h-5,B.y+3.4,l),sea=lo>.5?'#ff7b6e':f>.5?'#38cf9a':'#3fa9ee',W=(x,o,a)=>wy+sin(x*.32+t*(2+f*2)+o)*a+sin(x*.17-t*1.3+o)*a*.6;
 c.save();rr(B.x+1.5,B.y+1.5,B.w-3,B.h-3,4.2);c.clip();for(const[o,a,k,d]of[[2,1,sea+'70',-1.2],[0,.9,sea,0]]){c.beginPath();c.moveTo(B.x,B.y+B.h);for(let x=B.x;x<=B.x+B.w;x+=2)c.lineTo(x,W(x,o,a)+d);c.lineTo(B.x+B.w,B.y+B.h);c.closePath();c.fillStyle=k;c.fill()}
 for(let i=0;i<6;i++){const q=(t*(.25+f*.4)+hash(i))%1;c.globalAlpha=.6*(1-q);el(28+hash(i+4)*30+sin(t*2+i),B.y+B.h-2-q*(B.y+B.h-2-wy),.6,.6,'#fff')}c.globalAlpha=1;c.restore();
 const per=lerp(5,2.4,f>.5?1:0),q=(t%per)/2;if(lo<.5&&q<1){const x=lerp(27,59,q),y=B.y+4-sin(q*PI)*14.5,r=lerp(-.95,.95,q);c.save();c.beginPath();c.rect(0,0,90,B.y+1);c.clip();at(x,y,r,.92,()=>{
   c.beginPath();c.moveTo(-6,0);c.bezierCurveTo(-3.4,-3.6,2.6,-4.2,6,-.6);c.bezierCurveTo(6.6,1.6,1,3,-6,0);c.fillStyle=lg3('#6f9fe6','#4b78c9');c.fill();c.beginPath();c.moveTo(5.8,.1);c.bezierCurveTo(4,2,0,2,-2.6,1);c.bezierCurveTo(0,.6,3,.8,5.8,.1);c.fillStyle='#e8f2ff';c.fill();pg([-5.6,0,-8.4,-2.2,-7.4,0,-8.2,2],'#4b78c9');pg([-.4,-3,-1.6,-4.9,1.4,-3.1],'#4b78c9');eye(3.8,-.9,.62,t,{c:'#17243f'});el(3,.4,.6,.4,'#ff9fb080')});c.restore();
  for(const[X,k]of[[28,q*4],[58,(q-.78)*4.5]])if(k>0&&k<1)for(let i=0;i<5;i++)el(X+(i-2)*k*3.2,B.y-1-sin(k*PI)*(4-abs(i-2)),.75*(1-k*.5),.75,'#8fd4ff')}
 const bx=31,by=W(bx,0,.9),tl=lo>.5?.35:(W(bx+2,0,.9)-W(bx-2,0,.9))*.25;at(bx,by,tl,.9,()=>{ln([0,-.8,0,-8.6],.6,'#8a5a3c');pg([.7,-8.2,.7,-2,5,-2.2],lo>.5?'#d9cfd6':'#fff');pg([-.6,-7,-.6,-2,-3.2,-2.2],'#ff8a70');pg([-4.4,-1.2,4.6,-1.2,3,1.4,-3,1.4],'#c8693f');ln([-4,-1.1,4.3,-1.1],.7,'#ffd9a0')});
 label(S,B.x+B.w/2+2.5)}
const lg3=(a,b)=>{const g=c.createLinearGradient(0,-4,0,3);g.addColorStop(0,a);g.addColorStop(1,b);return g};

// fine pixel art: painted into a grid of half-unit cells, then kept as rows of colour so a still picture costs almost nothing
const GQ=.5,grid=(w,h)=>({w,h,d:Array(w*h).fill('')}),gput=(g,x,y,f)=>{if(x>=0&&y>=0&&x<g.w&&y<g.h)g.d[y*g.w+x]=f};
const goval=(g,x,y,rx,ry,f,ok)=>{for(let j=floor(y-ry);j<=y+ry;j++)for(let i=floor(x-rx);i<=x+rx;i++)if(((i+.5-x)/rx)**2+((j+.5-y)/ry)**2<=1&&(!ok||ok(i,j)))gput(g,i,j,f)};
const gleaf=(g,x,y,n,a,w,f)=>{for(let i=0;i<=n*2;i++){const v=i/(n*2),b=a+v*(cos(a)>0?.9:-.9),r=w*sin(PI*min(1,v*.85+.15));x+=cos(b)*.5;y+=sin(b)*.5;goval(g,x,y,max(.6,r),max(.6,r),f)}};
const gpic=g=>{let a=g.w,b=g.h,e=0,f=0;for(let j=0;j<g.h;j++)for(let i=0;i<g.w;i++)if(g.d[j*g.w+i]){a=min(a,i);b=min(b,j);e=max(e,i+1);f=max(f,j+1)}if(e<=a)return{w:0,h:0};const w=e-a,h=f-b,d=[];for(let j=b;j<f;j++)for(let i=a;i<e;i++)d.push(g.d[j*g.w+i]);
 if(c.keepTile)return{w,h,x:a,y:b,id:c.keepTile(w,h,d)};const k=document.createElement('canvas');k.width=w;k.height=h;const q=k.getContext('2d');d.forEach((f,i)=>{if(f){q.fillStyle=f;q.fillRect(i%w,floor(i/w),1,1)}});return{w,h,x:a,y:b,k}};
// draws a kept picture, or a short list of [x,y,width,colour] rows, on the half-unit grid
const gshow=(o,x,y)=>{x=sn(x)/GQ;y=sn(y)/GQ;if(o.w===0)return;if(o.w){x=(x+o.x)*GQ;y=(y+o.y)*GQ;if(c.tile)c.tile(o,x,y,GQ);else{c.imageSmoothingEnabled=false;c.drawImage(o.k,x,y,o.w*GQ,o.h*GQ)}return}const e=BAR?.2:.04;for(const[i,j,n,f]of o){c.fillStyle=f;c.fillRect((x+i)*GQ,(y+j)*GQ,n*GQ+e,GQ+e)}};
const GC={},gkeep=(id,k,make)=>{k=k+'|'+G.dark;const m=GC[id]||(GC[id]=new Map());let v=m.get(k);if(!v){if(m.size>150){if(c.dropTile)for(const q of m.values())if(q.id)c.dropTile(q.id);m.clear()}m.set(k,v=gpic(make()))}return v};
const mixh=(a,b,k)=>'#'+[1,3,5].map(i=>round(lerp(parseInt(a.substr(i,2),16),parseInt(b.substr(i,2),16),k)).toString(16).padStart(2,'0')).join('');
// sunflower head: a back row of orange petals, a front row of yellow ones, a seedy middle
const bloom=(R,sx,rot,lo)=>gkeep('bloom',[R,sx,rot,lo]+'',()=>{const n=ceil2(R)+2,g=grid(n*2,n*2),P=lo?['#b8741f','#dba02c','#6b3a22','#4a2618','#8f5226']:['#ff9500','#ffd60a','#a5562a','#6b3322','#c9743a'],N=11;
 for(let j=0;j<n*2;j++)for(let i=0;i<n*2;i++){const x=(i+.5-n)/sx,y=j+.5-n,r=hypot(x,y),a=atan2(y,x)+rot,p=o=>{const u=abs(((a+o)*N/TAU%1+1)%1-.5)*2;return R*(.5+.5*(1-u)**.62)};
  let f='';if(r<p(.29)*.93)f=P[0];if(r<p(0))f=r<R*.52||(y>R*.12&&abs(((a*N/TAU)%1+1)%1-.5)>.3)?P[0]:P[1];if(r<R*.4)f=P[2];if(r<R*.4&&y<-R*.12&&x>-R*.2)f=P[4];if(hypot(x+R*.03,y-R*.05)<R*.22)f=P[3];if(f)gput(g,i,j,f)}return g});
const ceil2=v=>floor(v)+1;
const BEE=['..ww.ww.','..wwww..','.kykyyo.','kykykyey','.kykyyo.'];
// x, y, radius and depth of each puff, back to front; the bank leans down to the right
const PUFF=[[[47,13.2,4.6],[52,11.4,4.4],[56.4,15.4,4],[42.2,17.4,4.2]],[[49.6,18,5],[59.4,20,3.8],[38.4,22,3.6],[45,23.4,4.8],[54.4,22.4,4.6]],[[61,27.6,4],[56.4,29.6,4.6],[40,30.4,4.2],[48.6,29,5],[33.4,35,3.8],[45,35.6,5],[54,35.6,5],[61,35.4,4]]];
function sunny(S){const t=S.t,f=S.chg,lo=S.low>.5,l=S.lvl/100,dk=G.dark,ch=f>.5,st=floor(t*(f>.5?5:2.5))%48;
 const sky=lo?['#33276b','#5b3486','#a8487f','#ef7f62']:['#1b5fea','#1e78fb','#2b93ff','#6cbcff'],cl=lo?['#8b5aa6','#dd8a9e','#ffd2ae']:f>.5?['#7fb0e2','#c4dce6','#fff4cc']:['#7badde','#bbd6e2','#fff1cf'];
 // the sun comes up behind the cloud while charging
 if(f>.05){const sy=lerp(20,11.5,f),k=floor(t*4)%2;gshow(gkeep('sun',k,()=>{const g=grid(30,30);for(let i=0;i<8;i++){const a=i*TAU/8+k*PI/8;for(let r=10;r<(i%2?12.5:14);r+=.5)goval(g,15+cos(a)*r,15+sin(a)*r,.8,.8,'#ffc93c')}goval(g,15,15,8,8,'#ffb52e');goval(g,15,15,7,7,'#ffd84a');goval(g,16,14,4.6,4.6,'#ffeb8a');return g}),60.5-7.5,sy-7.5)}
 // sky, cloud, case and number: one picture, repainted only when something in it changes
 view(S,'sky',[st,lo,ch]+'',lo?'#2c1c55':'#123a94',(g,inn,ok)=>{const x0=51,x1=121,y0=43,y1=73;
  for(let j=y0;j<y1;j++)for(let i=x0;i<x1;i++)if(inn(i,j)){const v=(j-y0)/(y1-y0);gput(g,i,j,j==y0+7||j==y0+16||j==y0+25?sky[min(3,floor(v*4)+(j%2?0:1))]:sky[v<.27?0:v<.55?1:v<.85?2:3])}
  const grow=lerp(.5,1,clamp(l*1.15)),a=st/48*TAU;PUFF.forEach((row,n)=>{const P=row.map(([x,y,r],i)=>{const q=y<21?grow:1;y=21+(y-21)*q;r*=y<21?lerp(.72,1,grow):1;i+=n*5;return[(x+sin(a+i*1.7)*.35)*2,(y+cos(a+i*2.3)*.3)*2,r*2]});
   if(!G.dark)for(const[x,y,r]of P)if(y<44)goval(g,x,y,r+.9,r+.9,lo?'#c77f9d':'#a3c6e0',ok);for(const[x,y,r]of P)goval(g,x,y,r,r,cl[0],ok);for(const[x,y,r]of P)goval(g,x+r*.14,y-r*.12,r*.86,r*.86,cl[1],ok);for(const[x,y,r]of P)goval(g,x+r*.24,y-r*.2,r*.76,r*.78,cl[2],ok);
   P.forEach(([x,y,r],i)=>{if((i+n)%2){goval(g,x-r*.3,y+r*.4,r*.42,r*.24,cl[1],ok);goval(g,x-r*.42,y+r*.52,r*.34,r*.2,cl[0],ok)}})});});
 // sunflowers: stems first, then the hedge, then the heads that lean over it
 const nod=(o,a)=>sin(t*(f>.5?3.2:1.3)+o)*a*(lo?.35:1),gn=lo?['#4f6b35','#7d8f45','#a9a856']:['#2f9152','#58b848','#93d653'];
 const stem=(x,y,X,Y,w)=>{const m=round(abs(y-Y)/GQ),P=i=>round(lerp(x,X,(i/m)**2)/GQ)*GQ,Q=i=>round((y+(Y-y)*i/m)/GQ)*GQ;for(let i=0;i<=m;){let k=i;while(k<m&&P(k+1)==P(i))k++;const p=P(i),a=Q(k),h=Q(i)-a+GQ+.2;c.fillStyle=gn[1];c.fillRect(p-w/2,a,w,h);c.fillStyle=gn[2];c.fillRect(p+w/2-.5,a,.5,h);i=k+1}};
 const leafy=(id,a)=>gkeep('leaf',[id,a,lo]+'',()=>{const g=grid(24,16),d=id?-1:1;gleaf(g,12,8,9,d>0?-.55+a*.1:PI+.55-a*.1,2.1,gn[0]);gleaf(g,12,7,8,d>0?-.55+a*.1:PI+.55-a*.1,1.1,gn[1]);gleaf(g,12+d*2,6,4,d>0?-.4:PI+.4,.6,gn[2]);return g});
 const dr=lo?1:0,h1=[28.6+nod(0,.75)-dr*2.6,13.8+dr*3.2+abs(nod(0,.3))],h2=[19.6+nod(1.4,.6)-dr*1.4,25+dr*4],h3=[61.5+nod(2.6,.5)+dr,36+dr*1.6],h4=[34.6+nod(4,.4),39.6+dr];
 stem(28.6,40,h1[0]+dr*1.4,h1[1]+(dr?-1.5:2),1.5);stem(22.4,41,h2[0],h2[1]+2,1.5);const lw=round(nod(2,1.4));gshow(leafy(1,lw),28.4-6,24-4+dr);gshow(leafy(0,lw),28.8-6,20.5-4+dr);gshow(leafy(1,-lw),22-6,34-4);
 const hp=round(sin(t*(f>.5?2.6:1.1))*2);gshow(gkeep('hedge',[hp,lo]+'',()=>{const g=grid(104,30),K=lo?['#2b3a33','#3f5236','#647040','#8f9150']:['#21504c','#2a7350','#35965a','#5cbd48'],top=i=>9+sin(i*.21)*1.6+sin(i*.47+2)*1.2+(abs(i-50)<27?1.6:0)+max(0,abs(i-50)-38)*.35;
  for(let i=3;i<101;i++)for(let j=round(top(i));j<min(22,20+sin(i*.8)*1.6-max(0,abs(i-52)-38)*.5);j++)gput(g,i,j,K[0]);
  for(const[row,k,m]of[[8,1,27],[5,2,25],[2,1,21],[0,2,24],[0,3,15],[5,3,11]])for(let q=0;q<m;q++){const x=5+(q+hash(q+row*9+k))*(94/m),y=top(x)+row+hash(q*3+k)*2-.4,d=hash(q*7+row+k)>.5?1:-1;if(y>19)continue;gleaf(g,x,y,3.2+hash(q+k)*2,(d>0?-.45:PI+.45)+hp*.07*(hash(q)>.5?1:-1),k==3?.75:1.15,K[k])}return g}),17,31);
 const head=([x,y],R,sx,o)=>{const r=round(nod(o+1,1.6))/12+(dr?.5:0),b=bloom(R,sx,r,lo),m=ceil2(R)+2;gshow(b,x-m*GQ,y-m*GQ)};
 head(h4,6.6,.9,3);head(h3,8.2,.82,2);head(h2,8.6,.74,1);head(h1,11.2,1,0);
 // petals: a lazy few in the wind, more when it is charging, falling when it is tired
 for(let i=0;i<(f>.5?7:3);i++){const v=(t*(f>.5?.3:.16)+i*.37)%1,s=floor(t*(f>.5?.3:.16)+i*.37),X=f>.5?24+hash(s+i*5)*40+sin(v*9+i)*2:26+v*(lo?8:44)+hash(s+i)*6,Y=f>.5?38-v*30:(lo?20:11)+v*(lo?26:30)+sin(v*12+i)*1.4;c.globalAlpha=min(1,sin(v*PI)*2);const k=floor(t*5+i)%2;gshow([[0,0,k?2:1,lo?'#dba02c':'#ffd60a'],[k?1:0,1,k?1:2,lo?'#b8741f':'#ff9f0a']],X,Y)}c.globalAlpha=1;
 // the bee: busy by day, fast asleep on the hedge when the battery is low
 const bt=t*(f>.5?1.5:.8),bx=lo?51:44+sin(bt)*19,by=lo?33.2:12.5+sin(bt*2.3)*3.4,fl=!lo&&cos(bt)<0,wg=lo||floor(t*16)%2,bp={k:'#33231a',y:'#ffcf33',o:'#ffb021',e:lo?'#8a5a1e':'#1d1410',w:'#e8f6ff'};
 const bo=[];BEE.forEach((r,j)=>{if(!wg&&j==0)return;[...r].forEach((ch,i)=>{if(bp[ch])bo.push([fl?7-i:i,j,1,bp[ch]])})});gshow(bo,bx-2,by-1);
 if(lo){const q=(t*.5)%1,k=dk?'#d9d6ea':'#5a5670';c.globalAlpha=1-q;gshow([[0,0,4,k],[2,1,1,k],[1,2,1,k],[0,3,4,k]],64+q*2,17-q*5);c.globalAlpha=1}}

/* ---------- BLOCK BUDDIES and the loud cat: fine pixel art on the pixel battery ---------- */
const gk=i=>(G.dark?['#6a6890','#a5a3cc','#535178','#484668']:['#2c2b3b','#5b5a74','#454459','#1c1b27'])[i];
const grc=(g,x,y,w,h,f)=>{for(let j=0;j<h;j++)for(let i=0;i<w;i++)gput(g,round(x)+i,round(y)+j,f)};
const gart=(g,rows,pal,x,y,fl)=>rows.forEach((r,j)=>[...r].forEach((ch,i)=>{if(pal[ch])gput(g,x+(fl?r.length-1-i:i),y+j,pal[ch])}));
const gedge=(g,k)=>{const o=[];for(let j=0;j<g.h;j++)for(let i=0;i<g.w;i++)if(!g.d[j*g.w+i]&&((i&&g.d[j*g.w+i-1])||(i<g.w-1&&g.d[j*g.w+i+1])||(j&&g.d[(j-1)*g.w+i])||(j<g.h-1&&g.d[(j+1)*g.w+i])))o.push(j*g.w+i);for(const q of o)g.d[q]=k};
const fine=(col,fn)=>{const b=pixel(S=>pbat(S,col));return S=>{b(S);fn(S,S.t,S.low>.5,S.chg>.5&&S.low<.5)}};
const gbit=(art,pal,x,y,a=1)=>{const o=[];art.forEach((r,j)=>[...r].forEach((ch,i)=>{if(pal[ch])o.push([i,j,1,pal[ch]])}));c.globalAlpha=a;gshow(o,x,y);c.globalAlpha=1};
const snooze=(x,y,t)=>{for(let i=0;i<2;i++){const q=(t*.4+i*.5)%1;gbit(['kkkk','..k.','.k..','kkkk'],{k:G.dark?'#d9d6ea':'#5a5670'},x+q*3.5,y-q*4,sin(q*PI))}};
const NOTE=[['.kkk','.k.k','.k.k','kk.k','kkkk'],['.kk','.k.','.k.','kk.','kk.']],STAR=['..k..','.kkk.','kkkkk','.kkk.','.k.k.'];
// one block buddy, 24 cells wide and 19 tall with its feet: face to the front, a darker side wall on the left
const bud=(g,x,y,p,{eye='open',look=0,step=0,sit=0,sq=0,al=0,ar=0,mouth='smile'}={})=>{y+=sq;const h=16-sq;
 if(!sit){grc(g,x+3,y+h,3,2,p.d);grc(g,x+15,y+h,3,2,p.d);grc(g,x+6+(step>0?1:0),y+h-1,3,4-(step>0?1:0),p.c);grc(g,x+17+(step<0?1:0),y+h-1,3,4-(step<0?1:0),p.c)}
 grc(g,x+1,y+2,4,h-3,p.d);grc(g,x+2,y+1,3,h-1,p.d);grc(g,x+3,y,19,h,p.c);gput(g,x+21,y,'');grc(g,x+3,y,2,1,p.d);grc(g,x+3,y+1,1,1,p.d);grc(g,x+5,y,16,1,p.h);grc(g,x+3,y+h-2,19,2,p.s);
 grc(g,x-1,y+8+al,4,3,p.d);grc(g,x+22,y+8+ar,3,3,p.c);grc(g,x+22,y+10+ar,3,1,p.s);
 const e='#1c1726',ey=y+5;for(const ex of[x+6,x+15]){if(eye=='happy'){grc(g,ex,ey+1,1,1,e);grc(g,ex+1,ey,2,1,e);grc(g,ex+3,ey+1,1,1,e)}else if(eye=='shut')grc(g,ex,ey+2,4,1,e);else{grc(g,ex+1+look,ey-1,2,4,e);grc(g,ex+1+look,ey-1,1,1,'#fff')}}
 grc(g,x+5,ey+4,2,1,p.b);grc(g,x+18,ey+4,2,1,p.b);
 if(mouth=='smile'){grc(g,x+11,ey+4,1,1,e);grc(g,x+12,ey+5,2,1,e);grc(g,x+14,ey+4,1,1,e)}else if(mouth=='open'){grc(g,x+11,ey+4,4,1,e);grc(g,x+12,ey+5,2,2,'#e8566b')}else grc(g,x+12,ey+5,2,1,e)};
const blinks=(t,lo,ch)=>lo?'shut':ch?'happy':t%3.6<.16?'shut':'open';

// Mocha: types away, then stops for a sip
const MOCHA={c:'#3cc2a8',h:'#7ce5cf',s:'#2ba08b',d:'#1f7d70',b:'#ff9fa8'};
const mocha=fine('#3cc2a8',(S,t,lo,ch)=>{const q=(t%9)/9,sip=!lo&&!ch&&q>.7?sin(clamp((q-.7)/.3)*PI)**.5:0,k=floor(t*(ch?14:8))%2,ty=sip<.1&&!lo,eye=sip>.5?'happy':blinks(t,lo,ch),up=round(sip*5),sq=lo?1:ch?floor(t*5)%2:0,lit=floor(t*3)%3;
 gshow(gkeep('mocha',[eye,k*ty,up,sq,lo,ch,lit]+'',()=>{const g=grid(60,34),x=18,y=14;
  bud(g,x,y,MOCHA,{eye,sq,look:sip>.1?0:1,al:-up+(lo?2:0),ar:ty?k+1:1,mouth:sip>.6||lo?'dot':ch?'open':'smile'});
  // sprout on top
  grc(g,x+12,y+sq-3,1,3,'#2f8f4a');gart(g,['ll...hh','.ll.hh.','..l.h..'],{l:'#59c25f',h:'#93e07a'},x+9,y+sq-5);
  // mug: swings up to the mouth for a sip
  const mx=x-9+round(sip*6),my=y+7-round(sip*3)+(lo?5:0);gart(g,['.oooooooo.','okkkkkkkko','wwkkkkkkwwh','wwwwwwwwwwhh','wwwwwwwwww.h','wwwwwwwwwwhh','swwwwwwwwwh','swwwwwwwws.','.ssssssss.'],{o:'#fff6e2',w:'#ffe9c6',s:'#dfb988',k:'#4a2a1e',h:'#dfb988'},mx,my);
  // laptop
  if(lo){grc(g,x+19,y+17,18,1,gk(1));grc(g,x+18,y+18,19,1,gk(0))}else{const lx=x+20,ly=y+8;for(let j=0;j<10;j++){const o=floor((9-j)/3);grc(g,lx+o,ly+j,17,1,j?gk(0):gk(1));grc(g,lx+o,ly+j,1,1,gk(1))}grc(g,lx-4,ly+10,20,1,gk(3));grc(g,lx-4,ly+9,4,1,gk(2));const L=ch?'#ffd84a':'#8ff0dc';gart(g,['..k','.kk','kkk','.k.','k..'],{k:L},lx+8,ly+3);if(!ch)grc(g,lx+14,ly+8,1,1,lit?'#6dff9c':'#3a6b52')}return g}),43-16.5,20-16.5);
 if(!lo){for(let i=0;i<3;i++){const v=(t*.55+i/3)%1;c.globalAlpha=(1-v)*.8*(1-sip);gshow([[0,0,2,'#ffdca8'],[0,1,2,'#ffdca8']],32.6+sin(v*6+i*2)*1.3,15-v*6)}c.globalAlpha=1}
 if(ch)for(let i=0;i<5;i++){const v=(t*.8+i/5)%1;gbit([['k.k','.k.','k.k'],['.k','k.','.k'],['k.','.k','k.'],['kkk'],['k','k','k']][i],{k:['#ffd84a','#7ff0d6','#ff8fb0','#8fb0ff','#c79bff'][i]},58+i*1.6+sin(v*5+i)*1.4,15-v*9,sin(v*PI))}
 if(lo)snooze(52,11,t)});

// Loop: headphones on, dancing between two little speakers
const LOOPC={c:'#9b7bff',h:'#c3adff',s:'#7a59e0',d:'#5a3fb5',b:'#ff9fd0'};
const looper=fine('#9b7bff',(S,t,lo,ch)=>{const bp=ch?2.6:1.7,b=floor(t*bp*2)%4,sq=lo?1:b%2,sw=lo?0:[-1,0,1,0][b],eye=lo?'shut':ch||t%6>2.4?'happy':blinks(t),th=1-(t*bp)%1;
 gshow(gkeep('loop',[sq,sw,eye,lo,ch,b]+'',()=>{const g=grid(40,30),x=8+sw*2,y=9;bud(g,x,y,LOOPC,{eye,sq,step:sw,al:lo?2:sw>0?-4:0,ar:lo?2:sw<0?-4:0,mouth:lo?'dot':ch?'open':'smile'});
  const Y=y+sq+(lo?4:0),k=gk(0),k2=gk(1),R=ch?'#ffd84a':'#ff6fae';grc(g,x+5,Y-3,17,2,k);grc(g,x+6,Y-3,14,1,k2);grc(g,x+3,Y-2,2,5,k);grc(g,x+22,Y-2,2,5,k);grc(g,x,Y+2,4,8,k);grc(g,x+1,Y+3,1,6,R);grc(g,x+22,Y+2,4,8,k);grc(g,x+24,Y+3,1,6,R);return g}),43-10.2,20-14);
 // speakers thump on the beat
 const p=lo?0:th>.6?2:th>.3?1:0;for(const X of[24.6,54.6])gshow(gkeep('amp',[p,lo,ch]+'',()=>{const g=grid(14,20);grc(g,1,1,12,18,gk(0));grc(g,1,1,12,1,gk(1));grc(g,1,2,1,17,gk(2));goval(g,7,5.5,2.2,2.2,'#77759a');goval(g,7,5.5,1,1,gk(0));goval(g,7,13,4.4+p*.3,4.4+p*.3,'#77759a');goval(g,7,13,3.2,3.2,gk(2));goval(g,7,13,1.2+p*.5,1.2+p*.5,lo?gk(1):ch?'#ffd84a':'#ff6fae');return g}),X,20-9.5);
 if(!lo)for(let i=0;i<(ch?6:4);i++){const v=(t*(ch?.7:.42)+i/(ch?6:4))%1,l=i%2;gbit(NOTE[i%3?1:0],{k:['#ff6fae','#4fb4ff','#ffb52e','#5fd08a'][i%4]},(l?60:27)+sin(v*6+i)*2.4,11-v*6,sin(v*PI))}
 if(lo)snooze(51,9,t)});

// Patch: explorer hat, butterfly net, and a bug that keeps getting away
const PATCHC={c:'#ffc53d',h:'#ffe08a',s:'#e39f1c',d:'#b8770f',b:'#ff8f7a'};
const patch=fine('#ffc53d',(S,t,lo,ch)=>{const q=(t*.13)%1,d=q<.5?1:-1,k=q<.5?q*2:2-q*2,run=!lo&&!ch,px0=lo||ch?43:lerp(33,51,ease(k)),st=run?[1,0,-1,0][floor(t*9)%4]:0,hop=ch?abs(sin(t*7)):0,eye=blinks(t,lo,ch),sq=lo?1:ch?hop<.25?1:0:abs(st),sw=run&&t%2.6<.35;
 gshow(gkeep('patch',[d,st,eye,sq,sw,lo,ch,floor(t*4)%2*ch]+'',()=>{const g=grid(56,40),x=16,y=19;bud(g,x,y,PATCHC,{eye,sq,step:st,look:d>0?1:-1,al:lo?2:d<0?-3:0,ar:lo?2:d>0||ch?-3:0,mouth:lo?'dot':ch?'open':'smile'});
  const Y=y+sq;grc(g,x+1,Y-1,23,2,'#8a6238');grc(g,x+2,Y-1,21,1,'#b58a54');grc(g,x+6,Y-5,13,4,'#a87c48');grc(g,x+7,Y-6,11,1,'#c79c66');grc(g,x+6,Y-2,13,1,'#e8566b');
  if(!lo){const s=d>0||ch?1:-1,hx=s>0?x+25:x-3,X=v=>s>0?hx+v:hx+1-v,W=G.dark?'#eef2ff':'#8d93b8',ty=sw?6:-1;for(let i=0;i<8;i++)gput(g,X(i>>1),Y+10-(sw?-floor(i/3):i),'#9a6b3f');
   const nx=X(sw?6:5),ny=Y+(sw?11:0);goval(g,nx,ny,4.6,4.4,'#e8566b');goval(g,nx,ny,3.5,3.3,'');for(let j=-3;j<=3;j++)for(let i=-3;i<=3;i++)if((i+j)%2==0&&hypot(i,j)<3.3)gput(g,round(nx)+i,round(ny)+j,W);if(ch)gart(g,['k.k','rkr','rrr'],{k:'#2b2230',r:'#ff5a5a'},round(nx)-1,round(ny)-1+floor(t*4)%2)}return g}),px0-14,20-19-hop*1.4);
 // the bug
 if(!ch){const w=floor(t*14)%2,bx=lo?41.4+sin(t*.6)*2.5:px0+d*(14.5+sin(t*2.2)*2.2)-2,by=lo?8.4:17.4-(sw?2.6:0),bg=['.k..k.','..kk..','.rkkr.','rrkrrr','rkrrkr',w&&!lo?'k.k.k.':'.k.k.k'];gbit(bg,{k:'#2b2230',r:'#ff5a5a'},bx,by)}
 else for(let i=0;i<5;i++){const v=(t*.8+i/5)%1,a=i*TAU/5+t;gbit(STAR,{k:i%2?'#ffd84a':'#fff0a8'},42+cos(a)*(8+v*12),13+sin(a)*(4+v*4),sin(v*PI))}
 if(lo)snooze(54,12,t)});

// Zip: rides a tiny rocket
const ZIPC={c:'#ff7fa6',h:'#ffb3c8',s:'#e05a86',d:'#b53d6a',b:'#ffd1dc'};
const zip=fine('#ff7fa6',(S,t,lo,ch)=>{const x=43+(lo?0:sin(t*.7)*(ch?9:6)),y=lo?20:19.2+sin(t*2.3)*.5,eye=blinks(t,lo,ch),fl=floor(t*16)%3,sc=floor(t*8)%2;
 if(!lo)for(let i=0;i<7;i++){const v=(t*(ch?1.5:.6)*(1+hash(i)*.5)+hash(i+3))%1,X=84-v*78,Y=7+hash(i*5+1)*11,n=ch?6:2;c.globalAlpha=sin(v*PI);gshow([[0,0,n,ch?'#ffd84a':G.dark?'#fff':'#8f8bb5'],...(ch?[]:[[0,1,n,G.dark?'#fff':'#8f8bb5']])],X,Y)}c.globalAlpha=1;
 gshow(gkeep('zip',[eye,fl*!lo,lo,ch,sc*!lo]+'',()=>{const g=grid(64,34),X=20,Y=9;
  if(!lo){const L=(ch?13:7)+fl*2;for(let i=0;i<L;i++){const r=3.6*(1-i/L);grc(g,15-i,round(26-r),1,max(1,round(r*2)),'#ff7a2e');if(i<L*.7)grc(g,15-i,round(26-r*.6),1,max(1,round(r*1.2)),'#ffc93c');if(i<L*.35)grc(g,15-i,25,1,2,'#fff6d0')}}
  // scarf, then the rider sitting in the seat
  if(!lo)for(let i=0;i<9;i++)grc(g,X-1-i,Y+8+round(sin(i*.8+sc*2)*1),1,3-(i>6?1:0),i%4>1?'#fff':'#4fb4ff');
  bud(g,X,Y,ZIPC,{eye,sit:1,look:1,al:lo?2:0,ar:lo?2:1,mouth:lo?'dot':ch?'open':'smile'});grc(g,X+2,Y+12,20,2,'#4fb4ff');
  // goggles pushed up on its head
  const k=gk(0);grc(g,X+2,Y,20,1,k);for(const u of[6,14]){grc(g,X+u,Y-2,6,4,k);grc(g,X+u+1,Y-1,4,2,'#9fe3ff');grc(g,X+u+1,Y-1,1,1,'#fff')}
  // rocket
  grc(g,16,21,28,10,'#f3f0ff');grc(g,16,21,28,2,'#fff');grc(g,16,28,28,3,'#c4bfe0');for(let i=0;i<9;i++){const r=5*sqrt(1-(i/9)**2);grc(g,44+i,round(26-r),1,max(2,round(r*2)),i<8?'#ff5a72':'#d63a56')}grc(g,44,22,5,1,'#ff9aa8');grc(g,13,23,3,6,'#77759a');for(let i=0;i<7;i++){grc(g,14+i,18+i*.5,2,4,'#ff5a72');grc(g,14+i,31-i*.5,2,2,'#d63a56')}for(const u of[24,31,38]){goval(g,u,26,2,2,'#77759a');goval(g,u,26,1.1,1.1,ch?'#ffd84a':'#8fd8ff')}return g}),x-16.5,y-16+(lo?-.1:0));
 if(lo){for(let i=0;i<3;i++){const v=(t*.4+i/3)%1,r=.6+v*1.2;c.globalAlpha=(1-v)*.7;c.fillStyle='#a9a6bd';c.fillRect(round((31-v*5)*2)/2,round((16.5-v*7)*2)/2,r*2,r*2)}c.globalAlpha=1;snooze(52,9,t)}});

// Pop: a ginger cat with a very big voice
const pop=fine('#ff9d5c',(S,t,lo,ch)=>{const r=ch?(t*3.4)%1:(t%3.2)/.42,on=!lo&&(ch||t%3.2<1.68),v=on?abs(sin((r%1)*PI)):0,o=lo?0:v>.75?3:v>.45?2:v>.2?1:0,bl=t%4.1<.15,tw=round(sin(t*(ch?5:1.7))*3),br=lo?floor(t*.8)%2:0;
 gshow(gkeep('pop',[o,lo,bl,tw,br,ch]+'',()=>{const g=grid(52,38),x=16,dn=lo?3+br:0,y=12+dn-(o>2?1:0),F='#f79a4b',F2='#d8712c',W='#fff3e0',K='#241a24';
  // tail
  for(let i=0;i<22;i++){const a=i/21,X=15-sin(a*2.2)*9-a*tw*.6,Y=33-a*(lo?5:19)+(lo?0:0);goval(g,X,Y,1.9,1.9,i%8>4?F2:F)}
  // body, head and ears; the jaw drops as it shouts
  for(let j=0;j<18;j++)grc(g,x+3-round(j*.22),min(34,y+13+j),20+round(j*.35),1,F);goval(g,x+13,y+10,11.4,8.4+o*.5,F);
  for(const[ex,s]of[[x+4,1],[x+21,-1]])for(let j=0;j<8;j++){const w=2+j;grc(g,s>0?ex-1:ex+2-w+1,y-3+j,w,1,F);if(j>2)grc(g,s>0?ex:ex+2-w+2,y-3+j,max(1,w-4),1,'#ff9fb6')}
  goval(g,x+15,y+13+o*.5,7.6,5.8+o*.5,W);for(let j=17;j<31;j++)grc(g,x+9,y+j,11,1,W);
  // tabby stripes
  for(const u of[9,12,15])grc(g,x+u,y+2,2,3+(u==12?1:0),F2);for(const u of[8,11])grc(g,x+2,y+u,4,1,F2);for(const u of[20,24])grc(g,x+1,y+u,6,2,F2);
  for(let j=35;j<38;j++)for(let i=0;i<g.w;i++)gput(g,i,j,'');gedge(g,K);for(let i=0;i<g.w;i++)for(let j=35;j<38;j++)gput(g,i,j,'');
  // face
  const ey=y+8-(o>1?2:0);if(lo||bl||o>1){const h=o>1?1:0;grc(g,x+7,ey+h,5,1,K);grc(g,x+18,ey+h,4,1,K);if(!o){gput(g,x+7,ey-0+1,K);gput(g,x+21,ey+1,K)}}else{for(const u of[8,18]){grc(g,x+u,ey-2,3,4,K);grc(g,x+u,ey-2,1,2,'#fff');gput(g,x+u+2,ey+1,'#7fd37f')}}
  grc(g,x+14,ey+2-(o>1?0:0),3,1,'#ff7f9d');gput(g,x+15,ey+3,'#e8566b');
  if(o){const rx=[0,2.6,4.6,6.4][o],ry=[0,2,3.8,5.4][o],mx=x+15.5,my=y+10+ry*.9+(o>1?0:2);goval(g,mx,my,rx+1,ry+1,K);goval(g,mx,my,rx,ry,'#6d0f1e');goval(g,mx,my+ry*.55,rx*.8,ry*.5,'#e8485a',(i,j)=>((i+.5-mx)/rx)**2+((j+.5-my)/ry)**2<=1);goval(g,mx-.5,my+ry*.45,rx*.35,ry*.2,'#ff7f8d');if(o>1){grc(g,mx-rx*.5,my-ry+1,1,2,'#fff');grc(g,mx+rx*.4,my-ry+1,1,2,'#fff')}}
  else{gput(g,x+15,ey+4,K);grc(g,x+13,ey+5,2,1,K);grc(g,x+16,ey+5,2,1,K);gput(g,x+12,ey+4,K);gput(g,x+18,ey+4,K)}
  // paws over the edge
  for(const u of[8,17]){grc(g,x+u-1,33,6,4,K);grc(g,x+u,32,4,1,K);grc(g,x+u,33,4,3,W);gput(g,x+u+1,35,'#d9bfa8')}return g}),43-15,20-17);
 const k=G.dark?'#ffe08a':'#ff8a3d';
 if(o>1){const e=(o-1)*1.4+(ch?1:0);for(const[a,b]of[[-.55,8],[0,9.5],[.55,8]])for(let i=0;i<4;i++){c.fillStyle=k;c.fillRect(round((46+cos(a)*(b+e+i*.7))*2)/2,round((14+sin(a)*(b+e+i*.7))*2)/2,1,.75)}}
 if(ch)for(let i=0;i<6;i++){const v=(t*.9+i/6)%1,a=-.75+hash(i)*1;gbit(i%2?NOTE[1]:['..kk','.kk.','kkkk','.kk.','kk..'],{k:['#ffd84a','#ff6fae','#ffb52e','#4fb4ff'][i%4]},50+cos(a)*v*26,13+sin(a)*v*11,sin(v*PI))}
 if(lo){snooze(55,12,t);const z=(sin(t*2)*.5+.5)*1.3+.7;c.globalAlpha=.75;c.beginPath();c.ellipse(46+z,17,z,z,0,0,TAU);c.fillStyle='#a9e0ff';c.fill();c.globalAlpha=1}});

// a battery that is a window on a painted view: the view, the dimmed empty part, the case and the number in one kept picture
let view=(S,id,key,rim,paint,raw,num='#ffffff')=>{const n=round(S.lvl),dk=G.dark,ink=inkc(),l=S.lvl/100;if(!dk&&l<.45&&num=='#ffffff'&&id!='scat')[num,rim]=[rim,num];gshow(gkeep(id,[key,n,dk,BAR]+'',()=>{const g=grid(180,86),x0=51,x1=121,y0=43,y1=73,cut=floor(x0+(x1-x0)*l);
 const box=(i,j,a,b,e,f,r)=>i>=a&&i<e&&j>=b&&j<f&&(i>=a+r&&i<e-r||j>=b+r&&j<f-r||(()=>{const x=max(a+r-i-.5,i+.5-e+r,0),y=max(b+r-j-.5,j+.5-f+r,0);return x*x+y*y<=r*r})()),inn=(i,j)=>box(i,j,x0,y0,x1,y1,6.5),ok=(i,j)=>j<41||inn(i,j);paint(g,inn,ok);
 if(!raw)for(let j=y0;j<y1;j++)for(let i=cut;i<x1;i++)if(inn(i,j)){const q=j*g.w+i;g.d[q]=mixh(g.d[q],dk?'#14152a':'#f3f6ff',i==cut?.35:dk?.74:.76)}
 for(let j=40;j<76;j++)for(let i=48;i<124;i++)if(box(i,j,48,40,124,76,9.5)&&!inn(i,j))gput(g,i,j,ink);
 for(let j=52;j<64;j++)for(let i=125;i<130;i++)if(!(i==129&&(j==52||j==63)))gput(g,i,j,ink);
 const s=n+'',z=BAR?4:3,w=s.length*z*4-z,sx=round((x0+x1)/2-w/2),sy=round((y0+y1)/2-z*2.5),put=(o,k)=>[...s].forEach((d,i)=>DIG[d].forEach((r,j)=>{for(let b=0;b<3;b++)if(r>>(2-b)&1)for(let v=-o;v<z+o;v++)for(let u=-o;u<z+o;u++)gput(g,sx+i*z*4+b*z+u,sy+j*z+v,k)}));
 // no patch behind the number, only a thin outline that hugs the digits
 put(1,num=='#ffffff'?mixh(rim,'#05060f',.6):rim);put(0,num);return g}),0,0)};
// Mount Fuji: long curving slopes, a flat top and snow that runs down in fingers. px,py is the peak in cells
const fuji=(g,ok,px0,py,wd,snow,K)=>{for(let j=py;j<73;j++){const d=j-py,w=3.5+wd*(d/30)**1.32*30;for(let i=round(px0-w);i<=px0+w;i++){if(i<51&&j>40||!ok(i,j)||i<0||i>=g.w)continue;const u=(i-px0)/w,rg=sin(u*15+sin(d*.3)*.6)+sin(u*29+1)*.5,lit=u<.1+sin(d*.55)*.07+sin(d*.21)*.05,fg=snow*(.72+.28*sin(i*1.15)+.22*sin(i*.43+1)+(abs(u)<.5?.12:0));gput(g,i,j,d<fg?(lit?K[0]:K[1]):lit?rg>1.05?K[4]:K[2]:rg<-1?K[2]:K[3])}}};
const turf=(id,lo,hp,K)=>gkeep(id,[lo,hp]+'',()=>{const g=grid(104,18);for(let i=3;i<101;i++){const e=max(0,abs(i-52)-36)*.55,t0=round(5+sin(i*.31)*1.1+e),b=13-e*.6+sin(i*.7);for(let j=t0;j<b;j++)gput(g,i,j,K[j<t0+2?2:j<t0+4||hash(i*3+j)>.75?1:0]);if(hash(i*7)>.45){const h=1+floor(hash(i)*3);for(let q=1;q<=h;q++)gput(g,i+(q==h&&(hp+i)%3==0?1:0),t0-q,K[hash(i*5)>.5?2:1])}}return g});
// the cherry tree in front: x runs over the right of the battery, the crown reaches out to the left
const CROWN=[[132,24,11],[121,19,12],[108,22,11],[95,25,9.5],[84,29,7.5],[114,31,9],[127,33,9],[101,33,7],[139,31,7.5],[89,20,6.5],[75,31.5,4.5],[143,38,4.5]];
const LIMBS=[[[117,72],[117,58],[118,46],[119,36],[121,24],4],[[118,44],[110,37],[100,33],[88,30],[80,31],2.3],[[119,42],[126,36],[133,31],[139,29],[142,33],2.2],[[119,34],[112,27],[106,22],[101,19],[97,17],1.7],[[120,32],[126,26],[130,20],[133,17],[134,15],1.6]];
function sakura(S){const t=S.t,f=S.chg,lo=S.low>.5,ch=f>.5,l=S.lvl/100,st=floor(t*(ch?12:7))%32,cl=floor(t*.8)%70,lq=round(l*10)/10;
 const sky=lo?['#6f7fb8','#a79cc8','#e3b8c8']:['#2f8fe8','#55b0f5','#a5dcff'];
 view(S,'saku',[lo,ch,cl]+'',lo?'#4a3a6b':'#1d5aa6',(g,inn,ok)=>{for(let j=43;j<73;j++)for(let i=51;i<121;i++)if(inn(i,j))gput(g,i,j,sky[j<49||(j==50)?0:j<55||(j==56)?1:2]);
  for(const[x,y,w]of[[4,47,11],[34,50,15],[56,46,9]]){const X=51+(x+cl)%70;goval(g,X,y,w/2,1.2,'#ffffff',inn);goval(g,X-1,y-1,w/4,1.2,'#ffffff',inn)}
  fuji(g,ok,68,25,.82,13,lo?['#f6e6f2','#c9b8dc','#7f7fb5','#6a68a0','#9a96c8']:['#ffffff','#cfe2f8','#6fa3dc','#5586c4','#92bdeb']);
  const G1=lo?['#6f7d5c','#a9a86a','#c9c27c','#8b9363']:['#2f9c78','#9bdc3c','#c8f04f','#6cc24a'];for(let i=51;i<121;i++)for(let j=61;j<73;j++)if(inn(i,j))gput(g,i,j,j<63?(hash(i>>1)>.35||j>61?G1[0]:g.d[j*g.w+i]):j<64&&hash(i>>2)>.6?'#f4f0ea':hash((i>>2)*3+j*7)>.68?G1[2]:hash((i>>2)*5+j*3)>.74?G1[3]:G1[1])});
 const tf=lo?['#5d6a45','#87905a','#b5b06c']:['#1f8a5f','#4fb848','#a6e043'];gshow(turf('sturf',lo,floor(t*2.4)%6,tf),17,33);
 // trunk and limbs, then blossom built from hundreds of little dabs: deep pink below, white where the sun lands
 gshow(gkeep('stree',[st,lq,lo]+'',()=>{const g=grid(170,86),a=st/32*TAU,sway=(x,y)=>sin(a+x*.05)*max(0,44-y)/26,B0='#4a2f2b',B1='#7a5140',B2='#c79a6b';
  const limb=(p,only)=>{const w=p[5];for(let q=0;q<=70;q++){const v=q/70*4,i=min(3,floor(v)),u=v-i,m=(k)=>{const A=p[max(0,i-1)],P=p[i],Q=p[i+1],D=p[min(4,i+2)];return .5*(2*P[k]+(Q[k]-A[k])*u+(2*A[k]-5*P[k]+4*Q[k]-D[k])*u*u+(3*P[k]-A[k]-3*Q[k]+D[k])*u*u*u)};const y=m(1),x=m(0)+sway(m(0),y),r=max(.7,w*(1-q/70*.8)+(w>4&&y>66?(y-66)*.45:0));goval(g,x,y,r,max(.7,r*.7),B0);if(r>1){goval(g,x-r*.2,y,r*.68,r*.5,B1);if(hash(floor(q/2)+w*9)>.42)goval(g,x-r*.42,y,r*.3,.8,B2)}}};
  LIMBS.forEach(p=>limb(p));const full=lo?.34:lerp(.62,1,clamp(l*1.2)),K=lo?['#c77a93','#dd9bb0','#eec0cd','#f7dde4']:['#ec6c95','#ff90b2','#ffbdd0','#fff3f6'];
  CROWN.forEach(([x,y,r],i)=>{const R=r*full;x+=sway(x,y)*1.4;y+=(1-full)*4;if(!lo)goval(g,x,y,R*.93,R*.8,K[0]);
   const n=round(lo?r*.9:R*R*.62);for(let q=0;q<n;q++){const h=hash(q*1.7+i*31),k=hash(q*2.9+i*17+5),an=h*TAU,d=sqrt(k)*(R+(lo?r*.35:.8)),X=round(x+cos(an)*d),Y=round(y+sin(an)*d*.86);if(Y<13)continue;const lum=(-cos(an)*.42-sin(an)*.9)*d/R*.62+hash(q+i*7)*.6+.1;const c0=K[lum>.62?3:lum>.34?2:lum>.02?1:0];gput(g,X,Y,c0);gput(g,X+1,Y,c0);if(h*7%1>.35)gput(g,X,Y+1,c0);if(k*9%1>.5)gput(g,X+1,Y-1,c0)}});
  // a few twigs show through the blossom
  if(!lo)for(const[x,y,d]of[[94,31,-1],[106,29,-1],[112,36,-1],[127,30,1],[124,22,1],[103,23,-1]]){const X=round(x+sway(x,y));grc(g,X,y,4,1,B0);gput(g,X+(d<0?-1:4),y-1,B0);gput(g,X+2,y-1,B0)}
  return g}),0,0);
 // petals ride the wind from the crown out past the battery
 const n=ch?20:lo?5:11;for(let i=0;i<n;i++){const sp=ch?.24:.13,q=t*sp*(1+hash(i)*.4)+hash(i+9),v=q%1,s=floor(q),X=ch?70-v*62+sin(v*9+i)*3:68-hash(s+i*3)*30-v*26,Y=ch?9+hash(s*2+i)*26+sin(v*8+i*2)*5:13+v*36+sin(v*10+i)*1.5,k=floor(t*6+i)%3,p=['#ff8fb0','#ffd0dc','#ff6f98'][i%3];c.globalAlpha=min(1,sin(v*PI)*2.2);gshow(k==0?[[0,0,2,p],[1,1,1,p]]:k==1?[[0,0,1,p],[0,1,2,p]]:[[0,0,2,p]],X,Y)}c.globalAlpha=1}
const TORII=['rrrrrrrrrrrrrrrrrrr','drrrrrrrrrrrrrrrrrd','..kkkkkkkkkkkkkkk..','...rr.........rr...','...rr.........rr...','.rrrrrrrrrrrrrrrrr.','.ddddddddddddddddd.','...rr.........rr...','...rr.........rr...','...rr.........rr...','...rr.........rr...','...rr.........rr...','...rr.........rr...','...rr.........rr...','..kkkk.......kkkk..'];
function mfuji(S){const t=S.t,f=S.chg,lo=S.low>.5,ch=f>.5,l=S.lvl/100,rp=floor(t*3)%8;
 // sun or moon behind the peak
 const k=floor(t*3)%2;gshow(gkeep('fsun',[lo,ch,k*ch]+'',()=>{const g=grid(44,44);if(lo){goval(g,22,22,7,7,'#ffeeb8');goval(g,25.4,20.2,6.2,6.2,'');return g}if(ch)for(let i=0;i<12;i++){const a=i*TAU/12+k*TAU/24;for(let r=12;r<(i%2?14.5:16.5);r+=.5)goval(g,22+cos(a)*r,22+sin(a)*r,.8,.8,'#ffb84a')}goval(g,22,22,9.4,9.4,ch?'#ff8a3d':'#f0503f');goval(g,21,21,7.6,7.6,ch?'#ffae42':'#ff6a52');if(ch)goval(g,20,20,4.6,4.6,'#ffd873');return g}),57-11,lerp(14.4,12.6,f)-11+(lo?-1.6:0));
 const sky=lo?['#141a44','#1f2a63','#33407f']:ch?['#ff9a5c','#ffb870','#ffd896']:['#4aa8f0','#7cc6fa','#bfe6ff'];
 view(S,'fuji',[lo,ch,rp]+'',lo?'#0e1233':ch?'#a3402c':'#1d5aa6',(g,inn,ok)=>{for(let j=43;j<73;j++)for(let i=51;i<121;i++)if(inn(i,j))gput(g,i,j,sky[j<49||j==50?0:j<56||j==57?1:2]);
  if(lo)for(let i=0;i<16;i++){const x=52+floor(hash(i)*68),y=44+floor(hash(i+40)*12);if(inn(x,y)&&(i+rp)%5)gput(g,x,y,'#ffffff')}
  fuji(g,ok,84,15,.86,lerp(9,25,clamp(l*1.1)),lo?['#cfd8ff','#98a4dc','#3d4a8c','#303b76','#4c5aa0']:ch?['#fff6ea','#ffcfc0','#a86a9c','#875088','#c489ae']:['#ffffff','#cadcf5','#5f8fd6','#4a74bb','#80abe6']);
  // lake with a broken reflection
  const W=lo?['#1b2559','#2b3a7d','#8f9ddb']:ch?['#d9688a','#ff9c86','#ffe0b0']:['#2f86d8','#58b0f0','#dff3ff'];for(let j=64;j<73;j++)for(let i=51;i<121;i++)if(inn(i,j)){const q=(i+j*5+(j%2?rp:8-rp)*2)%16,m=abs(i-84)<(73-j)*1.6+2;gput(g,i,j,j==64?W[2]:q<5?(m?W[2]:W[1]):W[0])}});
 // bands of mist slide over the slopes
 for(const[x,y,w,v]of[[31,17.2,13,.5],[48,15,10,-.35],[40,18.8,16,.28]]){const X=x+sin(t*v*(ch?1.6:1)+y)*5;c.globalAlpha=lo?.55:.92;const q=w*2;gshow([[4,0,round(q*.45),'#ffffff'],[1,1,round(q*.8),'#ffffff'],[0,2,q,lo?'#b8c2ee':ch?'#ffe6d2':'#e6f1ff']],X,y-1)}c.globalAlpha=1;
 gshow(turf('fturf',lo,floor(t*2)%6,lo?['#1d3a44','#2a5552','#44786a']:['#1f7a5f','#3da65a','#7fd05a']),17,33.5);
 // gate on the shore, with a lamp that is lit at night
 gshow(gkeep('torii',lo,()=>{const g=grid(20,16);gart(g,TORII,lo?{r:'#c8453f',d:'#8f2c33',k:'#2a2036'}:{r:'#f0503f',d:'#c23a36',k:'#3a2a36'},0,0);return g}),58,29.5);if(lo){const q=.35+.12*sin(t*2.6);c.globalAlpha=q;gshow([[1,0,4,'#ffc95c'],[0,1,6,'#ffc95c'],[0,2,6,'#ffc95c'],[0,3,6,'#ffc95c'],[1,4,4,'#ffc95c']],61.2,33);c.globalAlpha=1;gshow([[0,0,2,'#ffe9a8'],[0,1,2,'#ffc95c']],62.2,33.8)}
 // cherry petals by day, snow by night
 for(let i=0;i<(lo?12:ch?10:5);i++){const q=t*(lo?.12:.1)*(1+hash(i)*.5)+hash(i+3),v=q%1,s=floor(q),X=20+hash(s+i*5)*50+sin(v*7+i)*2-(lo?0:v*8),Y=7+v*(lo?40:34);c.globalAlpha=min(1,sin(v*PI)*2);gshow(lo?[[0,0,1+(i%3==0),'#ffffff'],...(i%3?[]:[[0,1,2,'#ffffff']])]:[[0,0,2,ch?'#ffd873':'#ffa8c0'],[1,1,1,ch?'#ffb84a':'#ff7fa6']],X,Y)}c.globalAlpha=1;
 // a pair of cranes crosses the sky
 if(!lo)for(let i=0;i<2;i++){const v=(t*(ch?.09:.055)+i*.045)%1,b=floor(t*4+i)%3,w='#ffffff',o=G.dark?'#ffffff':'#4a5a86';gbit(b==0?['w.....w','.ww.ww.','..www.r','...o...']:b==1?['.......','wwwwwww','..www.r','.......']:['.......','..www.r','.ww.ww.','w.....w'],{w:G.dark?w:o,o,r:'#f0503f'},14+v*62,9.5+i*2.4+sin(t*.9+i)*.8,min(1,sin(v*PI)*4))}}

/* ---------- ASCII: pictures made of little symbols ---------- */
// symbols from faint to bright: a cell gets a denser one the more light falls on it
const SYM=[['.....','.....','..k..','.....','.....'],['.....','..k..','.kkk.','..k..','.....'],['..k..','..k..','kkkkk','..k..','..k..'],['kkkkk','k...k','kkkkk','k...k','kkkkk'],['kk.kk','kkkkk','.kkk.','kkkkk','kk.kk'],['kkkkk','k.k.k','kkkkk','k.k.k','kkkkk'],['kkkkk','kkkkk','kkkkk','kkkkk','kkkkk']];
const KANA=['kkkkk....k..kk..kk..k..k.','.k...kkkkk.k..k.k..kk...k','..k..kkkkk..k.k..k..kk...','k.k.kk.k.k....k...k..k...','kkkkk.....kkkkk....k.kk..','..k..kkkkkk...k...k..k...','k...kk...k....k...k..k...','.kkk......kkkkk..k...k...','k....k..k.kkk..k....kkkkk','kkkkk....k..kk..k.k.k...k'].map(s=>[0,5,10,15,20].map(i=>s.slice(i,i+5)));
const sym=(g,art,x,y,k,bg,ok)=>{for(let j=0;j<6;j++)for(let i=0;i<6;i++){if(!ok(x+i,y+j))continue;const on=i<5&&j<5&&art&&art[j][i]=='k';if(on)gput(g,x+i,y+j,k);else if(bg)gput(g,x+i,y+j,bg)}};
const ramp=(K,v)=>{v=round(clamp(v)*24)/24*(K.length-1);const i=min(K.length-2,floor(v));return mixh(K[i],K[i+1],v-i)};
const DARKN='#03040c',anyw=()=>true;
// Glyph: a pool of light under a sheet of symbols
function glyph(S){const t=S.t,lo=S.low>.5,ch=S.chg>.5,l=S.lvl/100,st=floor(t*11),T=st/11*(ch?1.8:lo?.6:1),K=lo?['#7a1f4a','#e0304a','#ff6a4a','#ffc09a']:ch?['#1b7bff','#12c9b0','#3df08a','#e2ffd0']:['#8a4dff','#3d46ff','#2a86ff','#33e2f5','#c4fdff'];
 view(S,'glyf',[st,lo,ch]+'',DARKN,(g,inn)=>{for(let r=0;r<5;r++)for(let q=0;q<12;q++){const X=51+q*6,Y=43+r*6,u=(X+2.5-51)/70,lit=clamp((l-u)*7+.75),e=.5+.27*sin(u*5.2-T*1.7+r*.55)+.23*sin(u*9+T*1.1-r*.9),hue=clamp(.1+u*.62+r*.075+.2*sin(T*.8+u*3+r*.4));
  const sw=ch?Math.exp(-(((u*1.3-(T*.6)%1.8+.2)/.12)**2))*.5:0,v=lit*(.3+.62*e+sw),k=ramp(K,hue+sw*.4);if(lit>.12)sym(g,SYM[min(6,2+floor(v*4.4))],X,Y,mixh(k,'#ffffff',clamp(v-.5)*1.2),mixh(DARKN,k,.26+.42*v),inn);else sym(g,SYM[hash(q*5+r*3+floor(T*1.5+hash(q+r*9)*5))>.7?1:0],X,Y,mixh(DARKN,K[1],.55),DARKN,inn)}},1,'#fffffe')}
// Cipher: code rains through the battery
function cipher(S){const t=S.t,lo=S.low>.5,ch=S.chg>.5,l=S.lvl/100,st=floor(t*11),T=st/11*(ch?1.9:lo?.5:1),C=lo?'#ff4a4a':'#2fe06a',D=lo?'#7a1622':'#0c6b35',H=lo?'#ffd9cc':'#e6ffe9';
 view(S,'ciph',[st,lo,ch]+'',DARKN,(g,inn)=>{for(let q=0;q<12;q++){const X=51+q*6,lit=(X+2-51)/70<l,sp=4.2+hash(q)*3.6,n=15,p=((T*sp+hash(q+7)*n)%n)-4.5,p2=((T*sp+hash(q+7)*n+n*.52)%n)-4.5;for(let r=0;r<5;r++){let v=0;for(const P of[p,p2]){const d=P-r;if(d>=0&&d<6)v=max(v,1-d/6)}
   const art=KANA[floor(hash(q*7+r*13+floor(T*2.2+hash(q*3+r)*9)*.37)*10)];sym(g,v>.02||hash(q*3+r*5)>.45?art:0,X,43+r*6,lit?v>.86?H:v>.02?mixh(D,C,v):mixh(DARKN,D,.75):mixh(DARKN,D,.42),lit&&v>.3?mixh(DARKN,C,v*.2):DARKN,inn)}}},1,'#fffffe')}
// Vortex: a galaxy of symbols turning around the battery
function vortex(S){const t=S.t,lo=S.low>.5,ch=S.chg>.5,l=S.lvl/100;S.v=(S.v||0)+S.dt*(ch?2.6:lo?.5:1.15);const st=floor(t*12);if(S.vs!=st){S.vs=st;S.vt=S.v}const T=S.vt,K=lo?['#ffd0b0','#ff5a4a','#a3204a','#4a1440']:ch?['#f4ffd0','#5cf09a','#12b8c9','#2350d8']:['#fff2c0','#ffa24a','#f0418f','#7a3df0','#3b2bb8'];
 view(S,'vort',[st,lo,ch]+'',DARKN,(g,inn,ok)=>{for(let r=-4;r<8;r++)for(let q=-4;q<16;q++){const X=51+q*6,Y=43+r*6,mx=X+2.5,my=Y+2.5,dx=(mx-86)/60,dy=(my-58)/40,R=hypot(dx,dy),a=atan2(dy,dx),arm=.5+.5*cos(a*2-Math.log(R+.08)*3.4-T*2),inside=r>=0&&r<5&&q>=0&&q<12,u=(mx-51)/70,k=ramp(K,R*1.02);
  if(inside){const v=(.25+.75*arm)*(1.12-R*.45),on=u<l;sym(g,SYM[on?min(6,1+floor(v*5.2)):arm>.75?1:0],X,Y,on?mixh(k,'#ffffff',clamp(v-.75)):mixh(DARKN,k,.55),on?mixh(DARKN,k,.12+.3*v):DARKN,inn)}
  else if(R<1.02&&!(mx>47&&mx<125&&my>39&&my<77)&&!(mx>123&&mx<131&&my>50&&my<66)){const v=arm*(1.25-R);if(v>.2)sym(g,SYM[v>.5?2:v>.32?1:0],X,Y,G.dark?k:mixh(k,'#1a0a3a',.2),'',anyw)}}},1,'#fffffe')}
// Shell: a tiny terminal that types above a progress bar
const FNT={A:'.k.k.kkkkk.kk.k',B:'kk.k.kkk.k.kkk.',C:'.kkk..k..k...kk',D:'kk.k.kk.kk.kkk.',E:'kkkk..kk.k..kkk',G:'.kkk..k.kk.k.kk',H:'k.kk.kkkkk.kk.k',I:'kkk.k..k..k.kkk',L:'k..k..k..k..kkk',N:'kk.k.kk.kk.kk.k',O:'kkkk.kk.kk.kkkk',P:'kk.k.kkk.k..k..',S:'.kkk...k...kkk.',T:'kkk.k..k..k..k.',U:'k.kk.kk.kk.kkkk',Y:'k.kk.k.k..k..k.','!':'.k..k..k.....k.','>':'k...k...k.k.k..','_':'............kkk',' ':'...............'};
function shell(S){const t=S.t,lo=S.low>.5,ch=S.chg>.5,l=S.lvl/100,st=floor(t*8),C=lo?'#ff5f56':ch?'#3dff8a':'#ffb13d',D=lo?'#5a1518':ch?'#0b5a30':'#6b4206',WS=lo?['HELP!','PLUG IN']:ch?['LOADING','GO GO GO']:['HELLO','BUILD IT','SHIP IT','DEPLOY'],per=lo?5.2:4.2,k=t%per,w=WS[floor(t/per)%WS.length],n=k<per*.72?min(w.length,floor(k*(lo?3:7))):max(0,w.length-floor((k-per*.72)*16)),cur=floor(t*2.4)%2==0||n<w.length&&k<per*.72,s='>'+w.slice(0,n);
 view(S,'shel',[lo,ch,st%24]+'',DARKN,(g,inn)=>{for(let r=0;r<5;r++)for(let q=0;q<12;q++){const X=51+q*6,Y=43+r*6,u=(X+2-51)/70,on=u<l,head=on&&u+6/70>=l,sc=((st%24)/24*1.4-.2-u),gl=on?Math.exp(-((sc/.13)**2)):0;sym(g,on?head&&!ch&&st%4<2?SYM[2]:HASHY:SYM[0],X,Y,on?mixh(C,'#ffffff',gl*.75):mixh(DARKN,C,.5),r%2?'#0a0a10':DARKN,inn)}},1,'#fffffe');
 const o=gkeep('sheltxt',[s,cur,lo,ch,G.dark]+'',()=>{const g=grid(96,16),k0=G.dark?C:mixh(C,'#12060a',.72);[...s].forEach((d,i)=>{const F=FNT[d];if(F)for(let j=0;j<5;j++)for(let b=0;b<3;b++)if(F[j*3+b]=='k')for(let v=0;v<2;v++)for(let q=0;q<2;q++)gput(g,i*8+(i?2:0)+b*2+q,j*2+v+2,i?k0:mixh(k0,G.dark?'#ffffff':'#000000',.35))});if(cur)for(let j=1;j<13;j++)for(let i=0;i<5;i++)gput(g,s.length*8+2+i,j,k0);return g});gshow(o,24.5,11.6)}
const HASHY=['.k.k.','kkkkk','.k.k.','kkkkk','.k.k.'];

/* ---------- DOTS: everything made of glowing dots, like a sign board ---------- */
const DCAT={
 head:['#.........#..#..','#.........####..','#........#.##.#.','.#..###########.','.#############..','..##########....'],
 wag:['.#........#..#..','#.........####..','#........#.##.#.','.#..###########.','.#############..','..##########....'],
 legs:[['..#.#....#.#....','.#...#..#...#...'],['...##.....##....','...#.#....#.#...'],['..##.....##.....','..#.##...#.##...'],['...##.....##....','..##.....##.....']],
 sit:['......#..#......','......####......','.....#.##.#.....','.....######.....','....#####.......','...#######......','#..#######......','.##########.....'],
 blink:['......#..#......','......####......','.....######.....','.....######.....','....#####.......','...#######......','.#.#######......','.##########.....'],
 nap:['................','................','................','................','..........#..#..','...#####..####..','.#############..','###############.']};
function dotty(S){const t=S.t,lo=S.low>.5,ch=S.chg>.5,l=S.lvl/100,P=1.52,x0=24.76,y0=20.64,ink=lo?(G.dark?'#ff7d73':'#d62f3c'):ch?(G.dark?'#8dffc0':'#0b8f56'):G.dark?'#ffffff':'#24222e';
 S.w=(S.w||0)+S.dt*(lo?0:ch?15:6);const D=[],dot=(i,j,r)=>D.push(x0+i*P,y0+j*P,r);
 for(let i=2;i<23;i++){dot(i,0,.58);dot(i,11,.58)}for(let j=2;j<10;j++){dot(0,j,.58);dot(24,j,.58)}for(const[i,j]of[[1,1],[23,1],[1,10],[23,10]])dot(i,j,.58);for(let j=4;j<8;j++)dot(25.7,j,.58);
 // your charge: a block of dots that swells a little as a slow wave of light passes. The newest column breathes
 const n=max(1,l*21);for(let i=0;i<21;i++){const k=clamp(n-i)*(n-i<=1?.8+.2*sin(t*3):1);if(k<.06)break;for(let j=2;j<10;j++)dot(i+2,j,(.53+.11*sin(i*.5+j*.3-t*(ch?6:1.8)))*k)}
 // the cat strolls to one end, sits for a moment, then heads back. It runs while charging and naps when low
 if(S.px==null){S.px=3;S.dir=1;S.sit=0;S.wl=floor(S.w/2)}const st=floor(S.w/2);for(let k=min(9,st-S.wl);k>0;k--){if(S.sit>0&&!ch)S.sit--;else if(S.dir>0?S.px>=9:S.px<=0){S.dir*=-1;S.sit=0}else{S.px+=S.dir;S.sit=(S.dir>0?S.px==9:S.px==0)&&!ch?11:0}}S.wl=st;
 const sit=!lo&&!ch&&S.sit>0,f=floor(S.w)%4,ox=lo?5:S.px,Q=BAR?1.2:P,cz=Q/P,cx=x0+ox*(24*P-15*Q)/9,cy=y0-(BAR?2.3:2.87)-7*Q,cat=(i,j,r)=>D.push(cx+i*Q,cy+j*Q,r*cz);
 const art=lo?DCAT.nap:sit?(t%3.4<.2?DCAT.blink:DCAT.sit):[...(floor(t*2.2)%2?DCAT.wag:DCAT.head),...DCAT.legs[f]];
 for(let j=0;j<8;j++)for(let i=0;i<16;i++)if(art[j][S.dir<0&&!lo?15-i:i]=='#')cat(i,j,.6);
 if(lo)for(let k=0;k<2;k++){const v=(t*.3+k/2)%1,X=round(20+v*3)-ox,Y=round(-6.5-v*(BAR?1.6:4))+9,a=sin(v*PI)*.4;if(a>.05)for(const[i,j]of[[0,0],[1,0],[2,0],[3,0],[2,1],[1,2],[0,3],[1,3],[2,3],[3,3]])cat(X+i*.62,Y+j*.62-.6,a)}
 // the glow: soft shapes behind each run of dots, which costs far less than a halo for every dot
 const R=[[2,0,22,0],[2,11,22,11],[0,2,0,9],[24,2,24,9],[1,1,1,1],[23,1,23,1],[1,10,1,10],[23,10,23,10],[25.7,4,25.7,7]],full=min(20,floor(n)-1);if(full>=0)R.push([2,2,2+full,9]);
 for(let j=0;j<8;j++)for(let i=0;i<16;i++){const at=i=>i<16&&art[j][S.dir<0&&!lo?15-i:i]=='#';if(at(i)){const a=i;while(at(i+1))i++;R.push([(cx+a*Q-x0)/P,(cy+j*Q-y0)/P,(cx+i*Q-x0)/P,(cy+j*Q-y0)/P,cz])}}
 const lay=(g,a)=>{c.beginPath();for(const[a,b,d,e,z=1]of R){const q=g*z;c.roundRect(x0+a*P-q,y0+b*P-q,(d-a)*P+q*2,(e-b)*P+q*2,q)};c.globalAlpha=a;c.fillStyle=G.dark?ink:'#ffffff';c.fill()},b=.85+.15*sin(t*1.6);
 lay(1.85,(G.dark?.1:.2)*b);lay(1.35,(G.dark?.12:.25)*b);lay(.95,(G.dark?.16:.35)*b);
 c.beginPath();for(let i=0;i<D.length;i+=3){const r=D[i+2];c.moveTo(D[i]+r,D[i+1]);c.ellipse(D[i],D[i+1],r,r,0,0,TAU)}c.globalAlpha=1;c.fillStyle=ink;c.fill()}

/* ---------- GLASS: soft tiles with coloured light moving underneath ---------- */
// K: colours from deep to pale. The charge ends in uneven steps, and the tiles past it stay frosted.
function glass(S,K,CK){const t=S.t,lo=S.low>.5,ch=S.chg>.5,l=S.lvl/100,dk=G.dark;if(lo)K=['#b80d3a','#ee2f4b','#ff7a6e','#ffc4b4'];else if(ch)K=CK;S.g=(S.g||t)+S.dt*(ch?1.9:lo?.6:1);
 const T=S.g,x0=B.x+.7,y0=B.y+.7,W0=B.w-1.4,H0=B.h-1.4,w=W0/9,h=H0/4,E=dk?'#1d1a28':'#f6f4fb',deep=mixh(K[0],'#0c0618',.55),k=inkc(),L=W0*max(.2,min(1,l*1.05));
 c.globalAlpha=.85;rr(B.x+B.w+1.4,B.y+5.8,2.2,6.4,1.1,k);c.globalAlpha=1;
 c.save();rr(B.x+.4,B.y+.4,B.w-.8,B.h-.8,5);c.clip();
 // one smooth sheet of colour: pale at the top, with deep pools wandering through the charged part
 const g=c.createLinearGradient(0,y0-2,0,y0+H0);g.addColorStop(0,mixh(K[2],K[3],.55));g.addColorStop(.55,K[2]);g.addColorStop(1,mixh(K[1],K[2],.5));c.fillStyle=g;c.fillRect(x0-1,y0-1,W0+2,H0+2);
 const pool=(u,v,r,k,a)=>{const X=x0+u*L,Y=y0+v*H0,g=c.createRadialGradient(X,Y,0,X,Y,r);g.addColorStop(0,k);g.addColorStop(.45,k+'b0');g.addColorStop(1,k+'00');c.globalAlpha=a;c.fillStyle=g;c.fillRect(X-r,Y-r,r*2,r*2)};
 pool(.8+.12*cos(T*.43),.35+.4*sin(T*.57+2),13,K[1],.9);pool(.45+.28*sin(T*.5),.72+.25*cos(T*.66),14,K[0],1);pool(.2+.15*sin(T*.37+4),.15+.2*cos(T*.7),8,K[3],.75);
 // the panes: each catches light along its edges, a little differently from its neighbours
 for(let j=0;j<4;j++)for(let i=0;i<9;i++){const u=(i+.5)/9,x=x0+i*w,y=y0+j*h,n=hash(i*7+j*13),m=.5+.5*sin(T*(.7+n*.6)+n*40),lit=clamp((l*1.06-u)*8+.5+(l>.97?1.5:(n-.5)*1.5+.35*sin(T*1.1+n*9)));
  if(lit<1){c.globalAlpha=1-lit;c.fillStyle=E;c.fillRect(x-.05,y-.05,w+.1,h+.1)}
  const s=ch?Math.exp(-(((u+j*.055-(T*.42)%1.7+.25)/.1)**2)):0,X=x+w*(.5+.12*sin(n*20)),Y=y+h*.62,a=lerp(dk?.13:.75,.26+.5*m*m+(3-j)*.06,lit)+s*.6*lit,q=c.createRadialGradient(X,Y,w*.16,X,Y,w*.82),e=lit<.5&&!dk?mixh(K[1],'#ffffff',.72):'#ffffff';
  q.addColorStop(0,e+(s>.3&&lit>.5?'70':'00'));q.addColorStop(.5,e+(s>.3&&lit>.5?'90':'38'));q.addColorStop(1,e+'ff');c.globalAlpha=min(1,a);rr(x+.07,y+.07,w-.14,h-.14,.8,q)}
 c.globalAlpha=1;c.restore();rr(B.x,B.y,B.w,B.h,5.4);c.strokeStyle=k;c.lineWidth=1.3;c.stroke();
 const z=BAR?1.42:1,X=B.x+B.w/2-(BAR?3*S.chg:0),Y=B.y+B.h/2+.5,s=round(S.lvl)+'',white=dk||l>.46;c.font=`800 ${9*z}px ui-rounded,-apple-system,system-ui`;c.textAlign='center';c.textBaseline='middle';c.lineWidth=1.3;c.lineJoin='round';c.strokeStyle=white?deep+'d0':'#ffffffd0';c.strokeText(s,X,Y);c.fillStyle=white?'#ffffff':deep;c.fillText(s,X,Y);
 if(S.chg>.05){const bx=X+s.length*2.9*z+4,by=B.y+B.h/2;at(bx,by,0,.98*S.chg,()=>bolt(0,0,1,deep));at(bx,by,0,.66*S.chg,()=>bolt(0,0,1,"#ffe066"))}}
const quartz=S=>glass(S,['#6a1be0','#9a4cf0','#cf7df0','#f3dcff'],['#4a2be8','#3f8df5','#5fe0d0','#e6fff4']);
const lagoon=S=>glass(S,['#0a4fd6','#1f8df2','#5fd0f0','#dcfaff'],['#067a6a','#12b886','#7fe8a0','#f0ffe0']);
const apricot=S=>glass(S,['#e2336b','#ff6f52','#ffae5c','#ffedc4'],['#c22bd0','#ff5f9a','#ffb45c','#fff6cf']);

/* ---------- DITHER: few colours, many dots ---------- */
const BAY=[0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5],bay=(i,j)=>(BAY[(j&3)*4+(i&3)]+.5)/16,dpick=(K,v,i,j)=>K[max(0,min(K.length-1,floor(clamp(v)*(K.length-1)+bay(i,j))))];
// Scatter: a wall of tiles that breaks up at the edge of your charge and drifts away
function scatter(S){const t=S.t,lo=S.low>.5,ch=S.chg>.5,l=S.lvl/100,st=floor(t*(ch?9:5)),C=lo?['#ff6a4d','#ffc2a0','#a63a35']:ch?['#5fe08a','#eafff0','#2b9a5a']:['#a3d13c','#e9efb0','#5b9440'],col=h=>h<.1?C[1]:h<.24?C[2]:C[0];
 // the loose tiles above: they float off while in use and rain back in while charging
 const lot={};const sc=t*(ch?-5:lo?.7:1.5),r0=floor(sc),fr=sc-r0;for(let r=-1;r<10;r++)for(let i=0;i<24;i++){const id=(r+r0)*31+i*7.3,y=19.4-(9-r)*1.5-fr*1.5+1.5,x=25.6+i*1.5,up=(18.6-y)/12;if(y>18.3||y<6)continue;const p=clamp(1.05-up*1.25)*clamp((l*38+5-i*1.5)/9)*(.92-.25*sin(i*.6+t*.5));if(hash(id)<p){const a=clamp((y-5.6)/2.5),k=col(hash(id+3.1));if(a>.98)(lot[k]=lot[k]||[]).push([x,y]);else{c.globalAlpha=a;c.fillStyle=k;c.fillRect(x,y,1.1,1.1)}}}c.globalAlpha=1;for(const k in lot){c.beginPath();for(const[x,y]of lot[k])c.rect(x,y,1.1,1.1);c.fillStyle=k;c.fill()}
 view(S,'scat',[lo,ch,st%60]+'',lo?'#1c0b0b':'#0a1206',(g,inn)=>{const bg=lo?'#170c0c':'#0b1008';for(let j=43;j<73;j++)for(let i=51;i<121;i++)if(inn(i,j))gput(g,i,j,bg);
  for(let b=0;b<10;b++)for(let a=0;a<23;a++){const x=52+a*3,y=44+b*3,h=hash(a*13.7+b*91.3),flick=hash(a*3+b*17+floor((st%60+h*20)/8)*5)*.16-.08,p=(51+70*l-x)/(l>.97?8:30)+.55;if(h+flick<p)for(let j=0;j<2;j++)for(let i=0;i<2;i++)if(inn(x+i,y+j))gput(g,x+i,y+j,col(hash(a*7.7+b*3.3)))}},1)}
// Dusk: an ordered-dither sun going down into a dithered sea
function dusk(S){const t=S.t,f=S.chg,lo=S.low>.5,ch=f>.5,l=S.lvl/100,st=floor(t*(ch?16:10))%64;const SK=lo?['#2a1245','#5b1d5c','#a02c5a','#e0525a']:['#ff4f8b','#ff7f6e','#ffb054','#ffe37a'],SE=lo?['#170b2e','#3a1450','#7a2358','#c8454f']:['#2b1a66','#6a2c94','#e0568f','#ffb45c','#fff0a0'];
 const cy=lerp(45,31,clamp(l*1.1))+(lo?0:0);gshow(gkeep('dsun',[round(cy),lo,ch,floor(t*2.5)%8]+'',()=>{const g=grid(180,41),y0=round(cy),q=floor(t*2.5)%8;for(let j=10;j<41;j++)for(let i=40;i<134;i++){const X=(i>>1)*2+1-86,Y=(j>>1)*2+1-y0,d=hypot(X,Y),k=(Y+17)/34;if(d<17){const bar=k>.45&&((Y-q+80)%8)<(k-.3)*6;if(!bar)gput(g,i,j,dpick(SK.slice().reverse(),k*1.05,i>>1,j>>1))}else{const v=.52-(d-17)/(ch?26:18);if(v>bay(i>>1,j>>1)&&j>12)gput(g,i,j,lo?'#5b1d5c':ch?'#ffb054':'#e0568f')}}return g}),0,0);
 view(S,'dusk',[lo,ch,st]+'','#1d1048',(g,inn)=>{for(let j=43;j<73;j++)for(let i=51;i<121;i++)if(inn(i,j)){const a=i>>1,b=j>>1,v=(j-43)/30,w=sin(a*.35+b*1.7+st*TAU/64)*.12+sin(a*.9-b*.8-st*TAU/32)*.08,gl=max(0,1-abs(i-86)/(7+v*16))*(.55+.45*sin(b*2.4+st*TAU/32+a*.3));gput(g,i,j,dpick(SE,(1-v)*.62+w+gl*.42,a,b));const e=(51+70*l-i)/14+.5;if(l<.97&&e<bay(a,b))gput(g,i,j,G.dark?'#120c26':'#f1ebfa')}},1);
 if(!lo)for(let i=0;i<3;i++){const v=(t*(ch?.1:.06)+i*.06)%1,b=floor(t*5+i)%2;gbit(b?['k...k','.k.k.','..k..']:['.....','kk.kk','..k..'],{k:G.dark?'#f4dfff':'#3a1a5c'},16+v*58,9+i*1.8+sin(t+i)*.6,min(1,sin(v*PI)*4))}}
// Phase: a one-bit moon whose lit part is your charge
function phase(S){const t=S.t,lo=S.low>.5,ch=S.chg>.5,l=S.lvl/100,dk=G.dark,P='#f6f1df',K='#17141f',on=dk?P:K,off=dk?K:P,rs=floor(t*(ch?8:3))%64;
 for(let i=0;i<9;i++){const x=22+hash(i*3+1)*42,y=7+hash(i*7+2)*11,q=sin(t*(1+hash(i)*2)+i*2);if(hypot(x-43,y-13)<8.5||q<-.2)continue;gshow(q>.6?[[1,0,1,on],[0,1,3,on],[1,2,1,on]]:[[1,1,1,on]],x,y)}
 gshow(gkeep('moon',[rs,round(l*50),dk,ch]+'',()=>{const g=grid(40,30),R=13.2,Q=rs/64*TAU;for(let j=0;j<30;j++)for(let i=0;i<40;i++){const x=(i+.5-20)/R,y=(j+.5-15)/R,d=x*x+y*y;if(d>1){continue}const z=sqrt(1-d),lon=atan2(x,z)+Q,lat=Math.asin(y);let cr=0;for(let k=0;k<9;k++){const a=hash(k*5)*TAU,b=(hash(k*9+1)-.5)*2,r=.2+hash(k*3+2)*.24,dl=((lon-a+PI)%TAU+TAU)%TAU-PI,e=hypot(dl*cos(lat),lat-b)/r;if(e<1)cr=max(cr,e>.78?-.25:.42)}
   const ph=(1-2*l)*sqrt(max(0,1-y*y)),lit=clamp((ph<=-.98?1:(x*-1-ph)*2.4+.5)),edge=d>.86,v=lit*(1.02-cr*.9-max(0,d-.55)*.5);gput(g,i,j,v>bay(i,j)?P:K);if(edge&&d>.9)gput(g,i,j,dk?(lit>.3?P:'#8f8a9c'):K)}return g}),43-10,13.1-7.5);
 // a probe on a slow orbit; it speeds up on charge and parks when low
 const a=lo?.4:t*(ch?2.6:.9),ox=43+cos(a)*13.5,oy=13+sin(a)*3.4;if(sin(a)>-.15||hypot(ox-43,oy-13)>7)gbit(['o.k.o','okkko','o.k.o'],{k:on,o:on},ox-1.2,oy-.7);
 view(S,'phase',[ch,floor(t*(ch?10:4))%16]+'',l>.45?on:off,(g,inn)=>{const s=floor(t*(ch?10:4))%16;for(let j=43;j<73;j++)for(let i=51;i<121;i++)if(inn(i,j)){const v=(51+70*l-i)/(l>.97?1:26)+(l>.97?1:.5)-.34*max(0,(j-46)/27)-(ch?.3*(.5+.5*sin((i-s*TAU*1.27)*.31)):0);gput(g,i,j,v>bay(i,j+(s>>2))?on:off)}},2,l>.45?off:on);
 if(lo)snooze(54,12,t)}
// Ember: a real little fire simulation, drawn with five colours
function ember(S){const t=S.t,lo=S.low>.5,ch=S.chg>.5,l=S.lvl/100,w=38,h=15,env=x=>sin(clamp((min(x,w-1-x)+.6)/11)*PI/2)**.8,K=lo?['','#4a1f2c','#8f2f35','#e0563c','#ffb070']:ch?['','#1c5fb8','#25b8c8','#6ff0b0','#f2fff0']:['','#a32a2f','#f0562e','#ffab32','#fff2b0'];
 if(!S.fire||S.fire.length!=w*h)S.fire=Array(w*h).fill(0),S.fk=0;const F=S.fire;S.fa=min(.3,(S.fa||0)+S.dt);let n=0;if(!S.fk)n=26;while(S.fa>1/16){S.fa-=1/16;n++}
 for(;n>0;n--){S.fk++;const pw=lo?.42:lerp(.72,1,l)*(ch?1.12:1);for(let x=0;x<w;x++){const e=.3+.7*env(x);const tg=.5+.5*sin(x*.52+S.fk*.05)*sin(x*.23-S.fk*.083+1);F[(h-1)*w+x]=pw*e*(.62+.5*tg)*(.72+.5*hash(x*3.1+S.fk*1.7))*(lo?hash(floor(x/5)+floor(S.fk/14)*3)>.6?1:.3:1)}
  for(let y=0;y<h-1;y++)for(let x=0;x<w;x++){const r=hash(x*7.13+y*3.7+S.fk*.917),x2=x+floor(r*3)-1,a=x2<0||x2>=w?0:F[(y+1)*w+x2],b=F[(y+1)*w+x];F[y*w+x]=max(0,(a*.7+b*.3)-hash(x*1.9+y*5.3+S.fk*2.3)*lerp(.21,.15,l))}}
 S.fid=S.fid||Math.random();gshow(gkeep('fire',[S.fid,S.fk,lo,ch]+'',()=>{const g=grid(w*2,h*2+8);
  // each column stands on the battery's rounded top, and the fire thins out towards its sides and tips
  for(let x=2;x<w-2;x++){const m=max(0,4.75-min(x,w-1-x)-.5),dn=round((4.75-sqrt(4.75**2-m*m))*2),v=env(x);for(let y=0;y<h;y++){const up=(h-1-y)/h,tip=.5+.5*sin(x*.62+sin(S.fk*.09+y*.3)*1.1+S.fk*.035),k=dpick(K,F[y*w+x]*1.12-(1-v)*up*.75-(1-tip)*up*.62-max(0,4-y)*.09,x,y);if(k)grc(g,x*2,y*2+dn,2,2,k)}}return g}),24,6);
 view(S,'ember',[lo,ch,floor(t*7)%28]+'',lo?'#1f0c12':ch?'#0c2440':'#3a0f14',(g,inn)=>{const q=floor(t*7)%28*TAU/28,L=lo?['#1f0c12','#6a2530','#c8453c','#ff9a5c']:ch?['#0f3a78','#1f86c8','#3fe0b0','#e0fff0']:['#6e1a26','#e0452c','#ff9f2e','#ffe88a'],bg=G.dark?'#17131c':'#fff6ec';for(let j=43;j<73;j++)for(let i=51;i<121;i++)if(inn(i,j)){const a=i>>1,b=j>>1,e=(51+70*l-i+sin(b*.9+q)*3)/12+.5;gput(g,i,j,l<.97&&e<bay(a,b)?bg:dpick(L,.92-(j-43)/30*.7+sin(a*.42+q)*.14+sin(a*.23-b*.6-q)*.16,a,b))}},1);
 for(let i=0;i<(lo?2:5);i++){const v=(t*(.35+hash(i)*.3)+hash(i+5))%1,s=floor(t*(.35+hash(i)*.3)+hash(i+5));c.globalAlpha=1-v;gshow([[0,0,1,K[3]],[0,1,1,K[3]]],26+hash(s+i*3)*34+sin(v*8+i)*1.4,17-v*11)}c.globalAlpha=1}

// Tube: an old television showing a soft pixel sky
const puffs=(g,list,ok,K)=>{const m=new Set(),k=(i,j)=>j*g.w+i;for(const[x,y,r]of list)goval(g,x,y,r,r*.92,'',(i,j)=>{if(ok(i,j)&&i>=0&&i<g.w&&j>=0&&j<g.h)m.add(k(i,j));return false});
 for(const[x,y,r]of list)for(let j=floor(y-r-1);j<=y+r+1;j++)for(let i=floor(x-r-1);i<=x+r+1;i++)if(ok(i,j)&&!m.has(k(i,j))&&(m.has(k(i-1,j))||m.has(k(i+1,j))||m.has(k(i,j+1))||m.has(k(i,j-1))))gput(g,i,j,K[0]);
 for(const q of m)g.d[q]=K[1];for(const[x,y,r]of list)goval(g,x+r*.1,y+r*.42,r*.8,r*.62,K[2],(i,j)=>m.has(k(i,j)))};
const BIRD=['....bbb..','...bbbbb.','...bbkbbo','bb.bbbbb.','.bbdbbww.','.bddbwww.','..bbwww..','...k.k...'];
function tube(S){const t=S.t,lo=S.low>.5,ch=S.chg>.5,l=S.lvl/100,st=floor(t*(ch?12:6))%96,gl=lo&&t%2.8<.34,K=lo?['#7a4fb0','#f3d9ee','#cfa6d8']:['#3f66e8','#eef2ff','#bcc8f8'],SK=lo?['#6a5fae','#9a86cc','#c9b0e0','#ecd6ee']:['#5cabf2','#8accfa','#bce5ff','#f0fbff'];
 // clouds slip out from behind the set
 for(const[x,y,q,v]of[[26.5,15.2,0,1],[60,14.4,1,-1]])gshow(gkeep('tcloud',[q,lo]+'',()=>{const g=grid(44,24);puffs(g,q?[[13,15,6],[22,11,8],[32,15,6]]:[[10,15,5],[19,12,7],[28,10,6.4],[35,15,5]],(i,j)=>j<20,K);return g}),x-11+sin(t*.35*(ch?2:1)+q*2)*2.2*v,y-6+sin(t*.8+q)*.5);
 // rabbit ears, waving a little; the tips blink while charging
 const m=gk(1),tip=ch?(floor(t*4)%2?'#ffd84a':'#fff3b0'):lo?'#8f8bb0':'#ff6f91';for(const s of[-1,1]){const X=43+s*(9.5+sin(t*1.4+s)*.5)+(lo?s*2.4:0),Y=lo?11.5:8.6,n=22,o=[];for(let i=0;i<=n;i++)gshow([[0,0,i<9?2:1,m]],43+s*1.5+(X-43-s*1.5)*i/n,19.6+(Y-19.6)*i/n);gshow([[0,0,2,tip],[0,1,2,tip]],X-.25,Y-.6);
  if(ch)for(let i=0;i<2;i++){const v=(t*1.3+i*.5)%1;c.globalAlpha=(1-v)*.9;for(let a=-2;a<=2;a++)gshow([[0,0,1,'#ffd84a']],X+cos(a*.36+(s<0?PI:0))*(1.6+v*4.5),Y+sin(a*.36)*(1.6+v*4.5));c.globalAlpha=1}}
 view(S,'tube',[st,lo,ch,gl&&floor(t*18)%4]+'',lo?'#f6e4f4':'#eef6ff',(g,inn)=>{const q=st/96*TAU;
  for(let j=43;j<73;j++)for(let i=51;i<121;i++)if(inn(i,j)){const d=hypot((i-86)*.62,(j-39)*1.25)/(ch?33:28),v=1-d+(hash(i*3.1+j*7.7)-.5)*.16+sin(q)*.04;gput(g,i,j,SK[max(0,min(3,floor(v*3.6+.75)))])}
  const w=x=>51+((x-51)%96+96)%96-10,dr=st;puffs(g,[[57,62,6],[65,67,7],[51,68,8],[74,72,6],[116,60,6.5],[108,65,6.5],[122,67,8],[99,71,6]].map(([x,y,r],i)=>[x+sin(q+i)*.8,y+cos(q+i*2)*.5,r]),inn,K);
  puffs(g,[[0,71,5.5],[8,68,6.5],[17,71,5.5]].map(([x,y,r])=>[w(52+x+dr),y,r]).filter((p,i,a)=>max(...a.map(z=>z[0]))-min(...a.map(z=>z[0]))<30),inn,K);
  // glass: scan lines, a bright band rolling down, and a torn picture when it is nearly empty
  const rb=43+(st%48)*30/48;for(let j=43;j<73;j++)for(let i=51;i<121;i++)if(inn(i,j)){const p=j*g.w+i;if(j%2)g.d[p]=mixh(g.d[p],'#ffffff',.24);if(abs(j-rb)<2)g.d[p]=mixh(g.d[p],'#ffffff',.3);if(gl){const h=hash(i*1.7+j*9.1+floor(t*18));if(h>.45)g.d[p]=h>.75?'#f4f0ff':'#4b4470'}}
  goval(g,57,47,3,1.2,'#ffffff',inn)},0,lo?'#6a2f86':'#263f9e');
 // moulded case over the plain one, with a dial and little feet
 gshow(gkeep('tcase',lo,()=>{const g=grid(180,86),C=G.dark?['#8d92a0','#b9becb','#6b7080','#4d515f']:['#5d626e','#8b909d','#444853','#2e313a'],rin=(i,j,a,b,e,f,r)=>{const x=max(a+r-i-.5,i+.5-e+r,0),y=max(b+r-j-.5,j+.5-f+r,0);return i>=a&&i<e&&j>=b&&j<f&&x*x+y*y<=r*r};
  for(let j=39;j<78;j++)for(let i=47;i<125;i++)if(rin(i,j,47,39,125,77,7)&&!rin(i,j,51,43,121,73,6.5))gput(g,i,j,j<41?C[1]:j>74?C[2]:rin(i,j,50,42,122,74,7.5)?C[3]:i<49?C[1]:C[0]);
  grc(g,125,51,6,14,C[0]);grc(g,125,51,6,1,C[1]);grc(g,125,64,6,1,C[2]);goval(g,128.5,55.5,1.7,1.7,'#f4f0e4');grc(g,127,60,3,1,C[3]);grc(g,127,62,3,1,C[3]);
  for(const x of[56,110])for(let j=0;j<4;j++)grc(g,x+(x<80?-1:1)*(j>>1),77+j,4,1,j<3?C[2]:C[3]);grc(g,80,38,12,2,C[2]);grc(g,82,37,8,1,C[0]);return g}),0,0);
 // a small bird uses it as a perch
 const hop=lo?0:max(0,sin(t*(ch?6:2.2)))**6*2,bx=49.6,sl=lo||t%3.3<.16;gbit(BIRD.map((r,i)=>i==2&&sl?'...bbbbbo':r),{b:lo?'#c9a45c':'#ffc93c',d:lo?'#9a7a42':'#eb9a24',w:'#ffffff',k:G.dark?'#20264a':'#1b2458',o:'#ff6f3c'},bx-1.7,15.6-hop);
 if(ch)for(let i=0;i<5;i++){const v=(t*.6+i/5)%1;gbit(['.k.','kkk','.k.'],{k:['#ffd84a','#8accfa','#ff8fb0'][i%3]},26+hash(i+floor(t*.6+i/5)*3)*34,17-v*10,sin(v*PI))}if(lo)snooze(59,13,t)}

/* ---------- GLIMMER, redrawn: a jar of fireflies in a moonlit wood ---------- */
const pine=(g,ok,x,y,h,f,f2)=>{for(let j=0;j<h;j++){const w=(j%5)*.55+j*.27;for(let i=round(x-w);i<=round(x+w);i++)if(ok(i,y-h+j))gput(g,i,y-h+j,i<x-w*.2?f2:f)}};
const shroom=(g,x,y,h,R,K,b)=>{for(let j=0;j<h;j++)grc(g,x-1-(j>h-3?1:0),y-j-1,3+(j<2?1:0),1,j>h-3?'#fff6e6':'#e6d6cf');const Y=y-h;for(let j=0;j<=R*.95;j++){const w=R*sqrt(1-(1-j/(R*.95))**2*.96);for(let i=round(x-w);i<=round(x+w);i++){const u=(i-x)/R,v=j/R;gput(g,i,round(Y-R*.95+j),v>.78?K[3]:u<-.15&&v<.55?K[1+b]:K[u>.5?0:1])}}
 for(const[a,q]of[[-.45,.42],[.2,.28],[.55,.62],[-.05,.66]])grc(g,x+a*R,Y-R*.95+q*R,R>5?2:1,R>5?2:1,'#ffffff')};
function glade(S){const t=S.t,lo=S.low>.5,ch=S.chg>.5,f=S.chg,l=S.lvl/100,q=floor(t*4)%24,pu=lo?0:.5+.5*sin(t*(ch?3.4:1.7)),GL=ch?'#ffd23f':lo?'#ffb45c':'#d4ff5c';
 // soft light behind everything
 if(!lo)for(const[x,y,r,k,a]of[[43,14,13,GL,.3],[29,16,8,'#3fe8d8',.26],[57,17,6.5,'#ff7ad0',.26]]){const w=c.createRadialGradient(x,y,0,x,y,r);w.addColorStop(0,k+'ff');w.addColorStop(.5,k+'55');w.addColorStop(1,k+'00');c.globalAlpha=a*(.65+.35*pu)*(G.dark?1:.8);c.fillStyle=w;c.fillRect(x-r,max(5,y-r),r*2,20-max(5,y-r))}c.globalAlpha=1;
 view(S,'glade',[q,lo,ch]+'',lo?'#3a1430':'#0b1a44',(g,inn)=>{const K=lo?['#3a1a45','#7a2c55','#c4505c','#ff9a6a']:ch?['#12306a','#1f7a86','#5fcf8f','#f4ee8a']:['#142463','#24509a','#3a93b0','#8fe3b8'];
  for(let j=43;j<73;j++)for(let i=51;i<121;i++)if(inn(i,j))gput(g,i,j,dpick(K,(j-43)/27+(ch?.12*sin(i*.12+q/24*TAU):0),i,j));
  goval(g,61,50,4.6,4.6,lo?'#ffc9a0':'#fff6cf',inn);if(!lo)goval(g,63,48.6,3.6,3.6,K[0],inn);for(let i=0;i<14;i++){const x=68+floor(hash(i)*50),y=44+floor(hash(i+30)*9);if(inn(x,y)&&(i+q)%6)gput(g,x,y,'#ffffff')}
  const A=lo?['#6a2a4e','#7d3557']:['#1f5a80','#2a7090'],Z=lo?['#33142f','#45203c']:['#0d2d47','#163f58'];
  for(let i=0;i<11;i++)pine(g,inn,53+i*6.8,72,13+hash(i+2)*7,A[0],A[1]);for(let i=0;i<8;i++)pine(g,inn,50+i*10.2,74,11+hash(i+9)*8,Z[0],Z[1]);
  if(!lo)for(let i=0;i<9;i++){const x=54+floor(hash(i*3)*64+sin(q/24*TAU+i)*2),y=58+floor(hash(i*5+1)*12+cos(q/24*TAU+i*2)*1.5);if((q+i*5)%24<15&&inn(x,y)){gput(g,x,y,GL);if(inn(x+1,y))gput(g,x+1,y,'#fffbd0')}}});
 // mushrooms that glow and fade
 const b=pu>.55?1:0,M=lo?[['#6b5a72','#8f7a90','#a892a6','#5a4a60'],['#7a5560','#a07580','#b88d96','#65454f']]:[['#1c93a6','#2fd0cf','#8ffff0','#147486'],['#c23f96','#ff6fc4','#ffb8e6','#9a2f78']];
 gshow(gkeep('gshr',[b,lo]+'',()=>{const g=grid(80,30);shroom(g,12,28,8,7.4,M[0],b);shroom(g,22,28,4,4.4,M[1],b);shroom(g,66,28,6,5.6,M[1],b);shroom(g,58,28,3,3.4,M[0],b);shroom(g,3,28,3,3,M[1],b);return g}),23,6.3);
 // the jar
 gshow(gkeep('gjar',[lo,ch]+'',()=>{const g=grid(24,28),C=G.dark?'#cfeaff':'#4f7fa8',I=lo?'#33253f':'#17365a',in2=(i,j)=>{const x=max(4.5-i-.5,i+.5-16.5,0),y=max(11-j-.5,j+.5-22,0);return x*x+y*y<=16};for(let j=5;j<27;j++)for(let i=0;i<22;i++)if(in2(i,j))gput(g,i,j,!in2(i-1,j)||!in2(i+1,j)||!in2(i,j-1)||!in2(i,j+1)?C:I);
  grc(g,5,4,11,3,C);grc(g,4,1,13,4,'#b9834a');grc(g,4,1,13,1,'#e6b87a');grc(g,4,4,13,1,'#8a5a30');for(let i=5;i<16;i+=3)grc(g,i,2,1,2,'#96653a');
  grc(g,4,6,13,1,'#ff6f7d');grc(g,14,7,2,3,'#ff6f7d');grc(g,17,7,1,2,'#d94a5c');
  for(const[i,j,h]of[[3,11,7],[4,10,2],[3,20,2]])grc(g,i,j,1,h,'#ffffff');for(let i=5;i<17;i++){const h=1+floor(hash(i)*3);grc(g,i,25-h,1,h,lo?'#6d6440':'#3f9a5c')}return g}),43-5.3,6.4);
 gshow(turf('gturf',lo,floor(t*2.2)%6,lo?['#5d5638','#8f8350','#b8a866']:['#17694f','#2fa35a','#86dc5a']),17,16.6);
 // fireflies: a few stay in the jar, the rest roam all the way round the battery. More charge, more of them; charging makes them race with tails
 const spark=(x,y,v,R)=>{if(y<6.8)return;const w=c.createRadialGradient(x,y,0,x,y,R);w.addColorStop(0,GL+'e0');w.addColorStop(.45,GL+'50');w.addColorStop(1,GL+'00');c.globalAlpha=v;c.fillStyle=w;c.fillRect(x-R,y-R,R*2,R*2);c.globalAlpha=min(1,v+.35);gshow([[0,0,2,'#fffde0'],[0,1,2,GL]],x-.5,y-.5)};
 const glow=i=>lo?.5+.3*sin(t*1.6+i*2):.45+.55*(.5+.5*sin(t*2.8+i*1.9));
 for(let i=0;i<(lo?1:3);i++){const a=t*(.6+hash(i)*.5)*(lo?.3:1)+i*2.4;spark(43+sin(a)*3.3,lo?15.4+sin(t*.7)*.5:13.4+cos(a*1.37+i)*3.1,glow(i),2.6)}
 S.w=(S.w||0)+S.dt*lerp(lo?.12:.3,1.15,f);const n=lo?3:7+round(l*7);
 // each has its own lane: some hug the battery, some wander right out to the edges
 const lane=(i,w)=>{const o=w*(i%2?-1:1)+(i>>1)*2.4+(i%2)*1.2+sin(w*.9+i*1.7)*.3,k=(i*.618)%1,r=k+sin(w*1.7+i*2.1)*.16;return[45.5+cos(o)*(23+clamp(r)*5.5),28.5+sin(o)*(13+clamp(r)*8.5)+sin(w*2.6+i)*.9]};
 for(let i=0;i<n;i++){const v=glow(i+3),[x,y]=lane(i,S.w);if(f>.5)for(let k=1;k<6;k++){const[X,Y]=lane(i,S.w-k*.05);if(Y<6.8)continue;c.globalAlpha=v*(.65-k*.11);gshow([[0,0,1,GL]],X,Y)}spark(x,y,v,3+(i%3)*.6)}c.globalAlpha=1;
 if(lo)snooze(50,11,t)}

/* ---------- PARTY: mirror balls and plasma ---------- */
const NEON=['#ff4fa3','#ffd23f','#3fe0ff','#8b6bff','#5fe08a'];
// a mirror ball: square mirrors wrapped round a sphere, each catching the light as it turns. R is in cells, q one of 60 steps
const mball=(id,R,q,lo,ch)=>gkeep(id,[q,lo,ch]+'',()=>{const n=ceil2(R)+1,g=grid(n*2,n*2),A=R>11?20:14,L=R>11?9:7,rot=q/60*TAU;
 for(let j=0;j<n*2;j++)for(let i=0;i<n*2;i++){const x=(i+.5-n)/R,y=(j+.5-n)/R,d=x*x+y*y;if(d>1)continue;const z=sqrt(1-d),u=((atan2(x,z)+rot)/TAU*A%A+A)%A,v=(Math.asin(y)/PI+.5)*L,a=floor(u),b=floor(v),h=hash(a*7.3+b*13.1),lit=clamp(.62-x*.34-y*.46+(h-.5)*.55-(d>.8?.22:0));
  const seam=(u-a<.2&&z>.45)||v-b<.2,K=lo?['#33324a','#4d4c6b','#6b6a8c','#8d8cad']:ch?['#8a5a1c','#d99a2b','#ffd35c','#fff6cf']:['#4a4a86','#7f86c4','#b9c4f2','#ffffff'];let f=K[min(3,floor(lit*4))];
  // some mirrors throw back a coloured lamp
  if(!lo&&h>.6&&lit>.3)f=mixh(NEON[(a+b*2)%5],'#ffffff',lit>.75?.45:.12);if(seam)f=mixh(f,lo?'#26253a':'#2c2a5c',.5);gput(g,i,j,f)}return g});
// soft beams made of dots, fanning out from the ball
const beams=(id,q,n,cx,cy,r0,ch)=>gkeep(id,[q,ch]+'',()=>{const g=grid(104,30),D=G.dark?.62:.8;for(let j=0;j<30;j++)for(let i=0;i<104;i++){const x=i+.5-cx,y=(j+.5-cy)*1.15,d=hypot(x,y);if(d<r0)continue;const a=((atan2(y,x)+q/60*TAU/n*5)/TAU*n%n+n)%n,k=floor(a),w=a-k,v=D*(1-abs(w-.36)/.36)*clamp(1.1-(d-r0)/27)*clamp((50-abs(i-52))/16);if(w<.72&&v>bay(i,j))gput(g,i,j,NEON[k%5])}return g});
// coloured spots sliding over the inside of the battery
const spots=(g,inn,q,lo,ch)=>{for(let j=43;j<73;j++)for(let i=51;i<121;i++)if(inn(i,j))gput(g,i,j,lo?((i+j)%4==0&&j>50?'#ff7a72':j<53?'#8a2f4a':j<63?'#b03c50':'#d64a55'):j<53?'#2b1a5e':j<63?'#3a1f78':'#4c2790');if(lo)return;
 for(let s=0;s<15;s++){const row=s%3,x=51+(((s*14.3+q/60*70*(row==1?-1:1))%70)+70)%70,y=48.5+row*9.4+sin(s*2.1)*1.6,k=NEON[(s*2+row)%5];for(const o of[-70,0,70]){goval(g,x+o,y,4,2.9,mixh(k,'#3a1f78',.42),inn);goval(g,x+o,y,2.7,1.9,k,inn);goval(g,x+o-.6,y-.4,1.1,.8,'#ffffff',inn)}}};
const glint=(x,y,v,k='#ffffff')=>{const a=sin(clamp(v)*PI);if(a<=0)return;gbit(a>.6?['..k..','..k..','kkkkk','..k..','..k..']:['.....','..k..','.kkk.','..k..'],{k},x-1.25,y-1.25,min(1,a*1.4))};
const confetti=(t,n,sp)=>{for(let i=0;i<n;i++){const q=t*sp*(1+hash(i)*.5)+hash(i+4),v=q%1,s=floor(q),X=24+hash(s*3+i*7)*38+sin(v*8+i)*1.6,Y=7+v*13,f=floor(t*7+i)%3;c.globalAlpha=min(1,sin(v*PI)*2.5);gshow(f==0?[[0,0,2,NEON[i%5]]]:f==1?[[0,0,1,NEON[i%5]],[0,1,1,NEON[i%5]]]:[[0,0,2,NEON[i%5]],[0,1,2,NEON[i%5]]],X,Y)}c.globalAlpha=1};
// Disco: one big mirror ball, beams, and lights sliding over the battery
function disco(S){const t=S.t,lo=S.low>.5,ch=S.chg>.5;S.d=(S.d||0)+S.dt*(lo?0:ch?2:1);const q=floor(S.d*12)%60,by=13.3+(lo?.2:sin(t*1.8)*.25);
 if(!lo)gshow(beams('dbeam',floor(S.d*15)%60,10,52,14.6,14,ch),17,6);
 c.fillStyle=lo?gk(1):G.dark?'#cfd3f5':'#6d6fa8';c.fillRect(42.75,4,.5,by-9.5);
 const o=mball('dball',12.6,q,lo,ch),m=(ceil2(12.6)+1)*GQ;gshow(o,43-m,by-m);
 view(S,'disco',[lo?0:q,lo,ch]+'',lo?'#141322':'#1d0f45',(g,inn)=>spots(g,inn,q,lo,ch));
 if(!lo)for(let i=0;i<4;i++){const u=S.d*.8+i*.27,s=floor(u);glint(43+(hash(s*3+i)-.5)*9,by+(hash(s*5+i*2)-.5)*8,(u%1)*2.2)}
 if(ch)confetti(t,12,.55);if(lo)snooze(51,11,t)}
// Boogie: a little ball over a light-up floor, with two friends dancing to it
const DAN=[{c:'#ff7fb8',h:'#ffb6d8',s:'#e0569a',d:'#b43a7a',b:'#ffd1e4'},{c:'#4fc3ff',h:'#a5e2ff',s:'#2f9fe0',d:'#2076b0',b:'#ffb3c8'}];
function boogie(S){const t=S.t,lo=S.low>.5,ch=S.chg>.5;S.d=(S.d||0)+S.dt*(lo?0:ch?1.6:1);const q=floor(S.d*12)%60,bt=S.d*2.1,b=floor(bt*2)%4,fr=bt*2%1;
 if(!lo)gshow(beams('bbeam',floor(S.d*15)%60,8,52,10,9,ch),17,6);
 view(S,'floor',[lo?0:floor(S.d*4.2)%20,lo,ch]+'',lo?'#141322':'#1b1040',(g,inn)=>{const w=floor(S.d*4.2)%20;for(let j=43;j<73;j++)for(let i=51;i<121;i++)if(inn(i,j)){const a=floor((i-51)/7),r=floor((j-43)/7.5),e=(i-51)%7==0||(j-43)%7.5<1,h=hash(a*5.1+r*9.7+w*3.3),on=(a+r+w)%2==0,k=NEON[floor(hash(a*3.7+r*7.9+floor((w+a)/2))*5)%5];gput(g,i,j,e?'#191033':lo?((a+r)%2?'#e0525a':'#9c3550'):on?(h>.72&&(i-51)%7<3&&(j-43)%7.5<4?'#ffffff':k):mixh(k,'#24145a',.66))}});
 for(const s of[0,1]){const up=!lo&&(b+s)%2==0,jump=up?sin(fr*PI)*1.5:0,sq=lo?1:!up&&fr<.35?1:0,sw=[-1,1,1,-1][(b+s)%4]*(lo?0:1);gshow(gkeep('dan',[s,sq,sw,up,lo,ch,b]+'',()=>{const g=grid(34,30);bud(g,5,7,DAN[s],{eye:lo?'shut':'happy',sq,step:sw,al:lo?2:up?-6:sw>0?-3:0,ar:lo?2:up?-6:sw<0?-3:0,mouth:lo?'dot':up?'open':'smile'});
   const Y=7+sq;if(s){grc(g,8,Y+4,20,4,'#1c1726');grc(g,10,Y+5,3,1,'#ffffff');grc(g,20,Y+5,3,1,'#ffffff')}else{grc(g,11,Y-3,5,3,'#ffd23f');grc(g,19,Y-3,5,3,'#ffd23f');grc(g,16,Y-2,3,2,'#ff9f2e')}return g}),(s?54.5:31.5)-8.4+sw*.35,20-13-jump)}
 c.fillStyle=lo?gk(1):G.dark?'#cfd3f5':'#6d6fa8';c.fillRect(42.75,4,.5,3.5);const o=mball('bball',7.6,q,lo,ch),m=(ceil2(7.6)+1)*GQ,by=11.2;gshow(o,43-m,by-m);
 if(!lo)for(let i=0;i<2;i++){const u=S.d*.9+i*.45,s=floor(u);glint(43+(hash(s*3+i)-.5)*5,by+(hash(s*5+i*2)-.5)*5,(u%1)*2.2)}
 if(ch)confetti(t,10,.5);if(lo)snooze(58,11,t)}
// Plasma: a glass globe full of tame lightning
function plasma(S){const t=S.t,lo=S.low>.5,ch=S.chg>.5,q=floor(t*(ch?20:lo?6:14))%72,K=lo?['#3a2a55','#8a5aa0','#d6a8e0']:ch?['#1a6f9a','#3fe0ff','#f0ffff']:['#7a2bd0','#ff5fd2','#fff0ff'],R=12.4;
 gshow(gkeep('plas',[q,lo,ch]+'',()=>{const g=grid(34,34),X=17,Y=15,a0=q/72*TAU;
  for(let j=0;j<30;j++)for(let i=0;i<34;i++){const x=i+.5-X,y=j+.5-Y,d=hypot(x,y)/R;if(d<=1)gput(g,i,j,d>.92?(lo?'#5b5678':'#b9a8ff'):(lo?.16:.42)*(1-d)+(d>.75?.1:0)>bay(i,j)*.5?K[0]:lo?'#17142a':'#1c0f3d')}
  const n=lo?1:ch?7:5;for(let k=0;k<n;k++){const a=a0*(k%2?-1:1)+k*TAU/n+sin(a0*3+k*2)*.35;let px0=X,py=Y;for(let r=1;r<=R*.9;r+=.5){const w=sin(r*.9+q*1.7+k*3)*.16+(hash(floor(r/2)+q*3+k*17)-.5)*.34,x=X+cos(a+w)*r,y=Y+sin(a+w)*r,s=max(1,ceil2(hypot(x-px0,y-py)));for(let u=1;u<=s;u++){const i=floor(lerp(px0,x,u/s)),j=floor(lerp(py,y,u/s));gput(g,i,j,r<R*.55?K[2]:K[1]);if(r<R*.35)gput(g,i+1,j,K[1])}px0=x;py=y}if(!lo)goval(g,px0,py,1.4,1.4,K[1])}
  goval(g,X,Y,2.7,2.7,K[1]);goval(g,X,Y,1.7,1.7,K[2]);
  // shine on the glass, then the stand
  for(const[i,j]of[[-7,-6],[-6,-7],[-5,-8],[-8,-5],[-8,-4]])gput(g,X+i,Y+j,'#ffffff');grc(g,X-6,26,12,1,gk(1));grc(g,X-7,27,14,3,gk(0));return g}),43-8.5,20.3-14.8);
 view(S,'plasb',[q%36,lo,ch]+'',lo?'#141322':ch?'#0a3350':'#2a0d55',(g,inn)=>{const a=q%36/36*TAU,L=lo?['#7a2a45','#b83c50','#ff6f66']:ch?['#0d3a66','#1673a8','#2fc4ea','#c8fbff']:['#2a1060','#5a1fa0','#b43fd6','#ffa0ec'];for(let j=43;j<73;j++)for(let i=51;i<121;i++)if(inn(i,j)){const x=i>>1,y=j>>1,v=.5+.25*sin(x*.33+a)+.22*sin(x*.19-y*.5-a*2)+.2*sin(hypot(x-43,y-20)*.55-a);gput(g,i,j,dpick(L,v*.95,x,y))}});
 if(!lo)for(let i=0;i<(ch?7:4);i++){const v=(t*(.5+hash(i)*.3)+hash(i+2))%1,a=hash(i*3+floor(t*(.5+hash(i)*.3)+hash(i+2)))*PI;c.globalAlpha=1-v;gshow([[0,0,1,K[1]],[0,1,1,K[2]]],43+cos(a)*(7+v*10)*(i%2?1:-1),13-sin(a)*(2+v*4));}c.globalAlpha=1;if(lo)snooze(52,11,t)}

/* ---------- GAMING ---------- */
const DASH=['..ooooo.','.ohhhhho','ohhsssso','ohhsssso','.oosssso','..occco.','..occco.'];
const dash=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5;pbat(S,'#5cc8b8');S.d=(S.d||0)+S.dt*(lo?0:ch?34:19);const rx=30,P={o:G.dark?'#4d8f96':'#1d3b46',h:ch?'#ffc933':'#2fb5a4',s:'#ffd9b5',c:'#ff7a59'},gap=30;
 if(lo){dotp(rx+8,B.y-8,'#ff7a59',2,1);spr(DASH,P,36,B.y-8);dotp(37,B.y-2,P.o,7,2);dotp(41,B.y-5,'#1d3b46',1,1);dotp(43,B.y-5,'#1d3b46',1,1);zz(46,B.y-9,t);return}
 let h=0;for(let i=-1;i<3;i++){const X=62-((S.d+i*gap)%(gap*2)+gap*2)%(gap*2)+gap*.35,dx=X-rx-2;if(dx>-9&&dx<11)h=max(h,sin((dx+9)/20*PI)*5.2);if(X<24||X>58)continue;const k=floor((S.d+i*gap)/(gap*2))+i;
  if((k&1)==0){dotp(X,B.y-4,'#7a4a24',5,4);dotp(X+1,B.y-3,'#d99a55',3,2);dotp(X+1,B.y-3,'#ffd9a0')}else{dotp(X+2,B.y-5,'#4b8f3a',2,1);dotp(X,B.y-4,'#4b8f3a',5,4);dotp(X+1,B.y-4,'#8edb6b',2,3);dotp(X+3,B.y-2,'#2f6a2a')}}
 for(let i=0;i<4;i++){const X=62-(S.d+i*gap/2+7)%(gap*2);if(X<rx+7||X>59)continue;const w=[3,2,1,2][floor(t*7+i)%4],y=B.y-11+(i%2);dotp(X+(3-w)/2,y,'#ffce3a',w,4);if(w>1)dotp(X+(3-w)/2,y,'#fff2b0',1,3)}
 for(let i=0;i<4;i++){const X=62-(S.d+i*gap/2+7)%(gap*2),k=(rx+7-X)/6;if(k>0&&k<1)for(let j=0;j<4;j++)dotp(rx+7+[-1,1,-1,1][j]*k*4,B.y-9+[-1,-1,1,1][j]*k*3,'#ffe27a')}
 const y=B.y-9-h,f=floor(S.d*.32)%2,air=h>.8;spr(DASH,P,rx,y);dotp(rx+4,y+2,'#1d2b33',1,2);dotp(rx+6,y+2,'#1d2b33',1,2);dotp(rx+1,y+1,'#ffffff80',2,1);dotp(rx+3,y+4,'#ff9fae');
 const sc=floor(t*9)%2;dotp(rx-1,y+5,'#ff5d6c',3,1);dotp(rx-3,y+5-sc,'#ff5d6c',2,1);dotp(rx-5,y+4+sc,'#ff5d6c',2,1);
 if(air){dotp(rx+1,y+7,P.o,3,1);dotp(rx+5,y+6,P.o,3,1)}else if(f){dotp(rx+2,y+7,P.o,2,2);dotp(rx+6,y+7,P.o,2,1)}else{dotp(rx+1,y+7,P.o,2,1);dotp(rx+5,y+7,P.o,2,2)}
 if(ch)for(let i=0;i<7;i++){const q=(t*2+i/7)%1;dotp(rx-2-q*7,y+1+hash(i)*7,['#ffe066','#ff8fd0','#7dffd8'][i%3],q<.5?2:1,1)}else if(!air&&f)dotp(rx-2,B.y-1,G.dark?'#d8d5e8':'#a5a1b8',2,1)});
const TET=[[0,[[0,0],[1,0],[0,1],[1,1]],'#ffd23f'],[2,[[0,0],[1,0],[2,0],[3,0]],'#55cff2'],[8,[[0,0],[1,0],[2,0],[0,1]],'#ff9d4d'],[6,[[0,0],[1,0],[0,1],[1,1]],'#ff7aa8'],[2,[[0,1],[1,1],[2,1],[3,1]],'#6bdc7f'],[8,[[1,1],[2,1],[3,1],[3,0]],'#a58bff']];
const blok=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5;pbat(S,'#a58bff');S.d=(S.d||0)+S.dt*(lo?0:ch?1.9:.9);const T=TET.length+1.3,q=lo?3.99:S.d%T,x0=25,cell=(X,Y,f,g)=>{dotp(X,Y,f,3,3);dotp(X,Y,'#ffffff66',3,1);dotp(X,Y+2,'#00000024',3,1)};
 TET.forEach(([cx,cs,f],i)=>{const k=q-i;if(k<0)return;const drop=lo?1:clamp(k/.72),fall=floor((1-drop)*9),sh=k<.25&&!lo?sn(sin(t*9)):0,all=q>TET.length+.15;for(const[a,b]of cs){const X=x0+(cx+a)*3+sh,Y=B.y-3-b*3-fall;if(all){const p=(q-TET.length-.15)/1.15;if(p<.35)cell(X,Y,floor(t*16)%2?'#ffffff':f);else{const u=(p-.35)/.65;px.globalAlpha=1-u;dotp(X+(cx+a-6)*u*1.2,Y-sin(u*PI)*5+u*u*8,f,2,2);px.globalAlpha=1}}else cell(X,Y,lo?'#8a86a0':f)}
  if(!all){const mx=x0+cx*3+sh+(cs[1][0]+cs[2][0])*1.5-(cs[2][0]>1?0:0),my=B.y-3-cs[1][1]*3-fall,ex=sn(i==1||i==4?x0+(cx+1)*3+sh+1:i==2?x0+cx*3+sh+2:i==5?x0+(cx+2)*3+sh:x0+cx*3+sh+1),bl=t%3.3<.13||lo;for(const e of[0,3])if(!bl){dotp(ex+e,my,'#fff');dotp(ex+e,my+1,'#231f33')}else dotp(ex+e,my+1,'#231f3380')}});
 if(lo){if(t%1.2<.7){dotp(44,B.y-12,'#ff5d55',2,5);dotp(48,B.y-12,'#ff5d55',2,5)}zz(55,B.y-9,t)}
 else if(q>TET.length+.3)for(let i=0;i<8;i++){const u=((q-TET.length-.3)*1.2+hash(i)*.3)%1;dotp(27+i*4.6,B.y-4-u*7,'#fff3b0',1,1)}});
const noodle=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5;pbat(S,'#79d86a');const x0=19,y0=15,w=49,h=26,per=2*(w+h);S.d=(S.d||0)+S.dt*(lo?6:ch?46:24);
 const at2=d=>{d=((d%per)+per)%per;return d<w?[x0+d,y0,1,0]:d<w+h?[x0+w,y0+d-w,0,1]:d<2*w+h?[x0+w-(d-w-h),y0+h,-1,0]:[x0,y0+h-(d-2*w-h),0,-1]};
 const n=round(6+S.lvl*.2),o=lo?'#8c3a3a':ch?'#a8720f':'#2c7038',hd=S.d;
 for(let i=0;i<6;i++){const fd=i*per/6+9,ah=((fd-hd)%per+per)%per;if(ah>per-n*2.6-8)continue;const[X,Y]=at2(fd),b=floor(t*3+i)%2;if(ch){dotp(X+1,Y-1,'#ffd23f',1,4);dotp(X-1,Y+1,'#ffb300',5,1);dotp(X,Y,'#ffe88a',3,2)}else{dotp(X,Y,'#ff5d6c',3,3);dotp(X,Y,'#ffc0c4');dotp(X+1,Y-1-b*0,'#4fae58')}}
 for(let i=n;i>0;i--){const[X,Y]=at2(hd-i*2.6);dotp(X-1,Y-1,o,5,5)}for(let i=n;i>0;i--){const[X,Y]=at2(hd-i*2.6),b=(i+0)%3==0;dotp(X,Y,lo?(b?'#ffb0a0':'#ff8272'):ch?(b?'#fff0a8':'#ffcf4a'):b?'#c9f59a':'#7ede6a',3,3)}
 const[X,Y,dx,dy]=at2(hd),k=lo?'#ff8272':ch?'#ffcf4a':'#7ede6a';dotp(X-2,Y-2,o,7,7);dotp(X-1,Y-1,k,5,5);dotp(X-1,Y-1,'#ffffff70',3,1);
 const ex=X+1+dx,ey=Y+1+dy,sh=lo||t%3<.13;for(const s of[-1,1]){const a=ex-(dx?0:0)+(dy?s*2:0)*1,b=ey+(dx?s*2:0)-(0);if(sh)dotp(a,b,'#1c2b22',1,1);else{dotp(a,b,'#fff');dotp(a+dx,b+dy,'#1c2b22')}}
 if(!lo&&t%1.1<.3){dotp(X+1+dx*4,Y+1+dy*4,'#ff5d8a');dotp(X+1+dx*5,Y+1+dy*5,'#ff5d8a')}if(lo)zz(X+5,Y-6,t)});
const SHIP=['.oo.......','.orro.....','oowwwoo...','fowwbbwoo.','fowwwwwwwo','oowwwoo...','.orro.....','.oo.......'];
const nova=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5;pbat(S,'#6f8cff');const st=G.dark?'#fff':'#8b93c9';for(let i=0;i<10;i++){const X=62-(t*(lo?1:6+i%3*6)+hash(i)*38)%38;px.globalAlpha=.35+.5*hash(i+3);dotp(X,7+hash(i+7)*12,st,i%3==2&&!lo?2:1,1)}px.globalAlpha=1;
 const per=ch?.75:1.5,n=floor(t/per),q=(t/per)%1,Y=i=>7+hash(i*3+1)*4,sy=lo?10+sin(t*.8)*1.2:lerp(Y(n-1),Y(n),ease(clamp(q/.3))),sx=sn(lo?33+sin(t*.5)*3:25+sin(t*1.1)*1.5),P={o:G.dark?'#5d6aa8':'#2b3563',r:ch?'#ffc933':'#ff6b6b',w:'#eef2ff',b:'#59d0ff',f:lo?'#555':floor(t*20)%2?'#ffd23f':'#ff8a3c'};
 const ax=lerp(66,46,clamp(q/.62)),ay=Y(n)+1;if(!lo){if(q<.62){const r=(n%2);dotp(ax+1,ay,'#6e6480',5,7);dotp(ax,ay+1,'#6e6480',7,5);dotp(ax+1,ay+1,'#a99fbd',4,4);dotp(ax+1+r,ay+1,'#cfc7df',2,1);dotp(ax+3,ay+3,'#837996',2,2);dotp(ax+1,ay+4,'#837996')}
  else{const u=(q-.62)/.38;for(let i=0;i<12;i++){const a=i*TAU/12,r=u*(6+hash(i)*3);dotp(49+cos(a)*r,ay+3+sin(a)*r*.7,u<.35?'#fff6c8':['#ffd23f','#ff8a3c','#ff5d6c'][i%3],u<.55?2:1,u<.55?2:1)}if(u<.3)pel(49,ay+3,3-u*4,3-u*4,'#fff')}
  if(q>.36&&q<.62){const u=(q-.36)/.26,lx=lerp(sx+10,46,u);dotp(lx-3,Y(n)+3.6,ch?'#ffe066':'#7dffd8',5,1);dotp(lx-1,Y(n)+3.6,'#fff',3,1)}}
 if(!lo)for(let i=0;i<4;i++){const u=(t*4+i/4)%1;px.globalAlpha=1-u;dotp(sx-1-u*5,sy+3+(i%2),i%2?'#ffd23f':'#ff8a3c',2,1)}else for(let i=0;i<3;i++){const u=(t*.6+i/3)%1;px.globalAlpha=1-u;dotp(sx+1-u*3,sy+1-u*6,'#a5a1b8',2,2)}px.globalAlpha=1;
 spr(SHIP,P,sx,sy);dotp(sx+4,sy+3,lo?'#2b3563':'#1d3b66');dotp(sx+6,sy+3,'#fff');if(ch){px.globalAlpha=.45+.2*sin(t*8);for(let i=0;i<22;i++){const a=i/22*TAU;dotp(sx+4.5+cos(a)*7,sy+3.5+sin(a)*5.4,'#8ff0ff')}px.globalAlpha=1}if(lo)zz(sx+11,sy-1,t)});

/* ---------- AI BUILDER ---------- */
// square mascots: a soft-cornered block with a face, feet and moods
const block=(x,y,w,h,p)=>{x=sn(x);y=sn(y);dotp(x+1,y,p.o,w-2,h);dotp(x,y+1,p.o,w,h-2);dotp(x+1,y+1,p.c,w-2,h-2);dotp(x+1,y+1,p.h,w-2,1);dotp(x+1,y+2,p.h,1,max(0,h-5));dotp(x+1,y+h-2,p.s,w-2,1)};
const qubi=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5;pbat(S,'#7c8cff');
 const P=lo?{o:G.dark?'#77789a':'#3d3f5e',c:'#a3a6c6',h:'#c3c6de',s:'#8487a8'}:ch?{o:G.dark?'#b98a2a':'#7a4f10',c:'#ffd04a',h:'#fff0a6',s:'#f0a92e'}:{o:G.dark?'#4a50b8':'#2b2f78',c:'#7484ff',h:'#aab6ff',s:'#5a66e0'},ink='#1b1c3a';
 if(lo){const b=sin(t*1.6)>.2?1:0,X=36,w=14,h=7-b,y=B.y-h;block(X,y,w,h,P);dotp(X+3,y+3,ink,2,1);dotp(X+9,y+3,ink,2,1);dotp(X+6,y+4,ink,2,1);dotp(X+2,y+4,'#e59ab8');dotp(X+11,y+4,'#e59ab8');zz(X+14,y-3,t);return}
 const q=t%11,seg=ch?'dance':q<2.8?'right':q<5.2?'think':q<6.4?'idea':q<9.2?'left':'look',x=ch?37+sin(t*2.2)*7:seg=='right'?lerp(25,37,q/2.8):seg=='left'?lerp(37,25,(q-6.4)/2.8):seg=='look'?25:37,X=sn(x);
 // hop with squash and stretch
 const hp=ch?(t*2.6)%1:seg=='idea'?((q-5.2)/.6)%1:-1,up=hp<0?0:sin(hp*PI)*(ch?2.4:2.6),land=hp>=0&&(hp<.14||hp>.86),w=land?14:12,h=land?8:10,walk=seg=='right'||seg=='left',f=floor(t*7)%2,bx=X-(w-12)/2,y=B.y-1-h-sn(up)-(walk?f:0)*0;
 // feet
 if(up<1){dotp(X+2,B.y-1-(walk&&f?1:0),P.o,3,walk&&f?1:1);dotp(X+7,B.y-1-(walk&&!f?1:0),P.o,3,1)}else{dotp(X+3,y+h,P.o,2,1);dotp(X+7,y+h,P.o,2,1)}
 block(bx,y,w,h,P);
 // the blinking cursor on its head
 if(t%1<.6||ch)dotp(X+5,y-2,ch?'#ff7ab0':'#5ff0c8',2,2);
 const lk=seg=='right'?1:seg=='left'?-1:seg=='look'?(floor(q*1.6)%2?1:-1):seg=='think'?1:0,ly=seg=='think'?-1:0,ey=y+3+(land?-1:0)+ly;
 if(ch||seg=='idea'){for(const e of[2,7]){dotp(X+e,ey+1,ink);dotp(X+e+1,ey,ink);dotp(X+e+2,ey+1,ink)}dotp(X+5,ey+2,ink,2,2);dotp(X+5,ey+3,'#ff7a9c',2,1)}
 else if(t%3.1<.13){dotp(X+3+lk,ey+1,ink,2,1);dotp(X+7+lk,ey+1,ink,2,1)}
 else{for(const e of[3,7]){dotp(X+e+lk,ey,ink,2,3);dotp(X+e+lk,ey,'#fff')}if(seg=='think')dotp(X+6,ey+4,ink,2,1);else{dotp(X+5+lk,ey+3,ink,2,1)}}
 dotp(X+1,y+h-4,'#ff9fc4');dotp(X+10,y+h-4,'#ff9fc4');
 if(seg=='think'){const n=floor((q-2.8)*2.4)%4;dotp(X+13,B.y-9,G.dark?'#f4f2fb':'#fff',11,6);dotp(X+14,B.y-10,G.dark?'#f4f2fb':'#fff',9,8);dotp(X+13,B.y-4,G.dark?'#f4f2fb':'#fff',2,1);for(let i=0;i<3;i++)dotp(X+15+i*3,B.y-7-(i==n-1?1:0),i<n?'#7484ff':'#c5c8e0',2,2)}
 if(seg=='idea'){const u=(q-5.2)/1.2;for(let i=0;i<8;i++){const a=i*TAU/8;px.globalAlpha=1-u;dotp(X+6+cos(a)*(6+u*8),y+4+sin(a)*(5+u*4),['#ffd23f','#5ff0c8','#ff8fd0'][i%3],2,1)}px.globalAlpha=1}
 if(ch)for(let i=0;i<6;i++){const u=(t*1.2+i/6)%1;px.globalAlpha=1-u;dotp(X-2+i*3,B.y-3-u*9,i%2?'#ffd23f':'#ff8fd0',1,2);px.globalAlpha=1}
 if(seg=='look'){const v=floor(t*6)%2;dotp(X+12,y+3-v,P.o,2,2);dotp(X+12,y+3-v,P.c)}});
const trio=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5;pbat(S,'#5fd3c6');const C=[{o:'#1f6f6b',c:'#4fd6c4',h:'#a8f3e6',s:'#34b3a6'},{o:'#7a2f5e',c:'#ff8cc2',h:'#ffc8e2',s:'#e565a3'},{o:'#7a5a12',c:'#ffcf4a',h:'#ffeea8',s:'#eda92e'}],Z={o:G.dark?'#77789a':'#4a4c68',c:'#b1b3cc',h:'#cfd1e2',s:'#9193b0'},ink='#22203a',on=lo?0:ch?3:S.lvl>66?3:S.lvl>33?2:1,sp=ch?1.5:.72;
 for(let i=0;i<3;i++){const up=i<on,q=((t*sp-i*.17)%1+1)%1,j=up&&q<.42?sin(q/.42*PI)*4:0,sq=up&&(q>=.42&&q<.52),X=26+i*12.5,x=sn(X),h=(up?9:7)-(sq?2:0),w=9+(sq?2:0),y=B.y-h-sn(j);
  block(x-(sq?1:0),y,w,h,up?C[i]:Z);
  if(!up){dotp(x+2,y+3,ink,2,1);dotp(x+5,y+3,ink,2,1);if(i==max(on,lo?1:on))zz(x+7,y-4,t+i)}
  else{const e=y+2;if(ch){for(const a of[1,5]){dotp(x+a,e+1,ink);dotp(x+a+1,e,ink);dotp(x+a+2,e+1,ink)}dotp(x+4,e+2,ink)}else if((t+i*1.3)%3.4<.13){dotp(x+2,e+1,ink,2,1);dotp(x+5,e+1,ink,2,1)}else{for(const a of[2,5]){dotp(x+a,e,ink,2,2);dotp(x+a,e,'#fff')}dotp(x+4,e+3,ink,1,j>1?2:1)}
   dotp(x+1,e+2,'#ffffff80');dotp(x+7,e+2,'#ffffff80')}}
 if(ch){const u=(t*.75)%2,k=u<1?u:2-u,x=lerp(30,56,k),y=B.y-10-abs(sin(k*PI*2))*3;for(const[a,b,w]of[[2,0,2],[1,1,2],[0,2,4],[2,3,2],[1,4,1]])dotp(x+a,max(6,y-1)+b,'#ffb300',w,1)}});
const rig=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5;pbat(S,'#52d6a0');const o=G.dark?'#7c82a0':'#23263a',x=25,y=B.y-12,w=36,hu=(i)=>['#ff5d6c','#ff9d4d','#ffd94a','#5fe08a','#55cff2','#8b7bff','#ff7ad0'][(((i%7)+7)%7)],j=!lo&&ch?floor(t*18)%2*0:0;
 dotp(x+4,y+10,'#e0b04a',14,2);for(let i=0;i<7;i++)dotp(x+5+i*2,y+11,'#9c7424',1,1);dotp(x+w,y-1,'#b9bdd0',1,12);
 dotp(x,y,o,w,10);dotp(x+1,y+1,'#3a3f5c',w-2,8);dotp(x+1,y+1,'#565c80',w-2,1);for(let i=0;i<w-2;i++)dotp(x+1+i,y+9,lo?(t%1.4<.7?'#ff5d55':'#5a2b33'):ch?hu(floor(i/2-t*12)):hu(floor(i/5-t*1.5)),1,1);
 S.d=(S.d||0)+S.dt*(lo?1.2:ch?22:8);for(const cx of[x+6.5,x+w-6.5]){pel(cx,y+5,4.4,4.2,'#1b1d2e');for(let b=0;b<5;b++)for(let r=1;r<4;r++){const a=S.d*(cx<43?1:-1)+b*TAU/5+r*.28;dotp(cx-.5+cos(a)*r,y+4.5+sin(a)*r,ch?'#c9fff0':'#a9b0d0')}dotp(cx-1,y+4,'#e8ebff',2,2)}
 // face in the middle
 const mx=x+13;dotp(mx,y+2,'#1b1d2e',10,6);const k=lo?'#ff8a7a':ch?'#ffe066':'#7dffd8';if(lo){dotp(mx+2,y+4,k,2,1);dotp(mx+6,y+4,k,2,1)}else if(ch){for(const i of[1,6]){dotp(mx+i,y+4,k);dotp(mx+i+1,y+3,k);dotp(mx+i+2,y+4,k)}dotp(mx+4,y+6,k,2,1)}else if(t%3.2<.13){dotp(mx+2,y+4,k,1,1);dotp(mx+7,y+4,k,1,1)}else{dotp(mx+2,y+3,k,1,2);dotp(mx+7,y+3,k,1,2);dotp(mx+4,y+6,k,2,1)}
 // heat shimmer
 if(!lo)for(let i=0;i<4;i++){const q=(t*(ch?1.4:.6)+i/4)%1;px.globalAlpha=(1-q)*.8;dotp(x+4+i*9+sin(t*5+i)*1.2,y-1-q*(BAR?2:6),ch?'#ff9d4d':G.dark?'#d8d5e8':'#a5a1b8',1,2)}px.globalAlpha=1;if(lo)zz(x+w-3,y-3,t)});
const MINI=['.ooooo.','owwwwwo','owwwwwo','.ooooo.'];
const swarm=pixel(S=>{const t=S.t,lo=S.low>.5,ch=S.chg>.5;pbat(S,'#ff9d6b');const cs=['#55cff2','#ffd23f','#ff7aa8','#6bdc7f'],o=G.dark?'#7a76a8':'#2d2950';S.d=(S.d||0)+S.dt*(lo?0:ch?.42:.19);
 const bx=53,cube=(X,Y,k)=>{dotp(X,Y,k,3,3);dotp(X,Y,'#ffffff90',2,1);dotp(X+2,Y+1,'#00000038',1,2)},dl=floor(S.d*4+.5+1e-6),n=lo?2:dl%7;
 // what they are building together
 for(let i=0;i<min(n,6);i++)cube(bx+(i%2)*3,B.y-3-floor(i/2)*3,cs[(dl-n+i+28)%4]);dotp(bx-1,B.y-1,o,8,1);
 if(n==0&&!lo){const u=(S.d*4+.5)%1;for(let i=0;i<6;i++){const a=-PI*(i+.5)/6;px.globalAlpha=1-u;cube(bx+2+cos(a)*u*9,B.y-6+sin(a)*u*6,cs[i%4])}px.globalAlpha=1}
 if(!lo&&n==6){const s=floor(t*8)%2;dotp(bx+2,B.y-12-s,'#ffe066',2,1);dotp(bx-2,B.y-8,'#ffe066');dotp(bx+7,B.y-7+s,'#ffe066')}
 for(let i=0;i<4;i++){const q=lo?0:(S.d+i/4)%1,go=q<.5,k=go?q*2:(1-q)*2,x=lo?25+i*7:lerp(23,46,k),b=lo?0:floor(t*(ch?14:8)+i)%2,y=B.y-6-b+(lo?1:0),X=sn(x);
  if(X<22)continue;spr(MINI,{o,w:'#f4f0ff'},X-1,y);dotp(X+2,y-1,cs[i]);if(lo||(t+i)%3<.13){dotp(X+1,y+2,'#231f42');dotp(X+3,y+2,'#231f42')}else{dotp(X+(go?1:0)+(go?0:0),y+1,'#231f42',1,2);dotp(X+(go?3:2),y+1,'#231f42',1,2)}
  dotp(X+1,y+4,cs[i],3,1);dotp(X+(b?1:0)+1,B.y-1,o);dotp(X+3-(b?1:0),B.y-1,o);if(go&&!lo)cube(X+1,y-4,cs[i])}
 if(lo)zz(48,B.y-10,t)});

const CASTS=[['Dots','Drawn entirely in glowing dots, like an old sign board.',[[dotty,'Dotty','A glowing cat made of dots strolls along your battery. Runs while charging, naps when low.',32]]],
['Glass','Soft glass tiles with coloured light moving underneath. The same idea in three colours.',[[quartz,'Quartz','Violet and pink light drifts under frosted tiles. Charging sends a cool wave through them.',29],[lagoon,'Lagoon','Deep blue to pale aqua, like light through water. Turns green while charging.',30],[apricot,'Apricot','A warm sunset of rose, coral and gold behind glass.',31]]],
['Nature','Little scenes that grow, glow and drift around your battery.',[
 [sunny,'Sunny','Sunflowers under a towering summer cloud, with a busy bee. The sun comes out while charging; sunset when low.',40],
 [sakura,'Sakura','A great cherry tree over a green meadow, with Mount Fuji behind. More battery, fuller blossom.',27],
 [mfuji,'Fuji','Mount Fuji by a lake. Its snow follows your charge. Sunrise when plugged in, moonlight when low.',46],
 [glade,'Glimmer','Fireflies drift over glowing mushrooms and a moonlit wood. Charging makes them race.',28],
 [tide,'Tide','A tiny sea that rises with your charge. Watch for the dolphin.',30]]],
['Dither','Pictures made from a handful of colours and a lot of dots.',[
 [scatter,'Scatter','A wall of tiles that breaks apart where your charge ends. Tiles rain back in while charging.',47],
 [dusk,'Dusk','A retro sun over a dithered sea. It sinks as your battery drains.',48],
 [phase,'Phase','A one-bit moon. The lit part is your charge: full moon, full battery.',50],
 [ember,'Ember','A pixel fire that burns as high as your charge. Blue flame while charging.',51],
 [tube,'Tube','An old television showing a soft pixel sky. The picture reaches as far as your charge and crackles when low.',52]]],
['ASCII','Light and code, all made of tiny symbols.',[
 [glyph,'Glyph','A pool of coloured light under a sheet of symbols. The brighter the light, the denser the symbol.',56],
 [cipher,'Cipher','Secret code rains through your battery. It pours while charging and turns red when low.',57],
 [vortex,'Vortex','A galaxy of symbols turns around your battery. It spins up while charging.',58],
 [shell,'Shell','A tiny terminal that types to itself. The hash marks are your charge.',59]]],
['Memes','Loud, silly and proud of it.',[
 [pop,'Pop','A ginger cat with a very big voice. Never stops shouting while charging.',45]]],
['Party','Mirror balls, dance floors and tame lightning.',[
 [disco,'Disco','A mirror ball throws coloured lights around. Gold with confetti while charging, lights out when low.',53],
 [boogie,'Boogie','Two friends dance under a mirror ball, and your battery is the light-up floor.',54],
 [plasma,'Plasma','A glass party globe full of lightning. Charging turns it electric blue.',55]]],
['Gaming','Little arcade games that play themselves.',[
 [dash,'Dash','Runs, jumps and grabs coins. Goes into star mode while charging.',31],
 [blok,'Blok','Stacks cheerful blocks and clears the rows. Pauses when low.',32],
 [noodle,'Noodle','Chases snacks round the battery. The longer the snake, the more charge.',33],
 [nova,'Nova','A tiny starfighter blasting asteroids. Shields up while charging.',34]]],
['AI Builder','For people who ship with AI.',[
 [qubi,'Qubi','A curious little square. Walks, thinks, gets ideas, and dances while charging.',35],
 [trio,'Trio','Three squares bouncing like an AI that is thinking. One falls asleep with each third of charge you use.',36],
 [rig,'Rig','A graphics card with spinning fans. Full rainbow while charging.',37],
 [swarm,'Swarm','Four little agents building something together, then shipping it.',38],
 [mocha,'Mocha','Types away on a tiny laptop and stops for coffee. The laptop shuts when low.',41],
 [looper,'Loop','Headphones on, dancing between two speakers. Faster beat while charging.',42],
 [patch,'Patch','Chases a bug with a net. Catches it when you plug in; the bug wins when low.',43],
 [zip,'Zip','Rides a tiny rocket. Full thrust while charging, parked when low.',44]]],
['Pixel','Tiny retro game sprites, each with its own little life.',[...CAST[2][2].map((a,i)=>[...a,7+i]),
 [frog,'Croak','Hops along the top and snaps at a fly. Chases sparks while charging.',19],
 [penguin,'Waddle','Waddles up, belly-slides back. Shivers when low.',20],
 [robot,'Byte','Patrols and waves. Plugs into your battery to charge up too.',21],
 [wisp,'Wisp','Drifts behind your battery and out the other side. Turns gold while charging.',22],
 [submarine,'Bubbles','Cruises below with a periscope. Sinks when low.',23],
 [wizard,'Merle','Casts little spells into your battery. Full magic while charging.',24],
 [train,'Chuff','Runs tunnel to tunnel. More wagons means more battery.',25],
 [crab,'Snips','Scuttles sideways, snapping. Shows off a bolt while charging.',26]]],
['Ink','All redrawn, with their own colours for dark menu bars.',[
 [prowl,'Shadow','Prowls along the top, then sits with a tail over the edge.',4],[bat,'Vesper','Sleeps wrapped in velvet wings. Flies loops while charging.',5],[koi,'Koi & Sumi','Circle the battery. They swim faster as it charges.',6],
 [owl,'Hoot','Looks around, sometimes all the way round. Dozes off when low.',16],[mouse2,'Nib','Hides inside and pops out somewhere different each time.',17]]],
['Doodle','Hand-drawn flipbook lines that wobble as they move.',MORE[0][2].map((a,i)=>[...a,10+i])],
['Plush','Soft shading, colour and squishy movement.',[...CAST[0][2].map((a,i)=>[...a,1+i]),...MORE[1][2].map((a,i)=>[...a,13+i])]]];
const PENDING=[];
