// Loaded after the character code.
c=new Ctx();
// shade a silhouette with native layers instead of spare canvases
ink=function(y0,y1,fn,o={}){const p=ip(),al=c.globalAlpha;c.globalAlpha=1;
 E(21,al);fn('#000');E(22);const g=c.createLinearGradient(0,y0,0,y1);g.addColorStop(0,o.a||p.a);g.addColorStop(1,o.b||p.b);c.fillStyle=g;c.fillRect(-200,-200,400,400);E(24);
 const r=o.rim||p.rim;E(21,al*.6);fn(r);E(23);c.save();E(25,.28,.5);fn('#000');c.restore();E(24);c.globalAlpha=al};
// In the menu bar, characters on top shrink a little so they fit above a centred battery. The battery keeps its size.
// FIT: extra shrink so heads stay on screen while the battery is centred in the bar. LOW: scenes joined to the battery; only the part above it gets shorter.
const FIT={Dusk:.86,Phase:.86,Pop:.86,Disco:.83,Boogie:.83,Plasma:.89,Dash:.83,Blok:.85,Nova:.83,Qubi:.81,Trio:.84,Rig:.81,Swarm:.9,Mocha:.96,Loop:.84,Patch:.83,Zip:.83,Zorp:.82,Cinder:.82,Croak:.9,Waddle:.87,Merle:.87,Chuff:.93,Snips:.82,Shadow:.88,Hoot:.88,Scoot:.93,Nimbus:.83,Biscuit:.93},
 LOW={Sunny:.8,Sakura:.8,Fuji:.81,Glimmer:.83,Tube:.93,Tide:.81,Wisp:.82,Byte:.89,Nib:.89,Finn:.81};
const ONTOP={Biscuit:.7,Nimbus:.72,Shadow:.8,Hoot:.78,Vesper:.82};let UN=0,UY=20;
const about=k=>{c.translate(43,UY);c.scale(k,k);c.translate(-43,-UY)},keep=f=>(...a)=>{if(!UN)return f(...a);const p=PXF;PXF=null;c.save();about(1/UN);f(...a);c.restore();PXF=p};
battery=keep(battery);dbat=keep(dbat);pbat=keep(pbat);view=keep(view);
// Groups still waiting for approval: shown on the design page, not in the app (unless started with --with-new).
const WAITING=[];
const ALL=CASTS.filter(([n])=>typeof WITH_NEW!='undefined'||!WAITING.includes(n)).flatMap(([style,,l])=>l.map(([fn,name,desc])=>({fn,name,desc,style}))),SCENES={};
var BUDDIES=JSON.stringify(ALL.map(({name,desc,style})=>({name,desc,style})));
// draws one frame, returns the number of values written
function frame(id,name,dt,lvl,chg,low,dark,mx,my,snap,pu){PU=pu||1.44;const o=ALL.find(a=>a.name==name)||ALL[0];let e=SCENES[id];if(!e||e.name!=o.name)e=SCENES[id]={name:o.name,S:{t:5,lvl,chg,low,dt:0}};
 const S=e.S,q=snap?1:1-Math.exp(-dt*5);S.dt=dt;S.t+=dt;S.lvl=lerp(S.lvl,lvl,q);S.chg=lerp(S.chg,chg,q);S.low=lerp(S.low,low,q);
 G.lvl=lvl;G.chg=!!chg;G.dark=!!dark;mouse={x:mx,y:my};N=0;c.st=[];c.globalAlpha=1;BAR=id=='bar';UY=o.name=='Vesper'?38:20;UN=BAR&&(ONTOP[o.name]||1)*(FIT[o.name]||1);if(UN==1)UN=0;PXF=UN&&UY==20?{f:UN,q:PU*4}:null;
 if(UN){c.save();about(UN);o.fn(S);c.restore()}else if(BAR&&(o.name=='Wisp'||o.name=='Byte')){PXF={f:LOW[o.name],q:PU*4,low:1};o.fn(S);PXF=null}
 else if(BAR&&LOW[o.name]){const f=LOW[o.name];c.save();c.translate(0,19.4);c.scale(1,f);c.translate(0,-19.4);c.beginPath();c.rect(-9,-40,108,59.7);c.clip();o.fn(S);c.restore();
  S.dt=0;c.save();c.beginPath();c.rect(-9,19.2,108,60);c.clip();o.fn(S);c.restore()}
 else o.fn(S);PXF=null;return N>BUF.length-64?0:N}
