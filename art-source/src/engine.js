// Движок рисования: фигуры -> SVG. Один и тот же рисунок умеет выводиться в разных стадиях Белизны.
const opentype=require('opentype.js');const fnt=n=>opentype.loadSync(require('path').join(__dirname,'../node_modules/@fontsource/neucha/files/neucha-'+n+'-400-normal.woff'));const FC=fnt('cyrillic'),FL=fnt('latin');
const TW=128, TH=64;
const INK='#3b2317', PAPER='#fbf7ec', GRAPH='#77716b';
const P=(x,y,z=0)=>[(x-y)*TW/2,(x+y)*TH/2-z];
const hex=c=>{c=c.replace('#','');return [0,2,4].map(i=>parseInt(c.slice(i,i+2),16));};
const toHex=v=>'#'+v.map(x=>Math.max(0,Math.min(255,Math.round(x))).toString(16).padStart(2,'0')).join('');
const mix=(a,b,t)=>{a=hex(a);b=hex(b);return toHex(a.map((v,i)=>v+(b[i]-v)*t));};
const dark=(c,t=.2)=>mix(c,'#2a1430',t), light=(c,t=.2)=>mix(c,'#fff3cf',t);
const desat=(c,t)=>{const v=hex(c),l=.3*v[0]+.59*v[1]+.11*v[2];return toHex(v.map(x=>x+(l-x)*t));};
const f=n=>Math.round(n*100)/100;
function rng(name){let h=2166136261;for(const c of name){h^=c.charCodeAt(0);h=Math.imul(h,16777619);}
  return ()=>{h=(h+0x6D2B79F5)|0;let t=Math.imul(h^h>>>15,1|h);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296;};}

const bitmap=require('./font');
const mul=(m,n)=>[m[0]*n[0]+m[2]*n[1],m[1]*n[0]+m[3]*n[1],m[0]*n[2]+m[2]*n[3],m[1]*n[2]+m[3]*n[3],m[0]*n[4]+m[2]*n[5]+m[4],m[1]*n[4]+m[3]*n[5]+m[5]];
const matrix=t=>{let m=[1,0,0,1,0,0];for(const[,k,v]of t.matchAll(/(\w+)\(([^)]*)\)/g)){const a=v.split(/[ ,]+/).filter(Boolean).map(Number);
  if(k==='translate')m=mul(m,[1,0,0,1,a[0],a[1]||0]);else if(k==='scale')m=mul(m,[a[0],0,0,a[1]??a[0],0,0]);else if(k==='matrix')m=mul(m,a);
  else if(k==='rotate'){const q=a[0]*Math.PI/180,c=Math.cos(q),d=Math.sin(q);if(a.length>1)m=mul(m,[1,0,0,1,a[1],a[2]]);m=mul(m,[c,d,-d,c,0,0]);if(a.length>1)m=mul(m,[1,0,0,1,-a[1],-a[2]]);}}return m;};
