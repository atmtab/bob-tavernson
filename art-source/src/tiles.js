const {Art,P,plane,mix,dark,light,INK}=require('./engine');
module.exports=def=>{
const E=.506; // нахлёст, чтобы на стыках не было щелей
const full=(a,c)=>a.p3([[-E,-E],[E,-E],[E,E],[-E,E]],c,{j:0,ink:false,out:false});
const T=(name,fn,o={})=>def(name,'tiles/floors',a=>{a.outline=0;fn(a);},{ww:true,tile:true,...o});
const patch=(a,x0,y0,x1,y1,c,o)=>a.p3([[x0,y0],[x1,y0],[x1,y1],[x0,y1]],c,{out:false,j:0,...o});

// Таверна: доски
for(let v=0;v<3;v++)T(`tavern_floor_${v}`,a=>{const b='#c98a4b';full(a,b);
  for(let i=0;i<4;i++){const y=-.5+i*.25;patch(a,-E,y-(i==0?.006:0),E,y+.25+(i==3?.006:0),mix(b,i%2?'#b5743a':'#dba063',a.rr(.15,.6)),{ink:false});
    a.l3([[-E,y+.014],[E,y+.014]],{sw:1.3,stroke:'#a5683a',j:0});
    const x=((i*.37+v*.23)%1)-.5;if(Math.abs(x)<.42){a.l3([[x,y+.03],[x,y+.24]],{sw:1.2,stroke:'#7a4826'});}
    if(i%2===v%2){const x0=a.rr(-.42,.1),yy=y+.13;a.l3([[x0,yy],[x0+a.rr(.12,.3),yy]],{sw:.8,stroke:'#a5683a',j:1.4});}}
  if(v==2){const p=P(.1,.13);a.ell(p[0],p[1],5,2.6,'#a5683a',{sw:.9,out:false,stroke:'#7a4826'});a.ell(p[0],p[1],2,1,'#7a4826',{ink:false,out:false});}});

// Погреб и подземелье
const stone=(a,b,n,gap,cols)=>{full(a,gap);const s=1/n;for(let i=0;i<n;i++)for(let j=0;j<n;j++){const g=.022,q=()=>a.rr(-.014,.014),x=-.5+i*s,y=-.5+j*s;
  a.p3([[x+g+q(),y+g+q()],[x+s-g+q(),y+g+q()],[x+s-g+q(),y+s-g+q()],[x+g+q(),y+s-g+q()]],cols[Math.floor(a.r()*cols.length)],{sw:1.2,out:false,stroke:gap});
  a.l3([[x+g+.03,y+s-g-.03],[x+g+.03,y+g+.03],[x+s*.6,y+g+.03]],{sw:1,stroke:light(b,.35),j:.5});}};
const DS=['#8587a0','#7b7d98','#9091a8','#7f7a95'];
for(let v=0;v<3;v++)T(`dungeon_floor_${v}`,a=>{stone(a,'#8587a0',2,'#4a4862',DS);
  if(v==1){a.l3([[-.4,.1],[-.2,.04],[-.13,.16],[.03,.12]],{sw:1.4,stroke:'#4a4862'});a.l3([[-.2,.04],[-.17,-.1]],{sw:1.1,stroke:'#4a4862'});}
  if(v==2)for(let i=0;i<5;i++){const p=P(a.rr(-.4,.4),a.rr(-.4,.4));a.ell(p[0],p[1],a.rr(2,4),a.rr(1.2,2),'#a3a4b8',{sw:.9,out:false,stroke:'#4a4862'});}});
T('dungeon_floor_moss',a=>{stone(a,'#8587a0',2,'#4a4862',DS);for(let i=0;i<6;i++){const p=P(a.rr(-.42,.42),a.rr(-.42,.42)),r=a.rr(4,10);a.blob([[p[0]-r,p[1]],[p[0]-r*.3,p[1]-r*.4],[p[0]+r,p[1]-r*.1],[p[0]+r*.2,p[1]+r*.45]],i%2?'#6f9a5c':'#86ad66',{ink:false,out:false,alpha:.9});}});
T('dungeon_floor_pantry',a=>{stone(a,'#8587a0',2,'#4a4862',DS); // из-под камня видны доски кладовки
  a.p3([[-.36,-.2],[-.1,-.4],[.22,-.3],[.4,-.02],[.24,.3],[-.1,.36],[-.38,.16]],'#b5743a',{out:false,sw:2,stroke:'#4a4862'});
  for(const y of[-.18,.02,.2])a.l3([[-.3+Math.abs(y)*.3,y],[.28,y]],{sw:1.2,stroke:'#7a4826'});});
T('dungeon_floor_hopscotch',a=>{stone(a,'#8587a0',2,'#4a4862',DS);const c='#f0e6c8';a.p3([[-.3,-.3],[.3,-.3],[.3,.3],[-.3,.3]],null,{out:false,stroke:c,sw:2.2});a.l3([[-.2,-.2],[.2,.2]],{stroke:'#d8584a',sw:3});a.l3([[.2,-.2],[-.2,.2]],{stroke:'#d8584a',sw:3});});
for(let v=0;v<2;v++)T(`treasure_floor_${v}`,a=>{stone(a,'#a08a80',2,'#5a4038',['#a88f7f','#b59a86','#9d8578']);
  for(let i=0;i<(v?26:9);i++){const p=P(a.rr(-.42,.42),a.rr(-.42,.42));a.ell(p[0],p[1],3.6,2,'#f3c23c',{sw:1,out:false,stroke:'#8a5a14'});a.ell(p[0]-.6,p[1]-.4,1.6,.8,'#ffe58a',{ink:false,out:false});}});

// Город
const G='#8fb457';
const grass=(a,v)=>{full(a,G);for(let i=0;i<5;i++){const p=P(a.rr(-.33,.33),a.rr(-.33,.33)),r=a.rr(7,15);a.blob([[p[0]-r,p[1]],[p[0],p[1]-r*.4],[p[0]+r,p[1]],[p[0],p[1]+r*.4]],i%2?'#9cc064':'#82a84e',{ink:false,out:false,pen:'skip'});}
  for(let i=0;i<7;i++){const p=P(a.rr(-.42,.42),a.rr(-.42,.42));a.line([[p[0]-2.5,p[1]-4],[p[0],p[1]],[p[0]+.5,p[1]-5.5]],{sw:1.2,stroke:'#5f8238'});a.line([[p[0],p[1]],[p[0]+3.2,p[1]-3.6]],{sw:1.2,stroke:'#5f8238'});}
  if(v)for(let i=0;i<5;i++){const p=P(a.rr(-.4,.4),a.rr(-.4,.4));const c=v==1?['#fff3d6','#f3c23c']:['#d8685a','#f7dc7a'];for(const[dx,dy]of[[-2,0],[2,0],[0,-1.7],[0,1.7]])a.ell(p[0]+dx,p[1]+dy,1.7,1.4,c[0],{sw:.6,out:false});a.ell(p[0],p[1],1.2,1,c[1],{ink:false,out:false});}};
for(let v=0;v<3;v++)T(`grass_${v}`,a=>grass(a,v));
// Брусчатка
const cob=(a,inside)=>{const n=4,s=1/n;for(let i=0;i<n;i++)for(let j=0;j<n;j++){const cx=-.5+(i+.5)*s+a.rr(-.012,.012),cy=-.5+(j+.5)*s+a.rr(-.012,.012);if(inside&&!inside(cx,cy))continue;const r=s*.44,pts=[];
  for(let k=0;k<8;k++){const t=k/8*2*Math.PI,q=r*(k%2?1.12:.98)*a.rr(.93,1.03);pts.push(P(cx+q*Math.cos(t),cy+q*Math.sin(t)));}
  a.blob(pts,['#c9b79c','#bba88f','#d6c6aa','#b5a596'][Math.floor(a.r()*4)],{sw:1.1,out:false,stroke:'#7d6a5a'});const p=P(cx-.03,cy-.03);a.line([[p[0]-5,p[1]-1],[p[0]+1,p[1]-3.5]],{sw:1.1,stroke:'#efe3cb'});}};
for(let v=0;v<3;v++)T(`cobble_${v}`,a=>{full(a,'#94826e');cob(a);if(v==2){const p=P(.1,0);a.blob([[p[0]-15,p[1]],[p[0]-2,p[1]-6],[p[0]+16,p[1]-1],[p[0]+3,p[1]+6]],'#8fb9c9',{sw:1.2,out:false,stroke:'#5b8296'});a.line([[p[0]-7,p[1]-1],[p[0]+1,p[1]-3]],{sw:1.4,stroke:'#dff0f2'});}});
// Дорожка с автотайлингом: биты 1=x-, 2=y-, 4=x+, 8=y+
for(let m=0;m<16;m++)T(`path_${String(m).padStart(2,'0')}`,a=>{grass(a,0);
  const lay=(w,c,pen)=>{const pts=[];for(let k=0;k<12;k++){const t=k/12*2*Math.PI,q=w*1.12;pts.push(P(q*Math.cos(t),q*Math.sin(t)));}a.blob(pts,c,{ink:false,out:false,pen});
    const o={ink:false,pen};if(m&1)patch(a,-E,-w,0,w,c,o);if(m&2)patch(a,-w,-E,w,0,c,o);if(m&4)patch(a,0,-w,E,w,c,o);if(m&8)patch(a,-w,0,w,E,c,o);};
  lay(.32,'#6f8f42','skip');lay(.29,'#8a6440','#8a857c');lay(.27,'#cfa36b','#fbf7ec');
  for(let i=0;i<5;i++){const p=P(a.rr(-.2,.2),a.rr(-.2,.2));a.ell(p[0],p[1],a.rr(1.6,3),a.rr(1,1.7),i%2?'#e2bd86':'#b0854f',{ink:false,out:false});}});
T('flowerbed',a=>{full(a,G);a.p3([[-.42,-.42],[.42,-.42],[.42,.42],[-.42,.42]],'#7a5236',{out:false,sw:2});
  for(let i=0;i<4;i++)for(let j=0;j<4;j++){const p=P(-.3+i*.2,-.3+j*.2);a.line([p,[p[0],p[1]-8]],{sw:1.6,stroke:'#4f7a35'});a.ell(p[0],p[1]-9,3.6,3.2,['#d8584a','#f3c23c','#c77bb8','#fff3d6'][(i+j)%4],{sw:1,out:false});}});
// Белизна
const gridEdge=a=>{for(const q of[[[-.5,-.488],[.5,-.488]],[[-.488,-.5],[-.488,.5]]])a.l3(q,{sw:1,stroke:'#c9c3b6',j:0});};
T('white_grid',a=>{full(a,'#fbf7ec');gridEdge(a);},{ww:false});
T('white_grid_fine',a=>{full(a,'#fbf7ec');for(const k of[-.25,0,.25]){a.l3([[k,-.5],[k,.5]],{sw:.6,stroke:'#e6e0d2',j:0});a.l3([[-.5,k],[.5,k]],{sw:.6,stroke:'#e6e0d2',j:0});}gridEdge(a);},{ww:false});
T('white_sketch_grass',a=>{full(a,'#fbf7ec');gridEdge(a);for(let i=0;i<9;i++){const p=P(-.32+(i%3)*.32+a.rr(-.08,.08),-.32+Math.floor(i/3)*.32+a.rr(-.08,.08)),c=i%4?'#8a857c':'#82a84e';a.line([[p[0]-3,p[1]-5],p,[p[0]+1,p[1]-7]],{sw:1.2,stroke:c,j:2});a.line([p,[p[0]+4,p[1]-4]],{sw:1.2,stroke:c,j:2});}},{ww:false});
T('white_sketch_road',a=>{full(a,'#fbf7ec');a.p3([[-.5,-.27],[.5,-.27],[.5,.27],[-.5,.27]],'#ead9b8',{ink:false,out:false});for(const y of[-.27,.27])a.l3([[-.5,y],[-.1,y+.02],[.2,y-.015],[.5,y]],{sw:1.4,stroke:'#8a857c',j:2});for(let i=0;i<7;i++){const x=a.rr(-.42,.3);a.l3([[x,-.2+i*.06],[x+.14,-.22+i*.06]],{sw:.9,stroke:'#b9a98a',j:2});}},{ww:false});
// Метки на клетку
const M=(n,fn)=>def(n,'tiles/markers',a=>{a.outline=0;fn(a);},{tile:true});
const ring=(a,c,al)=>{a.p3([[-.45,-.45],[.45,-.45],[.45,.45],[-.45,.45]],c,{out:false,ink:false,alpha:al,j:0});a.p3([[-.45,-.45],[.45,-.45],[.45,.45],[-.45,.45]],null,{out:false,stroke:c,sw:2.6,j:0});};
M('mark_move',a=>ring(a,'#5aa0c8',.25));M('mark_target',a=>ring(a,'#d8584a',.28));M('mark_help',a=>ring(a,'#f3c23c',.3));
M('mark_footnote',a=>{a.p3([[-.44,-.44],[.44,-.44],[.44,.44],[-.44,.44]],'#fbf7ec',{out:false,sw:2.4,j:0});for(let i=0;i<6;i++)a.l3([[-.34,-.08+i*.075],[i==5?.02:.34,-.08+i*.075]],{sw:1.3,stroke:'#77716b'});a.stamp(['...#...','.#.#.#.','..###..','.#.#.#.','...#...'],{'#':'#c23b3b'},0,-1,{center:true});for(const[x,y]of[[-.36,-.36],[.36,-.36],[-.36,.36],[.36,.36]]){const p=P(x,y);a.ell(p[0],p[1]-1,3.4,2.6,'#c23b3b',{sw:1.2,out:false});}});
M('mark_die_shadow_2x2',a=>{a.ell(0,0,92,46,'#2a1430',{ink:false,out:false,alpha:.2});a.ell(0,0,66,33,'#2a1430',{ink:false,out:false,alpha:.25});});

// ---------- Стены ----------
const H=130;
// pl — плоскость, рисуем лицо стены на один тайл, верхнюю кромку и линии. Боковых линий нет, чтобы модули сходились
const wall=(name,face,o={})=>{for(const side of['ne','nw'])def(`${name}_${side}`,'tiles/walls',a=>{a.outline=0;const h=o.h||H,s=side==='ne'?'L':'R',p=plane(a,s,-.5);
  p.q(-E,-.6,E,h,o.c,{ink:false,out:false,j:0});face(a,p,side);
  const top=o.top||light(o.c,.25),t=.62;const pts=s==='L'?[[-E,-.5,h],[E,-.5,h],[E,-t,h],[-E,-t,h]]:[[-.5,E,h],[-.5,-E,h],[-t,-E,h],[-t,E,h]];
  if(!o.noTop){a.p3(pts,top,{ink:false,out:false,j:0});a.l3([pts[0],pts[1]],{sw:1.8,j:0});a.l3([pts[2],pts[3]],{sw:3,j:0});}
  a.line([p.F(-E,0),p.F(E,0)],{sw:2.4,j:0});},{ww:true,tile:true});};
const plaster='#ecd3a0',beam='#8a5230';
const tav=(a,p,mid=true)=>{p.q(-E,0,E,34,'#a8693c',{ink:false,out:false,j:0});for(let i=0;i<6;i++){const u=-.5+i/6;p.line([[u,1],[u,33]],{sw:1.1,stroke:'#6b3d20'});}
  p.q(-E,32,E,39,beam,{out:false,j:0,ink:false});p.line([[-E,32],[E,32]],{j:0});p.line([[-E,39],[E,39]],{j:0});
  p.q(-E,118,E,130,beam,{out:false,j:0,ink:false});p.line([[-E,118],[E,118]],{j:0});
  for(let i=0;i<4;i++){const u=a.rr(-.4,.3),z=a.rr(50,108);p.line([[u,z],[u+.09,z+2]],{sw:1.1,stroke:'#cdae76'});}
  if(mid){p.q(-.5,39,-.43,118,beam,{out:false,sw:1.2});}};
wall('wall_tavern',(a,p)=>tav(a,p),{c:plaster,top:beam});
wall('wall_tavern_brace',(a,p)=>{tav(a,p);p.poly([[-.43,39],[-.32,39],[.5,112],[.5,118],[.42,118],[-.43,46]],beam,{out:false,sw:1.2});},{c:plaster,top:beam});
wall('wall_tavern_window',(a,p,s)=>{tav(a,p);p.q(-.29,50,.29,106,beam,{out:false,sw:1.6});p.q(-.23,55,.23,101,'#8fc6d8',{out:false,sw:1.4});p.poly([[-.2,58],[-.05,58],[.12,99],[-.03,99]],'#c9e8ea',{ink:false,out:false});p.line([[0,55],[0,101]],{sw:3,stroke:beam});p.line([[-.23,78],[.23,78]],{sw:3,stroke:beam});p.q(-.33,46,.33,51,'#a8693c',{out:false,sw:1.4});},{c:plaster,top:beam});
wall('wall_tavern_screen_window',(a,p,s)=>{tav(a,p);p.q(-.35,48,.35,110,beam,{out:false,sw:1.6});p.q(-.29,53,.29,105,'#f3d9a8',{out:false,sw:1.4}); // в окне видна Ширма
  p.poly([[-.29,60],[-.29,78],[-.2,88],[-.12,76],[-.02,94],[.08,78],[.16,86],[.29,72],[.29,60]],'#8d86ad',{out:false,sw:1.4});p.q(-.29,53,.29,61,'#fbf7ec',{out:false,sw:1.2});p.line([[-.29,57],[.29,57]],{sw:.7,stroke:'#b9b4aa'});for(const u of[-.15,0,.15])p.line([[u,53],[u,61]],{sw:.7,stroke:'#b9b4aa'});},{c:plaster,top:beam});
const planks=(p,u0,z0,u1,z1,c,n=4)=>{p.q(u0,z0,u1,z1,c,{out:false,sw:1.6});for(let i=1;i<n;i++){const u=u0+(u1-u0)*i/n;p.line([[u,z0],[u,z1]],{sw:1.2,stroke:'#5d3419'});}};
const cellarDoor=(a,p,open)=>{tav(a,p,false);p.q(-.42,0,.42,110,'#6b3d20',{out:false,sw:1.8});
  if(!open){planks(p,-.34,0,.34,102,'#b9783f');for(const z of[18,82])p.q(-.34,z,.2,z+6,'#5b5560',{out:false,sw:1.2});
    p.q(-.41,54,.41,76,'#fbf0cf',{out:false,sw:1.2});p.text('Погреб',0,62.5,11.5,'#3b2317');const k=p.F(.25,40);a.ell(k[0],k[1],3.8,4.2,'#f3c23c',{out:false,sw:1.4});a.ell(k[0]-1,k[1]-1.3,1.2,1.2,'#fff3cf',{out:false,ink:false});}
  else{p.q(-.34,0,.34,102,'#1f2748',{out:false,sw:1.6});for(let i=0;i<4;i++)p.q(-.34+i*.05,26-i*9,.34-i*.05,34-i*9,mix('#8a8fb5','#1f2748',i*.24),{out:false,sw:1});const g=p.F(0,48);a.glow(g[0],g[1],35,'#59c3ff',.75,46);
    for(const u of[-.24,.24]){const q=p.F(u,62);a.line([[q[0],q[1]+10],q],{sw:2.6});a.path(`M${q[0]-4},${q[1]}Q${q[0]-3},${q[1]-9} ${q[0]},${q[1]-14}Q${q[0]+5},${q[1]-7} ${q[0]+4},${q[1]}Z`,'#7fdcff',{out:false,sw:1.1,stroke:'#2f6fae'});}}};
wall('wall_cellar_door_closed',(a,p)=>cellarDoor(a,p,false),{c:plaster,top:beam});
wall('wall_cellar_door_open',(a,p)=>cellarDoor(a,p,true),{c:plaster,top:beam});
wall('wall_tavern_exit',(a,p)=>{tav(a,p,false);p.arch(-.42,0,.42,112,'#6b3d20',{out:false,sw:1.8});p.arch(-.34,0,.34,104,'#a5653a',{out:false,sw:1.6});for(const u of[-.17,0,.17])p.line([[u,0],[u,98]],{sw:1.2,stroke:'#5d3419'});const k=p.F(-.24,46);a.ell(k[0],k[1],3.6,4,'#8f8a94',{out:false,sw:1.4});},{c:plaster,top:beam});
// подземелье
const D='#6f7090';
const brick=(a,p,h=H,b=D)=>{const rows=6,rh=h/rows;for(let r=0;r<rows;r++){const off=r%2?.25:0;for(let i=-1;i<2;i++){let u0=-.5+off+i*.5,u1=u0+.5;u0=Math.max(u0,-E);u1=Math.min(u1,E);if(u1-u0<.05)continue;const g=.018,q=()=>0;
  p.poly([[u0+(u0>-.49?g:0),r*rh+1+q()],[u1-(u1<.49?g:0),r*rh+1+q()],[u1-(u1<.49?g:0),(r+1)*rh-1.4+q()],[u0+(u0>-.49?g:0),(r+1)*rh-1.4+q()]],mix(b,a.r()<.5?'#8f90aa':'#5d5c7e',a.rr(.05,.55)),{out:false,ink:false});
  if(u1-u0>.2)p.line([[u0+.04,(r+1)*rh-5],[u0+.17,(r+1)*rh-5]],{sw:1.1,stroke:'#a2a3ba'});}}};
const dg={c:'#3e3b58',top:'#9596ae'};
wall('wall_dungeon',(a,p)=>brick(a,p),dg);
wall('wall_dungeon_cracked',(a,p)=>{brick(a,p);p.line([[-.1,120],[0,96],[-.08,80],[.06,58],[.02,44]],{sw:2.2,stroke:'#2d2a44'});p.line([[0,96],[.14,88]],{sw:1.5,stroke:'#2d2a44'});},dg);
wall('wall_dungeon_wallpaper',(a,p)=>{brick(a,p); // обои кладовки
  p.poly([[-.34,28],[-.1,18],[.24,26],[.36,54],[.3,92],[.02,104],[-.26,94],[-.4,62]],'#f0dca8',{out:false,sw:2.2});
  for(let i=0;i<4;i++)for(let j=0;j<4;j++){const u=-.24+i*.16+(j%2)*.05,z=38+j*17;if(u>.28)continue;const q=p.F(u,z);a.ell(q[0]-1.6,q[1],2.2,1.9,'#d8785a',{ink:false,out:false});a.ell(q[0]+1.6,q[1]+.8,2.2,1.9,'#d8785a',{ink:false,out:false});a.line([[q[0],q[1]+2],[q[0]+1,q[1]+6]],{sw:1.1,stroke:'#6f9a5c'});}
  p.poly([[.24,26],[.36,54],[.22,46]],'#fff3d6',{out:false,sw:1.3});},dg);
const flame=(a,x,y,s,c1,c2,st)=>{a.path(`M${x-5*s},${y}Q${x-7*s},${y-9*s} ${x-1*s},${y-18*s}Q${x},${y-11*s} ${x+3*s},${y-13*s}Q${x+8*s},${y-6*s} ${x+5*s},${y}Q${x},${y+4*s} ${x-5*s},${y}Z`,c1,{out:false,sw:1.3,stroke:st});a.path(`M${x-2.4*s},${y}Q${x-3*s},${y-5*s} ${x},${y-9*s}Q${x+4*s},${y-3*s} ${x+2.4*s},${y}Z`,c2,{ink:false,out:false});};
wall('wall_dungeon_torch_blue',(a,p)=>{brick(a,p);const q=p.F(0,72);a.glow(q[0],q[1]-8,35,'#59c3ff',.6);a.poly([[q[0]-4,q[1]],[q[0]+4,q[1]],[q[0]+2,q[1]+20],[q[0]-2,q[1]+20]],'#7a4a28',{out:false});p.q(-.09,56,.09,61,'#4b4654',{out:false});flame(a,q[0],q[1],1.15,'#59b8f0','#d9f6ff','#2f6fae');},dg);
wall('wall_dungeon_step_sign',(a,p)=>{brick(a,p);p.q(-.38,48,.38,82,'#c98a4b',{out:false,sw:1.8});{const q=p.F(0,65);a.stamp(['##.......####','##.......####','##....#######','......#######','##.##########'],{'#':'#3b2317'},q[0],q[1],{center:true,slope:p.side==='L'?.5:-.5});}for(const u of[-.34,.34]){const q=p.F(u,65);a.ell(q[0],q[1],1.5,1.5,'#5b5560',{out:false,ink:false});}},dg);
wall('wall_dungeon_arch',(a,p)=>{brick(a,p);p.arch(-.42,0,.42,114,'#9a9bb2',{out:false,sw:1.8});p.arch(-.32,0,.32,102,'#1c1a30',{out:false,sw:1.6});},dg);
wall('wall_dungeon_broken',(a,p)=>{brick(a,p);p.poly([[-.44,0],[-.38,30],[-.42,58],[-.26,84],[-.2,108],[.04,100],[.2,112],[.34,82],[.42,52],[.36,24],[.44,0]],'#1c1a30',{out:false,sw:2.4});for(let i=0;i<7;i++){const q=p.F(a.rr(-.4,.4),a.rr(-6,6)),r=a.rr(3,7);a.poly([[q[0]-r,q[1]],[q[0]-r*.4,q[1]-r*.8],[q[0]+r*.7,q[1]-r*.6],[q[0]+r,q[1]+r*.3]],'#8587a0',{out:false});}},dg);
wall('wall_dungeon_riddle_door',(a,p)=>{brick(a,p);p.arch(-.44,0,.44,122,'#8d8ea6',{out:false,sw:2});p.line([[0,0],[0,20]],{sw:1.4});
  p.poly([[-.3,84],[-.24,30],[-.1,18],[.1,18],[.24,30],[.3,84],[.16,102],[-.16,102]],'#b3b3c4',{out:false,sw:1.8});
  for(const u of[-.13,.13]){const q=p.F(u,74);a.ell(q[0],q[1],6.4,4.6,'#4a4862',{out:false,sw:1.2});a.ell(q[0]+1,q[1],2,2.4,'#f3c23c',{out:false,ink:false});p.line([[u-.09,u<0?88:84],[u+.09,u<0?84:88]],{sw:3});}
  p.poly([[-.03,70],[.03,70],[.07,50],[-.07,50]],'#9d9eb4',{out:false,sw:1.3});p.poly([[-.15,40],[.15,40],[.1,30],[-.1,30]],'#2d2a44',{out:false,sw:1.4});},dg);
// город
const cw='#cbb591';
const cityb=(a,p,h)=>brick(a,p,h,cw);
const brickC=(a,p,h)=>{const rows=7,rh=h/rows;for(let r=0;r<rows;r++)for(let i=-1;i<2;i++){let u0=Math.max(-E,-.5+(r%2?.25:0)+i*.5),u1=Math.min(E,-.5+(r%2?.25:0)+i*.5+.5);if(u1-u0<.05)continue;p.q(u0+(u0>-.49?.018:0),r*rh+1.2,u1-(u1<.49?.018:0),(r+1)*rh-1.2,mix(cw,a.r()<.5?'#dccaa6':'#b59d7c',a.rr(.1,.8)),{out:false,ink:false,j:0});}};
const crenel=(a,p,side)=>{for(const c of[-.27,.23]){const[x0,x1]=[c-.13,c+.13];if(side==='ne')a.box(x0,-.62,150,x1,-.5,168,cw,{out:false,sw:1.6});else a.box(-.62,-x1,150,-.5,-x0,168,cw,{out:false,sw:1.6});}};
for(const side of['ne','nw'])def(`wall_city_${side}`,'tiles/walls',a=>{a.outline=0;const s=side==='ne'?'L':'R',p=plane(a,s,-.5);p.q(-E,-.6,E,150,'#8b7558',{ink:false,out:false,j:0});brickC(a,p,150);const t=.62,h=150,pts=s==='L'?[[-E,-.5,h],[E,-.5,h],[E,-t,h],[-E,-t,h]]:[[-.5,E,h],[-.5,-E,h],[-t,-E,h],[-t,E,h]];a.p3(pts,light(cw,.3),{ink:false,out:false,j:0});a.l3([pts[2],pts[3]],{sw:3,j:0});a.l3([pts[0],pts[1]],{sw:1.6,j:0});a.line([p.F(-E,0),p.F(E,0)],{sw:2.4,j:0});crenel(a,p,side);},{ww:true,tile:true});
// угловые столбы
const post=(n,c,h)=>def(n,'tiles/walls',a=>{a.outline=2;a.box(-.62,-.62,0,-.49,-.49,h,c);},{ww:true});
post('post_tavern',beam,134);post('post_dungeon',D,134);post('post_city',cw,172);
// фасад без окон для внешних (ближних) границ: низкий бортик
for(const[n,c]of[['tavern',beam],['dungeon',D]])for(const side of['se','sw'])def(`curb_${n}_${side}`,'tiles/walls',a=>{a.outline=0;const p=plane(a,side==='sw'?'L':'R',.56);p.q(-E,-14,E,6,c,{ink:false,out:false,j:0});a.line([p.F(-E,-14),p.F(E,-14)],{sw:3,j:0});a.line([p.F(-E,6),p.F(E,6)],{sw:1.6,j:0});const pts=side==='sw'?[[-E,.56,6],[E,.56,6],[E,.5,6],[-E,.5,6]]:[[.56,E,6],[.56,-E,6],[.5,-E,6],[.5,E,6]];a.p3(pts,light(c,.25),{ink:false,out:false,j:0});a.line([P(...pts[2]),P(...pts[3])],{sw:1.4,j:0});},{ww:true,tile:true});
// ступени погреба
def('stairs_down_blue','tiles/floors',a=>{a.outline=0;a.p3([[-.5,-.5],[.5,-.5],[.5,.5],[-.5,.5]],'#6f7090',{out:false,sw:1.6,j:0});a.p3([[-.4,-.4],[.4,-.4],[.4,.4],[-.4,.4]],'#1f2748',{out:false,j:0});for(let i=0;i<5;i++){const x=.4-i*.16,z=-i*5;a.p3([[x-.16,-.4,z],[x,-.4,z],[x,.4,z],[x-.16,.4,z]].map(([x,y,z])=>[x,Math.min(y,.4),0]),mix('#a9abc4','#1f2748',i*.2),{out:false,sw:1.3,j:0});}a.glow(-26,-14,34,'#59c3ff',.7,20);},{ww:true,tile:true});
};
