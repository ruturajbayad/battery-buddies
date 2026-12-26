// A tiny stand-in for the browser canvas. It writes drawing commands into a number buffer,
// which Renderer.swift replays with Core Graphics.
var BUF=new Float64Array(1<<18),N=0,TILES={},TILE=0,TEXTS=[],_tid={},_col={};
const OP={save:1,restore:2,translate:3,rotate:4,scale:5,begin:6,move:7,line:8,quad:9,cubic:10,ellipse:11,rect:12,rrect:13,close:14,fill:15,stroke:16,clip:17,fillRect:18,text:19,pixel:20,layer:21,sourceIn:22,destOut:23,endLayer:24,shift:25};
function E(){for(let i=0;i<arguments.length;i++)BUF[N++]=arguments[i]}
function col(s){let v=_col[s];if(v!==undefined)return v;let r=0,g=0,b=0,a=255;
 if(s[0]=='#'){let h=s.slice(1);if(h.length<5)h=[...h].map(x=>x+x).join('');r=parseInt(h.slice(0,2),16);g=parseInt(h.slice(2,4),16);b=parseInt(h.slice(4,6),16);if(h.length>6)a=parseInt(h.slice(6,8),16)}
 else{const m=s.match(/[\d.]+/g).map(Number);[r,g,b]=m;a=m.length>3?m[3]*255:255}
 return _col[s]=((r*256+g)*256+b)*256+Math.round(a)}
class Grad{constructor(k,p){this.k=k;this.p=p;this.s=[]}addColorStop(o,c){this.s.push(o,col(c))}}
function paintOut(p){if(p instanceof Grad){E(p.k,...p.p,p.s.length/2,...p.s)}else E(0,col(p))}
const CAPS={butt:0,round:1,square:2},JOINS={miter:0,round:1,bevel:2},KEYS=['fillStyle','strokeStyle','lineWidth','lineCap','lineJoin','globalAlpha','font','textAlign','textBaseline'];
class Ctx{constructor(){this.canvas={width:90,height:66};this.st=[];Object.assign(this,{fillStyle:'#000',strokeStyle:'#000',lineWidth:1,lineCap:'butt',lineJoin:'miter',globalAlpha:1,font:'400 10px x',textAlign:'left',textBaseline:'alphabetic'})}
 save(){this.st.push(KEYS.map(k=>this[k]));E(1)}restore(){const s=this.st.pop();if(!s)return;KEYS.forEach((k,i)=>this[k]=s[i]);E(2)}
 translate(x,y){E(3,x,y)}rotate(a){E(4,a)}scale(x,y){E(5,x,y)}
 beginPath(){E(6)}moveTo(x,y){E(7,x,y)}lineTo(x,y){E(8,x,y)}quadraticCurveTo(a,b,x,y){E(9,a,b,x,y)}bezierCurveTo(a,b,d,e,x,y){E(10,a,b,d,e,x,y)}
 ellipse(x,y,rx,ry,r,a0,a1){E(11,x,y,rx,ry,r,a0,a1)}arc(x,y,r,a0,a1){E(11,x,y,r,r,0,a0,a1)}rect(x,y,w,h){E(12,x,y,w,h)}roundRect(x,y,w,h,r){E(13,x,y,w,h,r)}closePath(){E(14)}
 fill(){E(15,this.globalAlpha);paintOut(this.fillStyle)}stroke(){E(16,this.globalAlpha,this.lineWidth,CAPS[this.lineCap],JOINS[this.lineJoin]);paintOut(this.strokeStyle)}clip(){E(17)}
 fillRect(x,y,w,h){E(18,this.globalAlpha,x,y,w,h);paintOut(this.fillStyle)}
 _t(s,x,y,stroke){const m=this.font.match(/^(\d+) ([\d.]+)px (.*)$/),hand=/Chalk/.test(m[3])?1:0,key=m[1]+'|'+hand+'|'+s;let id=_tid[key];if(id===undefined){id=_tid[key]=TEXTS.length;TEXTS.push(key)}
  E(19,this.globalAlpha,id,+m[2],x,y,this.textAlign=='center'?1:0,this.textBaseline=='middle'?1:0,stroke?this.lineWidth:0);paintOut(stroke?this.strokeStyle:this.fillStyle)}
 fillText(s,x,y){this._t(s,x,y,false)}strokeText(s,x,y){this._t(s,x,y,true)}
 createLinearGradient(a,b,d,e){return new Grad(2,[a,b,d,e])}createRadialGradient(a,b,r,d,e,f){return new Grad(1,[a,b,r,d,e,f])}
 drawImage(){}
 // keep(g): a grid of colours becomes one picture, held in TILES until dropped. tile(): draws it with one command
 keepTile(w,h,d){const p=new Uint32Array(w*h);for(let i=0;i<d.length;i++)if(d[i])p[i]=(0xff000000|Math.floor(col(d[i])/256))>>>0;TILES[++TILE]=p;return TILE}
 dropTile(id){delete TILES[id]}tile(v,x,y,q){E(26,this.globalAlpha,v.id,x,y,v.w,v.h,q)}}
// the pixel-art characters draw to their own grid: send those squares straight through
// PXF: the same shrink the rest of the drawing gets (see FIT and LOW in app.js), with edges on whole quarter pixels
var PXF=null;
class Pix{constructor(){this.fillStyle='#000';this.globalAlpha=1}setTransform(){}clearRect(){this.globalAlpha=1}fillRect(x,y,w,h){if(PXF){const f=PXF.f,X=v=>43+(v-43)*(PXF.low?1:f),Y=PXF.low?v=>v<19.4?19.4-(19.4-v)*f:v:v=>20+(v-20)*f,q=PXF.q,s=v=>Math.round(v*q)/q,a=s(X(x)),b=s(Y(y));w=s(X(x+w))-a;h=s(Y(y+h))-b;x=a;y=b}E(20,this.globalAlpha,x,y,w,h,col(this.fillStyle))}}
var document={createElement:()=>({width:0,height:0,getContext:()=>new Pix()})};