class Art{
  // Точечный рисунок по пиксельной сетке: 1 знак = 1 пиксель. slope — наклон строки на изометрической плоскости
  stamp(rows,cols,x,y,o={}){const m=matrix(this.tf.join(' ')),n=Math.max(...rows.map(r=>r.length)),h=rows.length;
    let X=Math.round((m[0]*x+m[2]*y+m[4])/2),Y=Math.round((m[1]*x+m[3]*y+m[5])/2);const fl=m[0]<0&&!o.noflip,by={},sl=(o.slope||0)*(this.flip?-1:1);
    if(o.center){X-=Math.floor(n/2);Y-=Math.floor(h/2);}else if(fl)X-=n;
    rows.forEach((q,j)=>{for(let i=0;i<n;i++){const c=cols[q[fl?n-1-i:i]];if(!c)continue;(by[c]=by[c]||[]).push(`M${(X+i)*2},${(Y+j+Math.floor((i-n/2)*sl))*2}h2v2h-2Z`);}});
    const t=this.tf;this.tf=[];for(const c in by)this.add(by[c].join(''),c,{ink:false,out:false,isText:true});this.tf=t;}
  constructor(name,mode='color'){this.mode=mode;this.s=[];this.tf=[];this.r=rng(name);this.name=name;this.outline=3;}
  rr(a,b){return a+(b-a)*this.r();}
  push(t){this.tf.push(t);} pop(){this.tf.pop();}
  add(d,fill,o={}){this.s.push({d,fill,tf:this.tf.join(' '),sw:1.5,ink:true,out:!!fill,...o});}
  jit(pts,j,closed){j=0;let d=`M${f(pts[0][0])},${f(pts[0][1])}`;const n=pts.length;
    for(let i=1;i<(closed?n+1:n);i++){const a=pts[i-1],b=pts[i%n];
      if(!j)d+=`L${f(b[0])},${f(b[1])}`;
      else{const L=Math.hypot(b[0]-a[0],b[1]-a[1]),k=Math.min(j,L*.04);
        d+=`Q${f((a[0]+b[0])/2+this.rr(-k,k))},${f((a[1]+b[1])/2+this.rr(-k,k))} ${f(b[0])},${f(b[1])}`;}}
    return d+(closed?'Z':'');}
  poly(pts,fill,o={}){this.add(this.jit(pts,o.j??.9,true),fill,o);}
  p3(pts,fill,o){this.poly(pts.map(p=>P(...p)),fill,o);}
  line(pts,o={}){this.add(this.jit(pts,o.j??.9,false),null,{out:false,...o});}
  l3(pts,o){this.line(pts.map(p=>P(...p)),o);}
  path(d,fill,o){this.add(d,fill,o);}
  ell(cx,cy,rx,ry,fill,o){this.add(`M${f(cx-rx)},${f(cy)}C${f(cx-rx)},${f(cy-ry*.552)} ${f(cx-rx*.552)},${f(cy-ry)} ${f(cx)},${f(cy-ry)}C${f(cx+rx*.552)},${f(cy-ry)} ${f(cx+rx)},${f(cy-ry*.552)} ${f(cx+rx)},${f(cy)}C${f(cx+rx)},${f(cy+ry*.552)} ${f(cx+rx*.552)},${f(cy+ry)} ${f(cx)},${f(cy+ry)}C${f(cx-rx*.552)},${f(cy+ry)} ${f(cx-rx)},${f(cy+ry*.552)} ${f(cx-rx)},${f(cy)}Z`,fill,o);}
  blob(pts,fill,o){const n=pts.length;let d=`M${f(pts[0][0])},${f(pts[0][1])}`;
    for(let i=0;i<n;i++){const a=pts[(i+n-1)%n],b=pts[i],c=pts[(i+1)%n],e=pts[(i+2)%n];
      d+=`C${f(b[0]+(c[0]-a[0])/6)},${f(b[1]+(c[1]-a[1])/6)} ${f(c[0]-(e[0]-b[0])/6)},${f(c[1]-(e[1]-b[1])/6)} ${f(c[0])},${f(c[1])}`;}
    this.add(d+'Z',fill,o);}
  shadow(rx,ry,cx=0,cy=0,al=.24){this.ell(cx,cy,rx,ry,'#2a1430',{under:true,ink:false,out:false,alpha:al});}
  shadow3(pts,al=.22){this.p3(pts,'#2a1430',{under:true,ink:false,out:false,alpha:al,j:0});}
  glow(cx,cy,r,c,al=.5,ry){this.s.push({glow:true,cx,cy,r,ry:ry||r,c,al,tf:this.tf.join(' ')});}
  text(t,x,y,size,c,tf='',o={}){if(size<30&&!o.vector){this.tf.push(tf);const m=matrix(tf);this.stamp(bitmap(t),{'#':c},x,y-5,{center:true,noflip:true,slope:Math.abs(Math.abs(m[1])-.5)<.1?m[1]/m[0]:0});this.tf.pop();return;}let w=0;const gl=[...t].map(ch=>{const F=/[\u0400-\u04ff]/.test(ch)?FC:FL,g=F.charToGlyph(ch),r=[F,g,w];w+=g.advanceWidth*size/F.unitsPerEm;return r;});
    let d='';for(const[F,g,gx]of gl)d+=g.getPath(x-(o.anchor==='start'?0:w/2)+gx,y,size).toPathData(2);
    this.tf.push(tf+(this.flip?` translate(${2*x},0) scale(-1,1)`:''));if(d)this.add(d,c,{ink:!!o.bold,stroke:c,sw:.7,out:false,isText:true});this.tf.pop();}
  // объёмы
  box(x0,y0,z0,x1,y1,z1,c,o={}){const t=o.top||light(c,.18);
    this.p3([[x0,y1,z0],[x1,y1,z0],[x1,y1,z1],[x0,y1,z1]],c,o);
    this.p3([[x1,y1,z0],[x1,y0,z0],[x1,y0,z1],[x1,y1,z1]],dark(c,.24),o);
    this.p3([[x0,y0,z1],[x1,y0,z1],[x1,y1,z1],[x0,y1,z1]],t,o);}
  cyl(x,y,z0,z1,r,c,o={}){const [cx,b]=P(x,y,z0),t=P(x,y,z1)[1],R=r*90,ry=R/2,R2=(o.r2??r)*90,ry2=R2/2,g=o.bulge||0,m=(b+t)/2;
    this.path(`M${f(cx-R2)},${f(t)}Q${f(cx-Math.max(R,R2)-g)},${f(m)} ${f(cx-R)},${f(b)}C${f(cx-R)},${f(b+ry*.552*1)} ${f(cx-R*.552)},${f(b+ry)} ${f(cx)},${f(b+ry)}C${f(cx+R*.552)},${f(b+ry)} ${f(cx+R)},${f(b+ry*.552)} ${f(cx+R)},${f(b)}Q${f(cx+Math.max(R,R2)+g)},${f(m)} ${f(cx+R2)},${f(t)}Z`,c,{sh:o.sh??R*.45,shx:1,...o});
    this.ell(cx,t,R2,ry2,o.top||light(c,.2),{sw:o.sw??1.5});}
  col(c){return this.mode==='faded'?mix(desat(c,.62),PAPER,.5):this.mode==='pencil'?PAPER:this.mode==='plastic'?mix(c,'#ffffff',.07):c;}
  svg(W,H,ox,oy){const M=this.mode,pen=M==='pencil';let defs='',under='',out='',body='',id=0;
    const ink=pen?GRAPH:M==='faded'?mix(desat(INK,.4),PAPER,.4):INK;
    for(const s0 of this.s){const s={...s0};if(s.fill&&s.ink&&s.d&&!s.isText){const n=s.d.match(/-?[\d.]+/g).map(Number),X=n.filter((_,i)=>i%2==0),Y=n.filter((_,i)=>i%2);if(Math.min(Math.max(...X)-Math.min(...X),Math.max(...Y)-Math.min(...Y))<5.6)s.ink=false;}if(s.sw)s.sw=s.sw<3?2:s.sw<5?4:s.sw;const T=s.tf.trim()?` transform="${s.tf}"`:'';
      if(s.glow){if(M==='color'||M==='plastic')for(const[k,al]of[[.86,.2],[.55,.26]])body+=`<ellipse cx="${s.cx}" cy="${s.cy}" rx="${s.r*k}" ry="${s.ry*k}" fill="${s.c}" opacity="${al*Math.min(1,s.al*1.7)}"${T}/>`;continue;}
      if(s.isText){body+=`<path d="${s.d}" fill="${pen?GRAPH:this.col(s.fill)}"${s.ink?` stroke="${pen?GRAPH:this.col(s.fill)}" stroke-width="${s.sw}"`:''}${T}/>`;continue;}
      if(pen&&s.pen){if(s.pen!=='skip')body+=`<path d="${s.d}" fill="${s.pen}"${T}/>`;continue;}
      if(s.under){if(!pen)under+=`<path d="${s.d}" fill="${s.fill}" opacity="${s.alpha*(M==='faded'?.5:1)}"${T}/>`;continue;}
      if(s.out&&this.outline)out+=`<path d="${s.d}" fill="${ink}" stroke="${ink}" stroke-width="4" stroke-linejoin="round"${T}/>`;
      const al=s.alpha!==undefined?` opacity="${s.alpha}"`:'';
      const st=s.stroke?this.col(s.stroke):ink;
      if(!s.fill){body+=`<path d="${s.d}" fill="none" stroke="${pen?GRAPH:st}" stroke-width="${s.sw}" stroke-linecap="round" stroke-linejoin="round"${pen?' opacity=".7"':al}${T}/>`;continue;}
      const c=this.col(s.fill);
      if(s.sh&&!pen){const k=`c${id++}`;defs+=`<clipPath id="${k}"><path d="${s.d}"/></clipPath>`;
        let g=`<g clip-path="url(#${k})"><path d="${s.d}" fill="${this.col(dark(s.fill,s.shk??.24))}"/><path d="${s.d}" fill="${c}" transform="translate(${-s.sh},${s.shx?0:-s.sh*.7})"/>`;
        if(M==='plastic'){const n=s.d.match(/-?[\d.]+/g).map(Number);let xs=n.filter((_,i)=>i%2==0),ys=n.filter((_,i)=>i%2),x0=Math.min(...xs),x1=Math.max(...xs),y0=Math.min(...ys),y1=Math.max(...ys),w=x1-x0,h=y1-y0;
          g+=`<ellipse cx="${x0+w*.3}" cy="${y0+h*.26}" rx="${Math.max(1.5,w*.13)}" ry="${Math.max(2,h*.15)}" fill="#fff" opacity=".85" transform="rotate(20 ${x0+w*.3} ${y0+h*.26})"/><path d="${s.d}" fill="none" stroke="#fff" stroke-width="3" opacity=".35"/>`;}
        body+=`<g${T}>${g}</g></g>`;
        if(s.ink)body+=`<path d="${s.d}" fill="none" stroke="${st}" stroke-width="${s.sw}" stroke-linejoin="round"${T}/>`;
      } else if(pen){body+=`<path d="${s.d}" fill="${s.ink?PAPER:'none'}" stroke="${GRAPH}" stroke-width="${2}" opacity="${s.ink?1:.4}" stroke-linejoin="round"${T}/>`;}
      else body+=`<path d="${s.d}" fill="${c}"${s.ink?` stroke="${st}" stroke-width="${s.sw}" stroke-linejoin="round"`:''}${al}${T}/>`;
    }
    return `<svg xmlns="http://www.w3.org/2000/svg" shape-rendering="crispEdges" width="${W}" height="${H}" viewBox="${-ox} ${-oy} ${W} ${H}"><defs>${defs}</defs>${under}${out}${body}</svg>`;}
}
// Плоскость стены: 'L' смотрит влево-вниз, 'R' вправо-вниз. u растёт слева направо на экране.
function plane(a,side,c){const F=side==='L'?(u,z)=>P(u,c,z):(u,z)=>P(c,-u,z);
  const k=side==='L'?.5:-.5, sh=x=>side==='L'?x:dark(x,.2);
  return {side,F,sh,
    q(u0,z0,u1,z1,fill,o){a.poly([F(u0,z0),F(u1,z0),F(u1,z1),F(u0,z1)],sh(fill),o);},
    poly(pts,fill,o){a.poly(pts.map(p=>F(...p)),sh(fill),o);},
    line(pts,o){a.line(pts.map(p=>F(...p)),o);},
    arch(u0,z0,u1,z1,fill,o){const m=(u0+u1)/2,w=(u1-u0)/2,z=z1-w*50,pts=[[u0,z0],[u1,z0]];for(let i=0;i<=8;i++){const t=Math.PI*i/8;pts.push([m+w*Math.cos(t),z+w*50*Math.sin(t)]);}a.poly(pts.map(p=>F(...p)),sh(fill),{j:0,...o});},
    text(t,u,z,size,col){const [x,y]=F(u,z);a.text(t,0,0,size,col,`matrix(1,${k},0,1,${f(x)},${f(y)})`);}};}
module.exports={Art,P,plane,mix,dark,light,rng,TW,TH,INK,PAPER,GRAPH,f};
