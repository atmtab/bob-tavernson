const {dark,light,mix,INK}=require('./engine');
const flame=(a,x,y,s,c1='#f79a3a',c2='#ffe58a',st='#a8401c')=>{a.path(`M${x-5*s},${y}Q${x-7*s},${y-9*s} ${x-1*s},${y-18*s}Q${x},${y-11*s} ${x+3*s},${y-13*s}Q${x+8*s},${y-6*s} ${x+5*s},${y}Q${x},${y+4*s} ${x-5*s},${y}Z`,c1,{sw:1.3,stroke:st});a.path(`M${x-2.4*s},${y}Q${x-3*s},${y-5*s} ${x},${y-9*s}Q${x+4*s},${y-3*s} ${x+2.4*s},${y}Z`,c2,{ink:false,out:false});};
const SK='#f0bf94',gold='#f3c23c',iron='#a9afc0',red='#c9483c',wood='#9a5f34',paper='#fbf0cf';
// Риг: ноги, корпус, руки, голова. front — смотрит вправо-вниз, back — вправо-вверх. Левые направления — зеркало.
function rig(a,o,p){const F=p.dir==='front',k=o.k||1,kx=(o.kx||1)*k,sw=o.sw||12,hw=o.hw||11;
  if(o.shadow)o.shadow(a,F);else a.shadow((o.sr||20)*kx,(o.sr||20)*kx*.48,0,1);
  if(o.base){a.path('M-23,1 L-23,6 Q-20,17 0,17.5 Q20,17 23,6 L23,1Z','#2f3542',{});a.ell(0,1,23,11.5,'#4a5468',{});a.ell(0,1,18,8.6,null,{out:false,stroke:'#6d7890',sw:1.2});}
  a.push(`scale(${kx},${k})`);
  const leg=(x,s,far)=>{const c=far?dark(o.legs||'#5a4636',.2):(o.legs||'#5a4636'),b=o.boots||'#4a3024';
    if(p.sit){const fx=x+(F?9:7),fy=F?1:-6;if(!o.robe)a.path(`M${x-5},-20 L${x+4},-21 L${fx+5},-15 L${fx+4},${fy-4} L${fx-4},${fy-4} L${fx-4},-10 L${x-5},-12Z`,c);a.path(`M${fx-5},${fy-6} L${fx+4},${fy-6} Q${fx+10},${fy} ${fx+7},${fy+2} L${fx-5},${fy+2}Z`,b,{sh:2});return;}
    const dx=s*7,dy=s*(F?3.2:-3.2),l=p.lift&&far===(p.lift>0)?-4:0,fx=x+dx,fy=dy+l;
    if(!o.robe)a.path(`M${x-4.6},-20 L${x+4.6},-20 L${fx+4.2},${fy-4} L${fx-4.2},${fy-4}Z`,c);
    a.path(F?`M${fx-5},${fy-7} L${fx+4},${fy-7} Q${fx+10},${fy-3} ${fx+8.5},${fy+2} L${fx-5},${fy+2}Z`:`M${fx-5},${fy-7} L${fx+5},${fy-7} Q${fx+8},${fy-3} ${fx+6},${fy} L${fx-5},${fy+.5}Z`,b,{sh:2});};
  if(!o.nolegs){leg(5.5,-p.s,true);leg(-5.5,p.s,false);}
  a.push(`translate(0,${p.dy||0})`);
  const sy=o.sy||-45;
  const arm=(x,ang,c,hold,far)=>{a.push(`translate(${x},${sy}) rotate(${ang})`);const L=o.al||20;if(o.armFn)o.armFn(a,far);else{a.path(`M-4.6,0 Q0,-6 4.8,0 L${o.cuff||4},${L-3} L-${o.cuff||4},${L-3}Z`,far?dark(c,.16):c,{sh:2});if(o.bare)a.path(`M-3.6,${L*.45} L3.6,${L*.45} L3.4,${L-2} L-3.4,${L-2}Z`,far?dark(o.skin||SK,.12):(o.skin||SK));}
    a.push(`translate(0,${L})`);if(hold&&!hold.over)hold(a,-ang);a.ell(0,0,4.3,4.2,o.glove||(far?dark(o.skin||SK,.1):o.skin||SK),{});if(hold&&hold.over)hold(a,-ang);a.pop();a.pop();};
  const ar=p.armR??(o.armR??-14)+p.s*(o.swing??16)*-1,al=p.armL??(o.armL??14)+p.s*(o.swing??16);
  if(F&&o.behind)o.behind(a,F,p);
  if(!p.noR&&!(p.rFront))arm(sw-1,ar,o.sleeve||o.body,o.holdR,true);
  const bt=p.sit&&o.robe?-9:o.robe?-3:-15;
  a.path(o.robe?`M${-sw},${sy-1} Q0,${sy-7} ${sw},${sy-1} L${hw+4},${bt} Q0,${bt+7} ${-hw-4},${bt}Z`:`M${-sw},${sy-1} Q0,${sy-7} ${sw},${sy-1} Q${hw+(o.belly||0)+2},-30 ${hw},-15 Q0,-10 ${-hw},-15 Q${-hw-(o.belly||0)-2},-30 ${-sw},${sy-1}Z`,o.body,{sh:4.5});
  if(o.front&&F)o.front(a,p);if(o.back&&!F)o.back(a,p);
  if(!F&&o.behind)o.behind(a,F,p);
  if(p.rFront)arm(sw-1,ar,o.sleeve||o.body,o.holdR,false);
  arm(-sw+1,al,o.sleeve||o.body,o.holdL,false);
  a.push(`translate(${F?1.5:0},${(o.hy||-62)+(p.hdy||0)})`);
  const s=o.skin||SK;
  if(o.head)o.head(a,F,p);else{
    if(o.hairBack)o.hairBack(a,F);
    if(F){a.ell(-15,2,3.6,4.6,s,{sh:1});a.path('M-15,-3 Q-15,-17 1,-17 Q17,-17 17,-1 Q17,15 3,16 Q-14,15 -15,-3Z',s,{sh:3.5,shk:.14});
      if(o.bigFace){for(const x of[0,10])if(p.blink)a.line([[x-3,0],[x+3,0]],{sw:2});else{a.ell(x,0,2.6,3.2,'#fff8e4',{ink:false,out:false});a.ell(x+.8,.6,1.5,2.2,INK,{ink:false,out:false});}
        a.line([[-4,-5],[3,-7.6]],{sw:2,stroke:o.browC});a.line([[8,-7.6],[14,-5]],{sw:2,stroke:o.browC});a.path('M4,4 Q8,2 10,5 Q9,7.4 5,7Z',dark(s,.2),{ink:false,out:false});if(o.beard)o.beard(a);a.line([[2,11.6],[6,10],[11,11.6]],{sw:2});}
      else{const b=o.brow??0,K={K:INK,B:o.browC||INK,g:o.glasses,n:dark(s,.22),r:'#e08a6a',m:'#7a3428',w:'#fff8e4'};
        a.stamp(b>0?['B.....B','.B...B.']:b<0?['.B...B.','B.....B']:['BB...BB'],K,0,b?-8:-7);
        if(o.glasses)a.stamp(p.blink?['ggg.ggg','gngggng','ggg.ggg']:['ggg.ggg','gKgggKg','gKg.gKg','ggg.ggg'],K,0,-4);
        else a.stamp(p.blink?['.......','KK...KK']:['.K...K.','.K...K.'],K,0,-2);
        a.stamp(['...nn'],K,0,o.glasses?4:3);if(!o.noblush)a.stamp(['r......r'],K,-2,5);
        if(o.beard)o.beard(a);
        if(p.mouth==='open')a.stamp(['mm','mm','mm'],K,5,9);else if(!o.nomouth)a.stamp(o.sad?['.mm.','m..m']:['m..m','.mm.'],K,3,9);}
    }else{a.path('M-16,-2 Q-16,-17 0,-17 Q16,-17 16,-2 Q16,14 0,15 Q-16,14 -16,-2Z',s,{sh:3.5});a.ell(14,2,3.2,4.4,s,{});}
    if(o.hair)o.hair(a,F);if(o.hat)o.hat(a,F);}
  a.pop();
  if(o.over)o.over(a,F,p);
  a.pop();a.pop();}
// волосы
const H={
 short:c=>(a,F)=>F?a.path('M-17,2 Q-20,-20 1,-21 Q19,-20 18,-5 Q13,-11 4,-10 Q-6,-10 -10,-6 Q-12,-1 -12,4Z',c,{sh:3}):a.path('M-17,5 Q-20,-21 0,-21 Q20,-21 17,5 Q8,13 -8,11Z',c,{sh:4}),
 bald:c=>(a,F)=>F?a.path('M-17,3 Q-18,-9 -12,-11 Q-11,-3 -11,5 Q-14,8 -17,3Z',c,{sh:2}):a.path('M-17,-4 Q-10,0 0,-1 Q10,0 17,-4 Q18,8 10,12 Q0,14 -10,12 Q-18,8 -17,-4Z',c,{sh:3}),
 long:c=>(a,F)=>F?a.path('M-17,18 Q-22,-20 1,-21 Q20,-20 18,-3 Q12,-12 3,-11 Q-7,-10 -9,-3 Q-8,10 -10,20Z',c,{sh:3}):a.path('M-17,22 Q-21,-21 0,-21 Q21,-21 17,22 Q0,28 -17,22Z',c,{sh:4}),
 bun:c=>(a,F)=>{a.ell(F?-6:0,-20,8,7,c,{sh:2});(H.short(c))(a,F);},
};
const cape=(c,w=16,h=-6)=>(a,F,p)=>{if(F)a.path(`M-13,-46 Q-${w+4},-26 -${w+3},${h} Q0,${h+5} ${w},${h} L13,-46Z`,dark(c,.2),{sh:3});else{a.path(`M-13,-47 Q0,-51 13,-47 Q${w+4},-26 ${w+2},${h} Q0,${h+6} -${w+2},${h} Q-${w+4},-26 -13,-47Z`,c,{sh:5});a.line([[-5,-38],[-7,h+1]],{sw:1.2,stroke:dark(c,.4)});a.line([[5,-38],[7,h+1]],{sw:1.2,stroke:dark(c,.4)});}};
const belt=(c='#5d3419',b=gold)=>a=>{a.path('M-12.5,-23 Q0,-18 12.5,-23 L12.5,-18.5 Q0,-13.5 -12.5,-18.5Z',c,{out:false});a.poly([[1,-21.5],[7,-22],[7,-16.5],[1,-16]],b,{out:false,sw:1.1});};
const apron=c=>a=>{a.path('M-6,-42 L9,-42 L12,-26 Q14,-12 11,-7 Q2,-3 -9,-7 Q-12,-16 -10,-26Z',c,{sh:3});a.line([[-7,-41],[-10,-47]],{sw:2});a.line([[9,-41],[10,-47]],{sw:2});a.path('M-5,-24 L8,-24 L7,-15 Q1,-13 -4,-15Z',null,{out:false,sw:1.2});};
const apronB=c=>a=>{a.line([[-13,-27],[13,-27]],{sw:4.6});a.line([[-13,-27],[13,-27]],{sw:2.4,stroke:c});a.path('M0,-27 L-6,-17 M0,-27 L6,-16',null,{sw:3,stroke:c,out:false});};
const up=fn=>(a,r)=>{a.push(`rotate(${r})`);fn(a);a.pop();};const over=f=>{f.over=true;return f;};
const sword=up(a=>{a.poly([[-2.6,-6],[2.6,-6],[2.4,-44],[0,-50],[-2.4,-44]],'#dfe4ee',{sh:1.6});a.poly([[-8,-8],[8,-8],[8,-4.6],[-8,-4.6]],gold);a.poly([[-1.8,-4],[1.8,-4],[1.8,5],[-1.8,5]],'#5d3419');});
const dagger=up(a=>{a.poly([[-2,-4],[2,-4],[0,-19]],'#dfe4ee');a.poly([[-5,-5],[5,-5],[5,-2.6],[-5,-2.6]],'#4b4654');});
const chars={
 bob:{ru:'Боб Тавернсон',body:'#e9dcc0',sleeve:'#e9dcc0',bare:1,legs:'#6b5140',belly:3,sw:12.5,hw:12,browC:'#5a3820',
  front:a=>{apron('#5f8f6a')(a);},back:apronB('#5f8f6a'),hair:H.short('#6b4426'),nomouth:1,
  beard:a=>{a.path('M-12,5 Q-6,8 -1,7.5 Q7,4.5 15,7 Q17,9 14,13 Q6,20 -4,17 Q-12,13 -12,5Z','#6b4426',{sh:2.4});a.path('M3,11 Q7,13.6 11,11',null,{stroke:'#f0bf94',sw:2,out:false});},
  over:(a,F)=>{a.path(F?'M-14,-49 Q-9,-52 -5,-48 L-6,-30 L-13,-31Z':'M6,-49 Q10,-52 14,-48 L13,-29 L6,-30Z','#fff8e8',{sh:2});a.line(F?[[-12.6,-35],[-6,-34]]:[[6.4,-34],[13,-33]],{sw:1.6,stroke:'#c9483c'});}},
 bob_mug:null,
 stranger:{ru:'Незнакомец в углу',body:'#4d6150',robe:1,legs:'#2e3a32',boots:'#2e2a28',front:a=>{a.line([[1,-44],[2,-6]],{sw:1.6});a.ell(1,-44,3,3,gold,{out:false,sw:1});},
  head:(a,F)=>{a.path('M-19,14 Q-23,-14 -4,-23 Q4,-27 8,-22 Q22,-14 20,6 Q18,18 2,19 Q-14,20 -19,14Z','#4d6150',{sh:4});if(F){a.path('M-6,12 Q-11,-10 5,-14 Q19,-10 17,6 Q14,15 4,15 Q-2,15 -6,12Z','#16161f',{out:false});}else a.line([[0,-22],[1,14]],{sw:1.2});}},
 stranger_unhooded:{ru:'Незнакомец без капюшона',body:'#4d6150',robe:1,boots:'#2e2a28',front:a=>{a.path('M-15,-44 Q0,-34 16,-44 Q12,-52 0,-52 Q-12,-52 -15,-44Z','#5d7560',{sh:2});a.line([[1,-38],[2,-6]],{sw:1.6});},back:a=>a.path('M-15,-46 Q0,-28 15,-46 Q0,-54 -15,-46Z','#5d7560',{sh:2}),
  head:(a,F)=>{a.path('M-16,-2 Q-16,-18 1,-18 Q17,-18 17,-1 Q16,16 2,17 Q-15,15 -16,-2Z','#fbf7ec',{sh:3,shk:.1});if(F){a.line([[-3,-1],[13,-1]],{sw:.8,stroke:'#cfc9bc'});a.line([[5,-10],[6,11]],{sw:.8,stroke:'#cfc9bc'});a.ell(5,0,11,12,null,{sw:.8,stroke:'#cfc9bc',out:false});}}},
 aldebrand:{ru:'Сэр Альдебранд Непреклонный',base:1,body:'#c3cad8',sleeve:'#c3cad8',legs:'#a4acbe',boots:'#8b93a8',glove:'#a4acbe',sw:14,hw:12,holdR:sword,armR:-32,swing:9,
  front:a=>{a.path('M-8,-45 L9,-45 L10,-10 Q1,-6 -8,-10Z','#4a78b8',{sh:2});a.ell(1.5,-32,4.4,4.4,gold,{out:false,sw:1.2});for(let i=0;i<8;i++){const t=i*.785;a.line([[1.5+5.6*Math.cos(t),-32+5.6*Math.sin(t)],[1.5+7.6*Math.cos(t),-32+7.6*Math.sin(t)]],{sw:1.4,stroke:gold});}belt()(a);},behind:cape('#4a78b8',15,-8),
  over:(a,F)=>{for(const x of[-14,14])a.ell(x,-45,6.6,5.4,'#dde3ee',{sh:2});},browC:'#c99a3a',browW:2.6,brow:-1,
  hat:(a,F)=>{if(F){a.path('M-18,6 Q-21,-23 1,-23 Q21,-22 19,3 L14,3 Q15,-9 9,-9 L-4,-9 Q-9,-8 -8,10 L-15,12Z','#c3cad8',{sh:3.5});a.line([[1,-22],[5,-9]],{sw:2,stroke:'#8b93a8'});}else a.path('M-18,8 Q-21,-23 0,-23 Q21,-23 18,8 Q0,16 -18,8Z','#c3cad8',{sh:4});a.path('M-3,-22 Q-14,-40 -24,-28 Q-20,-20 -10,-20Z','#4a78b8',{sh:2});}},
 mrak:{ru:'Мрак Безотцовский',base:1,k:.94,skin:'#ecc9ac',body:'#3a3648',sleeve:'#3a3648',legs:'#2c2938',boots:'#25222e',glove:'#25222e',holdR:dagger,holdL:dagger,armR:-28,armL:26,brow:1.4,noblush:1,sad:1,front:a=>{belt('#6b3d20','#9aa0b4')(a);a.line([[-11,-43],[11,-24]],{sw:4});a.line([[-11,-43],[11,-24]],{sw:2.2,stroke:'#6b3d20'});},behind:cape('#4b4560',15,-5),
  hair:(a,F)=>{if(F)a.path('M-14,-2 Q-13,-17 4,-16 Q18,-16 17,-6 L13,-3 L11,-8 L7,3 L2,-7 L-4,0 L-7,-6Z','#1f1c28',{sh:2});},
  hat:(a,F)=>{if(F)a.path('M-19,14 Q-24,-14 -6,-24 Q6,-29 12,-21 Q21,-15 19,-3 Q14,-15 2,-14 Q-11,-12 -11,2 Q-10,12 -4,17 Q-13,20 -19,14Z','#4b4560',{sh:3});else a.path('M-19,14 Q-24,-14 -4,-26 Q3,-28 8,-22 Q21,-14 19,12 Q0,20 -19,14Z','#4b4560',{sh:4});}},
 lucien:{ru:'Люсьен Семиструнный',base:1,body:'#8f4f96',sleeve:'#e8c25a',legs:'#5b3d78',boots:'#7a4a2a',cuff:5,browC:'#7a3f1c',armR:-26,armL:20,swing:10,
  front:a=>{a.path('M-3,-46 L8,-46 L7,-16 L-2,-16Z','#fff3d6',{out:false});for(let i=0;i<3;i++)a.ell(2.5,-39+i*8,1.5,1.5,gold,{out:false,sw:.8});belt('#5d3419')(a);},
  beard:a=>{a.path('M4,12.6 L10,12.6 L7,19Z','#9a5424',{});a.path('M1,8 Q4,5.6 7,7.6 Q10,5.6 13.6,8',null,{sw:2.2,stroke:'#9a5424',out:false});},hair:H.long('#b5662e'),
  hat:(a,F)=>{a.path('M-22,-9 Q0,-4 22,-10 Q20,-17 13,-17 Q10,-29 -4,-28 Q-15,-27 -15,-16 Q-22,-15 -22,-9Z','#6b3f8a',{sh:3});a.path('M-12,-17 Q-30,-22 -30,-40 Q-14,-38 -8,-20Z','#f7e4b0',{sh:2});a.line([[-10,-18],[-26,-36]],{sw:1.1});},
  over:(a,F)=>{const L=()=>{a.push(F?'translate(1,-24) rotate(-28)':'translate(0,-30) rotate(-40)');a.poly([[8,-2.4],[30,-2.4],[30,2.4],[8,2.4]],'#7a4a28');a.poly([[29,-4],[36,-5],[36,5],[29,4]],'#5d3419');a.ell(-3,0,14,10.4,'#d9984a',{sh:3});if(F){a.ell(1,0,3.8,3.8,'#4a2a18',{out:false});for(const y of[-1.4,0,1.4])a.line([[-11,y],[30,y]],{sw:.7,stroke:'#fff3d6'});}a.pop();};L();if(F){a.ell(-6,-23,4.2,4.2,SK,{});a.ell(17,-35,4,4,SK,{});}}},
 elmira:{ru:'Эльмира Испепеляющая',base:1,body:'#c2432e',robe:1,sleeve:'#d85a38',boots:'#5d2a24',cuff:6,sw:11,hw:11,browC:'#a83c1c',glasses:'#4a3a5a',armR:-34,swing:8,hairBack:(a,F)=>{if(F)a.path('M-19,20 Q-24,-14 0,-18 L16,-12 Q22,4 17,18 Q12,20 11,10 L-8,12 Q-10,24 -19,20Z','#e8762e',{sh:3});},
  front:a=>{a.path('M-3,-45 L7,-45 L10,-3 L-5,-3Z','#f0a83c',{out:false});a.path('M-12,-24 Q0,-19 12,-24 L12,-20 Q0,-15 -12,-20Z','#5d2a24',{out:false});},hair:(a,F)=>F?a.path('M-17,6 Q-19,-17 2,-18 Q18,-17 17,-4 Q10,-10 3,-9 Q-8,-9 -10,2 Q-11,8 -13,12Z','#e8762e',{sh:2}):a.path('M-18,24 Q-22,-20 0,-20 Q22,-20 18,24 Q0,30 -18,24Z','#e8762e',{sh:4}),
  hat:(a,F)=>{a.path('M-25,-8 Q-2,0 25,-10 Q24,-15 14,-16 Q10,-34 -8,-50 Q-10,-46 -6,-40 Q-14,-28 -15,-14 Q-25,-13 -25,-8Z','#8a2e3a',{sh:3.5});a.path('M-15,-16 Q0,-10 14,-17 L13,-22 Q0,-16 -14,-21Z',gold,{out:false});},
  holdR:up(a=>{a.poly([[-2,26],[2,26],[2,-42],[-2,-42]],wood);a.glow(0,-52,24,'#ff9a3a',.7);flame(a,0,-42,1.1);})},
 gustav:{ru:'Густав, квантовый огр',k:1.55,kx:1.75,bigFace:1,sr:21,skin:'#93b06a',body:'#93b06a',sleeve:'#93b06a',glove:'#93b06a',legs:'#7a5a40',boots:'#7f9a5a',belly:7,sw:16,hw:14,hy:-57,al:24,cuff:5.5,armR:-34,armL:18,swing:9,browC:'#4a5a30',browW:3,brow:-1.8,sad:1,noblush:1,
  front:a=>{a.path('M-15,-46 Q-8,-34 -9,-14 L-15,-15 Q-22,-32 -15,-46Z','#8a6040',{sh:2});a.path('M15,-46 Q11,-34 12,-14 L15,-15 Q22,-32 15,-46Z','#8a6040',{sh:2});a.path('M-15,-19 Q0,-13 15,-19 L13,-7 L5,-10 L0,-5 L-6,-9 L-13,-7Z','#a8794a',{sh:2});a.ell(2,-25,1.6,1.6,'#5a7040',{out:false,ink:false});},back:a=>{a.path('M-15,-46 Q0,-50 15,-46 Q22,-30 15,-15 Q0,-10 -15,-15 Q-22,-30 -15,-46Z','#8a6040',{sh:4});a.path('M-15,-19 Q0,-13 15,-19 L13,-7 L0,-6 L-13,-7Z','#a8794a',{sh:2});},
  beard:a=>{a.path('M-1,11 Q-3,4 1,3 L4,11Z','#fff3d6',{out:false,sw:1.2});a.path('M10,11 Q12,3 15,4 L14,11Z','#fff3d6',{out:false,sw:1.2});},hair:(a,F)=>{a.path('M-3,-16 L-6,-25 L0,-20 L3,-27 L6,-20 L11,-23 L8,-15Z','#4a5a30',{});if(F)a.path('M-14,0 L-24,-6 L-16,7Z','#93b06a',{});},
  holdR:up(a=>{a.path('M-2.6,8 L2.6,8 L6,-30 Q0,-38 -6,-30Z',wood,{sh:3});for(const[x,y]of[[-3,-26],[3,-20],[-1,-14]])a.ell(x,y,1.5,1.5,'#d9dde6',{out:false,sw:.8});})},
 baker:{ru:'Пекарь Безотцовский',body:'#fff3e0',legs:'#8a7a90',belly:8,hw:14,sw:13,browC:'#8a7a70',front:apron('#f7dcc0'),back:apronB('#f7dcc0'),hair:H.short('#9a8a80'),beard:a=>a.path('M-1,8 Q3,3 7,6.4 Q11,3 15,8 Q11,11 7,9 Q3,11 -1,8Z','#9a8a80',{out:false,sw:1.2}),nomouth:1,hat:a=>{a.path('M-14,-14 L-15,-24 Q-24,-28 -17,-36 Q-10,-44 0,-39 Q12,-45 17,-35 Q23,-27 14,-23 L14,-13 Q0,-9 -14,-14Z','#fffaf0',{sh:3.5});},holdL:over(up(a=>{a.path('M-4,6 L-8,-18 Q0,-24 8,-18 L4,6Z',wood,{sh:2});}))},
 marta:{ru:'Марта',body:'#d8705a',robe:1,sleeve:'#fff3e0',boots:'#5d3419',sw:11.5,hw:13,browC:'#6b4426',k:.95,front:apron('#fff8ea'),back:apronB('#fff8ea'),hair:H.short('#7a4a2a'),armR:-52,armL:46,swing:4,hat:(a,F)=>{a.path(F?'M-19,6 Q-22,-22 1,-23 Q20,-22 18,-9 Q8,-15 -4,-11 Q-12,-7 -12,8Z':'M-18,8 Q-21,-23 0,-23 Q21,-23 18,8 L0,17Z','#5a8fae',{sh:3});for(const[x,y]of F?[[-13,-8],[-5,-17],[7,-18]]:[[-8,-10],[7,-12],[0,0]])a.ell(x,y,1.6,1.6,'#fff3d6',{ink:false,out:false});},
  over:(a,F)=>{if(F){a.ell(1,-28,15,5,'#e8dcc4',{});a.path('M-11,-30 Q-11,-40 1,-40 Q13,-40 13,-30 Q1,-25 -11,-30Z','#dca050',{sh:3});a.line([[-3,-37],[-1,-33]],{sw:1.4});a.line([[3,-37],[5,-33]],{sw:1.4});}}},
 aglaya:{ru:'Летописица Аглая',k:.9,body:'#5a6f9a',robe:1,boots:'#3a3040',sw:11,hw:12,browC:'#b8b4b8',glasses:gold,hair:H.bun('#d8d4d4'),front:a=>{a.path('M-13,-46 Q1,-36 14,-46 L15,-32 Q1,-24 -14,-32Z','#a07fb0',{sh:2});},back:a=>a.path('M-13,-47 Q0,-51 13,-47 L17,-30 Q0,-16 -17,-30Z','#a07fb0',{sh:3}),armL:30,armR:-30,swing:4,over:(a,F)=>{if(F){a.path('M-17,-34 L18,-34 L18,-12 L-17,-12Z','#7a3f35',{sh:3});a.path('M-15,-37 L16,-37 L18,-33 L-17,-33Z',paper,{});a.text('400',.5,-19,11,gold);a.ell(-17,-22,4,4,SK,{});a.ell(18,-22,4,4,SK,{});}}},
 vesy:{ru:'Весы Полцены',body:'#4a8a86',sleeve:'#4a8a86',belly:5,legs:'#6a4a7a',boots:'#8a4a2a',hw:12.5,browC:'#3b2317',front:a=>{a.path('M-2,-46 L7,-46 L8,-14 L-2,-14Z',gold,{out:false});belt('#7a3f35')(a);a.path('M-11,-18 Q-17,-10 -10,-6 Q-3,-8 -6,-18Z','#c98a4b',{sh:2});},nomouth:1,beard:a=>a.path('M7,7 Q0,3 -6,9 Q-10,8 -11,4 Q-9,14 -2,13 Q4,12 7,9 Q11,12 16,12 Q22,11 21,3 Q19,8 15,8 Q11,4 7,7Z','#3b2317',{out:false,sw:1}),hair:H.short('#3b2317'),
  hat:a=>{a.path('M-17,-10 Q0,-5 18,-11 L15,-21 Q0,-26 -14,-20Z','#7a3f86',{sh:3});a.poly([[-1.6,-22],[1.6,-22],[1.6,-40],[-1.6,-40]],gold);a.line([[-21,-35],[21,-39]],{sw:5});a.line([[-21,-35],[21,-39]],{sw:2.6,stroke:gold});for(const[x,y]of[[-21,-35],[21,-39]]){a.line([[x,y],[x-5,y+11]],{sw:1.3});a.line([[x,y],[x+5,y+11]],{sw:1.3});a.path(`M${x-7},${y+11} Q${x},${y+19} ${x+7},${y+11}Z`,gold,{sh:2});}}},
 guido:{ru:'Стражник Гвидо',body:'#b5533c',sleeve:'#8f97aa',legs:'#5a4636',glove:'#7a5a40',armR:-30,armL:12,swing:8,browC:'#5a3820',front:a=>{a.path('M-12,-46 Q0,-51 12,-46 L10,-26 Q0,-22 -10,-26Z','#a9b0c2',{sh:3});belt()(a);},back:a=>a.path('M-12,-46 Q0,-51 12,-46 L10,-26 Q0,-22 -10,-26Z','#a9b0c2',{sh:3}),hair:H.short('#5a3820'),hat:a=>{a.path('M-22,-7 Q0,0 22,-8 Q20,-13 15,-14 Q13,-28 0,-28 Q-13,-28 -15,-13 Q-21,-12 -22,-7Z','#a9b0c2',{sh:4});},holdR:up(a=>{a.poly([[-2,34],[2,34],[2,-52],[-2,-52]],wood);a.poly([[-5,-50],[0,-67],[5,-50],[0,-46]],'#dfe4ee',{sh:2});})},
 morghrazul:{ru:'Мор’Гха’Ра’Зул, Властелин Апострофов',k:1.25,skin:'#8f6fae',body:'#33294a',robe:1,sleeve:'#4a3a68',boots:'#1f1a2c',sw:15,hw:14,behind:cape('#8a2e4a',21,-3),armR:-40,armL:18,swing:6,
  front:a=>{a.path('M-14,-46 Q0,-51 15,-46 L12,-26 L0,-20 L-11,-26Z','#5a4a80',{sh:3});a.poly([[1,-41],[5,-36],[1,-31],[-3,-36]],'#ff5a6a',{out:false,sw:1.2});},over:a=>{for(const s of[-1,1])a.poly([[s*9,-49],[s*25,-57],[s*20,-41],[s*12,-40]],'#5a4a80',{sh:2});},
  head:(a,F)=>{a.path('M-14,-10 Q-34,-14 -30,-36 Q-20,-24 -7,-19Z','#efe2c4',{sh:2});a.path('M15,-10 Q34,-14 31,-36 Q22,-24 9,-19Z','#efe2c4',{sh:2});a.path('M-17,12 Q-20,-21 1,-23 Q20,-21 18,12 L9,18 L1,14 L-8,18Z','#4a3a68',{sh:4});if(F){a.path('M-7,-4 L16,-4 L14,8 L10,10 L-4,10 L-7,7Z','#1a1424',{out:false});a.ell(1,1,2.6,2.4,'#ff6a5a',{ink:false,out:false});a.ell(11,1,2.6,2.4,'#ff6a5a',{ink:false,out:false});a.line([[4,-22],[5,-5]],{sw:2.4});}},
  holdR:over(up(a=>{a.path('M-6,6 Q-10,-10 -5,-15 Q3,-19 6,-12 L6,-6 Q13,-10 12,-3 Q9,4 5,6Z','#d8705a',{sh:2});for(const y of[-9,-3])a.line([[-6,y],[5,y]],{sw:1.4,stroke:'#fff3d6'});}))},
 snoskin:{ru:'Параграф Сноскин',k:1.22,kx:1.03,skin:'#e4d2bc',body:'#5f6672',robe:1,sleeve:'#5f6672',boots:'#25222e',sw:10,hw:8,browC:'#4a4a52',brow:-1,sad:1,noblush:1,glasses:'#3b2317',cuff:5.5,armR:-24,armL:20,swing:9,
  shadow:(a)=>{for(let i=0;i<5;i++){a.path(`M${-34+i*3},${-3+i*4} L${20-i*4+(i%2)*6},${-3+i*4}`,null,{sw:1.6,stroke:'#6b625c',out:false,under:false});}a.text('*',-38,4,16,red);},
  front:a=>{a.path('M-5,-46 L7,-46 L1,-32Z','#fff8ea',{out:false});a.path('M-1,-44 L3,-44 L5,-24 L1,-20 L-2,-24Z',red,{out:false});for(let i=0;i<3;i++)a.ell(-4,-24+i*7,1.1,1.1,gold,{ink:false,out:false});},hair:(a,F)=>F?a.path('M-17,4 Q-19,-19 2,-20 Q18,-19 17,-7 Q4,-16 -10,-6 L-11,4Z','#3f3f48',{sh:2}):H.short('#3f3f48')(a,F),hat:a=>{a.path('M-15,-15 Q0,-10 16,-16 L14,-32 Q0,-36 -13,-31Z','#3b3f4a',{sh:3});a.path('M-15,-17 Q0,-12 15.6,-18 L15,-22 Q0,-16 -14.4,-21Z',red,{out:false,sw:1});},
  holdR:a=>{for(const[x,r]of[[-3,12],[3,-10]]){a.push(`rotate(${r})`);a.path(`M${x-2.5},-3 L${x+2.5},-3 L${x+3.5},14 L${x-1},18 L${x-2.5},13Z`,'#fff8ea',{});a.line([[x-1,3],[x+2,3]],{sw:.8});a.line([[x-1,7],[x+2,7]],{sw:.8});a.pop();}},holdL:over(up(a=>{a.path('M-1,4 Q-10,-16 -2,-30 Q6,-16 1,4Z','#fff8e4',{sh:2});a.line([[0,8],[-2,-24]],{sw:1.2});}))},
 widow:{ru:'Вдова мельника',k:.97,body:'#4a3f56',robe:1,sleeve:'#4a3f56',boots:'#25222e',sw:10.5,hw:12,hair:H.bun('#7a4030'),browC:'#7a4030',front:a=>{a.path('M-8,-46 Q1,-38 10,-46 L8,-40 Q1,-33 -6,-40Z','#fff8ea',{out:false});a.ell(1,-37,2.4,2.8,'#58b0a8',{out:false,sw:1});},hat:(a,F)=>{a.path(F?'M-19,16 Q-24,-22 0,-25 Q14,-25 17,-14 Q2,-17 -8,-9 Q-12,2 -12,18Z':'M-18,20 Q-22,-24 0,-25 Q22,-24 18,20 Q0,26 -18,20Z','#332b3e',{sh:3});}},
 smith:{ru:'Кузнец',k:1.05,skin:'#c98a62',body:'#7a5a50',bare:1,sleeve:'#7a5a50',legs:'#4a4048',sw:16,hw:12,al:21,browC:'#2a1d18',hair:H.bald('#2a1d18'),front:apron('#8a5a34'),back:apronB('#8a5a34'),nomouth:1,beard:a=>a.path('M-12,4 Q-4,9 1,7 Q7,4 14,7 Q18,8 15,15 Q7,25 -3,19 Q-12,14 -12,4Z','#2a1d18',{sh:2}),holdR:up(a=>{a.poly([[-2,9],[2,9],[2,-18],[-2,-18]],wood);a.poly([[-10,-28],[10,-28],[10,-16],[-10,-16]],'#8b93a8',{sh:2});})},
 skeleton:{ru:'Скелет',skin:'#efe6d0',body:'#efe6d0',legs:'#e4d9c0',boots:'#e4d9c0',sleeve:'#efe6d0',cuff:2.6,sw:9,hw:6,holdR:up(a=>{a.poly([[-2.2,-5],[2.2,-5],[2,-34],[-2,-37]],'#b08a70',{sh:1});a.poly([[-7,-7],[7,-7],[7,-4],[-7,-4]],'#6a6474');}),armR:-26,front:a=>{for(let i=0;i<4;i++)a.path(`M${-7+i*.5},${-41+i*6} Q0,${-37+i*6} ${8-i*.5},${-41+i*6}`,null,{sw:2.6,out:false});a.line([[0,-46],[0,-15]],{sw:1.4});},back:a=>{for(let i=0;i<5;i++)a.ell(0,-43+i*6,2.6,2,'#d8ccb0',{out:false,sw:1});},
  head:(a,F,p)=>{a.path('M-15,-2 Q-16,-18 1,-18 Q18,-18 17,-1 Q17,7 12,9 L12,15 Q4,18 -3,15 L-4,9 Q-14,8 -15,-2Z','#efe6d0',{sh:3});if(F){a.ell(1.5,0,4.2,4.8,INK,{ink:false,out:false});a.ell(11.6,0,3.6,4.8,INK,{ink:false,out:false});a.ell(2.4,0,1.2,1.3,'#7fdcff',{ink:false,out:false});a.ell(11.8,0,1.2,1.3,'#7fdcff',{ink:false,out:false});a.poly([[6,5],[8.4,5],[7.2,8]],INK,{ink:false,out:false});for(let i=0;i<4;i++)a.line([[i*3.6-1,10],[i*3.6-1,15]],{sw:1.2});}}},
 gravedigger:{ru:'Могильщик',skin:'#d8c4ae',body:'#5a5c50',legs:'#46463e',browC:'#5a5a5a',brow:-1,sad:1,noblush:1,hair:H.long('#8a8a86'),front:belt('#3b2f28','#8b93a8'),hat:a=>a.path('M-23,-9 Q0,-2 23,-10 L15,-16 L13,-31 Q0,-35 -12,-30 L-14,-15Z','#3f4038',{sh:3}),holdR:up(a=>{a.poly([[-2,28],[2,28],[2,-28],[-2,-28]],wood);a.path('M-7,-28 L7,-28 L7,-42 Q0,-52 -7,-42Z','#a9b0c2',{sh:2});}),armR:-30,swing:8},
 barber:{ru:'Цирюльник',body:'#fff8ea',legs:'#3f5a7a',browC:'#1f1c28',hair:(a,F)=>{H.short('#1f1c28')(a,F);a.path('M-12,-18 Q-10,-34 8,-32 Q22,-28 14,-19 Q6,-24 -2,-17Z','#1f1c28',{sh:3});},front:a=>{for(let i=0;i<4;i++)a.line([[-8+i*6,-46],[-8+i*6,-14]],{sw:2.4,stroke:i%2?'#5a8fae':red});belt('#3b2317')(a);},beard:a=>a.path('M7,7 Q1,4 -5,8 Q-8,6 -7,3 M7,7 Q12,4 18,8 Q21,6 20,3',null,{sw:2.2,out:false}),holdR:up(a=>{a.line([[-3,-4],[5,-26]],{sw:5});a.line([[3,-4],[-5,-26]],{sw:5});a.line([[-3,-4],[5,-26]],{sw:2.6,stroke:'#dfe4ee'});a.line([[3,-4],[-5,-26]],{sw:2.6,stroke:'#dfe4ee'});}),armR:-34},
 newbie:{ru:'Новичок первого уровня',k:.86,body:'#7fa06a',legs:'#6b5140',browC:'#a8703a',brow:1,hair:H.short('#d8a04a'),front:belt(),hat:a=>{a.path('M-20,-1 Q-23,-27 1,-28 Q23,-26 20,-3 Q0,-8 -20,-1Z','#8a8290',{sh:4});a.path('M-18,-14 Q-30,-22 -26,-32 Q-16,-28 -12,-22Z','#efe2c4',{});a.path('M18,-15 Q30,-22 27,-32 Q17,-28 13,-22Z','#efe2c4',{});},holdR:up(a=>{a.poly([[-2.4,-5],[2.4,-5],[2,-34],[-2,-34]],'#c98a4b');a.poly([[-7,-7],[7,-7],[7,-4],[-7,-4]],wood);}),armR:-28},
 guest_hero:{ru:'Приезжий герой',base:1,body:'#a8553f',sleeve:'#8b93a8',legs:'#5a4a40',sw:13,browC:'#8a5a2a',brow:-1,hair:H.long('#c98a3a'),front:a=>{a.line([[-11,-45],[11,-22]],{sw:5});a.line([[-11,-45],[11,-22]],{sw:3,stroke:'#5d3419'});belt()(a);},behind:cape('#5a7f5a',14,-10)}
};
const dw=(b,h,c)=>({ru:'Гном',k:.8,kx:.98,body:c,sleeve:c,legs:'#4f4350',belly:4,sw:14,hw:13,browC:b,browW:3,nomouth:1,hair:H.short(b),beard:a=>a.path('M-13,3 Q-5,9 1,7 Q7,3 14,7 Q19,8 17,16 Q13,34 4,36 Q-10,34 -13,18Z',b,{sh:3}),front:belt('#5d3419'),hat:a=>a.path('M-17,-9 Q0,-4 18,-10 Q13,-30 2,-38 Q-14,-30 -17,-9Z',h,{sh:3.5})});
chars.dwarf_red=dw('#c2502c','#4f7a5c','#7a5a3a');chars.dwarf_gray=dw('#b8b4b0','#8a3f4a','#5a6a86');chars.dwarf_black=dw('#3a2d2a','#c99a3a','#86604a');
delete chars.bob_mug;
chars.bob_mug={...chars.bob,ru:'Боб с кружкой',armR:-62,swing:6,holdR:over(up(a=>{a.push('scale(1.05)');a.path('M5,-9Q12,-9 11,-4Q10,-1 5,-2',null,{sw:2.6,out:false});a.path('M-6,-12L-5.4,0Q0,3 5.4,0L6,-12Z','#c98a4b',{sh:2});a.path('M-7,-11Q-8,-16 -3,-15Q0,-19 3,-15Q8,-16 7,-11Q4,-8 1,-10Q-4,-8 -7,-11Z','#fff8e4');a.pop();}))};
chars.bob_torch={...chars.bob,ru:'Боб с факелом',armR:-70,swing:6,holdR:up(a=>{a.poly([[-2.4,8],[2.4,8],[3,-20],[-3,-20]],wood);a.glow(0,-30,34,'#ff9a3a',.6);flame(a,0,-19,1.1);})};
chars.bob_sack={...chars.bob,ru:'Боб с дорожным мешком',front:a=>{belt()(a);a.line([[-11,-45],[10,-24]],{sw:4.4});a.line([[-11,-45],[10,-24]],{sw:2.6,stroke:'#8a5230'});},back:null,behind:(a,F)=>{const x=F?-12:-2;a.path(`M${x-13},-44 Q${x-21},-24 ${x-9},-16 Q${x+4},-10 ${x+13},-18 Q${x+18},-34 ${x+9},-45Z`,'#a8794a',{sh:4});a.poly([[x-7,-34],[x+2,-35],[x+3,-26],[x-6,-25]],red,{out:false,sw:1.1});a.path(`M${x-13},-46 Q${x},-52 ${x+11},-47 L${x+11},-41 Q${x},-46 ${x-13},-40Z`,'#6f8f5c',{sh:1.5});}};
chars.bob_leveled={...chars.bob_sack,ru:'Боб, подписавший лист (с подставкой)',base:1};
chars.aldebrand_no_helm={...chars.aldebrand,ru:'Альдебранд без шлема',hat:null,hair:H.short('#e0b04a')};

module.exports=def=>{
const FR=[192,192,96,150],BIG=[256,256,128,204];
const W=[0,1,0,-1];
const frames=[['idle_0',{s:0}],['idle_1',{s:0,dy:1.2}],['walk_0',{s:1,dy:1}],['walk_1',{s:0,lift:1,dy:-1.5}],['walk_2',{s:-1,dy:1}],['walk_3',{s:0,lift:-1,dy:-1.5}],['sit',{s:0,sit:1}],['blink',{s:0,blink:1}]];
const four=(name,ru,big,draw)=>{for(const[dir,front,flip]of[['se',1,0],['sw',1,1],['ne',0,0],['nw',0,1]])for(const[fn,p]of frames)
  def(`char_${name}__${dir}__${fn}`,'chars/'+name,a=>{a.outline=2.6;if(flip){a.flip=true;a.push('scale(-1,1)');}draw(a,{...p,dir:front?'front':'back'},fn);},{frame:big?BIG:FR,char:name,ru,dir,fr:fn});};
for(const[n,o]of Object.entries(chars))four(n,o.ru,n==='gustav'||n==='morghrazul',(a,p)=>{a.outline=2.6/(o.k||1);rig(a,o,p);});
// Табурет
four('stool_mimic','Табурет, мимик',0,(a,p,fn)=>{const F=p.dir==='front';a.shadow(18,9);const s=p.s,y=p.dy||0,sit=p.sit;for(const[i,x,yy]of[[0,-11,-3],[1,11,-3],[2,-7,5],[3,8,5]]){const d=(i%3===0?s:-s)*5,l=p.lift&&(i%3===0)===(p.lift>0)?-3:0;if(sit)a.poly([[x-3,yy-6],[x+3,yy-6],[x+7*Math.sign(x)+2,yy],[x+7*Math.sign(x)-3,yy]],'#8a5230');else a.poly([[x+d-2.4,yy+l],[x+d+2.4,yy+l],[x*.7+3,-18],[x*.7-3,-18]],'#8a5230');}
  const b=y+(sit?8:0);a.path(`M-17,${-24+b} L-16,${-16+b} Q0,${-6+b} 16,${-16+b} L17,${-24+b}Z`,'#b0713c',{sh:3});a.ell(0,-24+b,17,8.5,'#c98a4b',{});a.ell(0,-24+b,11,5,null,{sw:1,stroke:'#8a5230',out:false});
  if(F){for(const x of[-2,8]){if(p.blink)a.line([[x-2.5,-14+b],[x+2.5,-14+b]],{sw:1.8});else{a.ell(x,-14.5+b,3,3.2,'#fff8e4',{out:false,sw:1.1});a.ell(x+.8,-14+b,1.3,1.6,INK,{ink:false,out:false});}}a.line([[1,-9.6+b],[6,-9.8+b]],{sw:1.4});}});
// Крысы
const rat=(a,p,o={})=>{const F=p.dir==='front',b=p.dy||0;a.shadow(17,8);const s=p.s*4;a.path(F?'M-10,-8 Q-28,-4 -27,-18 Q-25,-25 -30,-28':'M-8,-6 Q-26,2 -28,-10 Q-27,-18 -32,-20',null,{sw:5,out:false});a.path(F?'M-10,-8 Q-28,-4 -27,-18 Q-25,-25 -30,-28':'M-8,-6 Q-26,2 -28,-10 Q-27,-18 -32,-20',null,{sw:2.6,stroke:'#e0a0a0',out:false});
  for(const[x,d]of[[-5,s],[6,-s]])a.ell(x+d,1+(p.lift?-2:0),5,3,'#e0a0a0',{});a.path(`M-11,${-2+b} Q-15,${-22+b} -2,${-30+b} Q12,${-26+b} 12,${-2+b} Q0,${4+b} -11,${-2+b}Z`,'#8b8494',{sh:3.5});if(F)a.ell(3,-9+b,6.5,8,'#cfc6cf',{out:false,ink:false});if(o.vest)a.path(`M-12,${-20+b} Q0,${-14+b} 12,${-20+b} L13,${-7+b} Q0,${-1+b} -13,${-7+b}Z`,'#e88a2e',{sh:2});
  for(const x of[-9,9])a.ell(x+(F?0:0),-41+b,6,6.4,'#8b8494',{});for(const x of[-9,9])if(F)a.ell(x,-40.6+b,3.4,3.8,'#e0a0a0',{out:false,ink:false});
  if(F){a.path(`M-12,${-32+b} Q-10,${-44+b} 2,${-43+b} Q14,${-42+b} 20,${-27+b} Q16,${-20+b} 4,${-21+b} Q-10,${-21+b} -12,${-32+b}Z`,'#8b8494',{sh:3});a.ell(19,-27+b,2.6,2.3,'#e07a8a',{out:false});for(const x of[3,11])p.blink?a.line([[x-2,-33+b],[x+2,-33+b]],{sw:1.6}):a.ell(x,-33+b,1.8,2.4,INK,{ink:false,out:false});a.poly([[13,-22+b],[16.4,-23+b],[16,-18.6+b],[13.6,-18.6+b]],'#fff8e4',{out:false,sw:1});for(const d of[-2,1])a.line([[12,-26+b],[2,-25+d*1.4+b]],{sw:.9});}
  else a.path(`M-13,${-28+b} Q-12,${-44+b} 0,${-44+b} Q13,${-44+b} 13,${-28+b} Q0,${-20+b} -13,${-28+b}Z`,'#8b8494',{sh:3});
  if(o.helm){a.path(`M-15,${-38+b} Q-12,${-55+b} 2,${-55+b} Q15,${-54+b} 17,${-39+b} Q0,${-33+b} -15,${-38+b}Z`,gold,{sh:3});a.line([[1,-55+b],[2,-37+b]],{sw:1.6,stroke:'#b5831f'});}
  if(o.sign&&F){a.poly([[-15,0],[-11.6,0],[-11.6,-58],[-15,-58]],wood);a.poly([[-31,-78+b],[4,-78+b],[4,-56+b],[-31,-56+b]],'#fff8e4',{});a.line([[-26,-73+b],[-1,-61+b]],{sw:3,stroke:red});a.line([[-1,-73+b],[-26,-61+b]],{sw:3,stroke:red});a.ell(-13.5,-67+b,7,4.6,'#8b8494',{out:false,sw:1.1});a.ell(-13,-27+b,3.4,3.2,'#e0a0a0',{});}};
four('zubchik','Зубчик, председатель профсоюза',0,(a,p)=>rat(a,p,{helm:1,vest:1,sign:1}));four('rat','Подвальная крыса',0,(a,p)=>rat(a,p));
// Лист персонажа, ходит как бездомный пёс
four('character_sheet','Лист персонажа',0,(a,p)=>{const F=p.dir==='front',b=p.dy||0;a.shadow(18,8);const s=p.s*4;for(const[x,y,d]of[[-12,-2,s],[-7,4,-s],[8,-2,-s],[13,4,s]])a.poly([[x+d-2.5,y],[x+d+3,y],[x+1.8,-12],[x-1.8,-12]],'#f3e4bc');a.path(`M-19,${-16+b} Q-24,${-26+b} -27,${-26+b}`,null,{sw:6,out:false});a.path(`M-19,${-16+b} Q-24,${-26+b} -27,${-26+b}`,null,{sw:3,stroke:'#f3e4bc',out:false});
  a.poly([[-19,-22+b],[12,-22+b],[14,-8+b],[-19,-8+b]],'#f3e4bc',{sh:2});a.poly([[-1,-44+b],[22,-40+b],[21,-12+b],[-1,-12+b]],paper,{sh:2});a.poly([[-1,-44+b],[-6,-34+b],[-1,-32+b]],'#e4d2a4');if(F){a.poly([[2,-40+b],[18,-37.4+b],[18,-34+b],[2,-36+b]],null,{out:false,sw:1});if(p.blink){a.line([[5,-28+b],[9,-28+b]],{sw:1.6});a.line([[13,-27+b],[17,-27+b]],{sw:1.6});}else{a.ell(7,-28+b,1.9,2.6,INK,{ink:false,out:false});a.ell(15,-27+b,1.9,2.6,INK,{ink:false,out:false});}a.path(`M8,${-20+b} Q11,${-17+b} 15,${-20+b}`,null,{sw:1.5,out:false});a.path(`M10,${-18.6+b} L10,${-14+b} Q12,${-12+b} 13,${-14.4+b} L13,${-18.6+b}`,'#e88a8a',{out:false,sw:1});}else for(let i=0;i<4;i++)a.line([[3,-37+i*6+b],[17,-35+i*6+b]],{sw:1});});
// Полсобаки
const dog=(half)=>(a,p)=>{const F=p.dir==='front',b=p.dy||0,s=p.s*5,wag=p.s||(p.dy?1:0);a.shadow(half?14:26,half?7:11,half==='front'?10:half==='back'?-10:0);const c='#d9964a';
  const back=()=>{a.path(`M-24,${-24+b} Q-36,${-34+b-wag*3} -33,${-42+b}`,null,{sw:8,out:false});a.path(`M-24,${-24+b} Q-36,${-34+b-wag*3} -33,${-42+b}`,null,{sw:4.6,stroke:c,out:false});for(const[x,d]of[[-19,s],[-13,-s]])a.path(`M${x-3},-12 L${x+3},-12 L${x+d+3},2 L${x+d-3},2Z`,c,{});a.path(`M0,${-30+b} L-18,${-30+b} Q-29,${-27+b} -27,${-16+b} Q-25,${-8+b} -14,${-9+b} L0,${-9+b}Z`,c,{sh:3});};
  const fr=()=>{for(const[x,d]of[[12,-s],[18,s]])a.path(`M${x-3},-12 L${x+3},-12 L${x+d+3},2 L${x+d-3},2Z`,c,{});a.path(`M0,${-30+b} L16,${-31+b} Q26,${-27+b} 24,${-15+b} Q22,${-8+b} 14,${-9+b} L0,${-9+b}Z`,c,{sh:3});a.path(`M10,${-34+b} Q10,${-52+b} 24,${-52+b} Q35,${-51+b} 36,${-41+b} Q45,${-40+b} 43,${-33+b} Q36,${-27+b} 24,${-28+b} Q12,${-27+b} 10,${-34+b}Z`,F?c:c,{sh:3});a.path(`M12,${-50+b} Q3,${-46+b} 6,${-32+b} Q13,${-33+b} 17,${-46+b}Z`,'#8a5230',{sh:2});if(F){a.ell(28,-42+b,1.9,2.6,INK,{ink:false,out:false});a.ell(42,-38+b,2.8,2.4,INK,{});a.path(`M32,${-31+b} L33,${-24+b} Q36,${-21+b} 38,${-25+b} L38,${-31+b}Z`,'#e88a8a',{out:false,sw:1});a.line([[13,-27+b],[24,-26+b]],{sw:3.4,stroke:red});}};
  if(half!=='front')back();if(half!=='back')fr();
  if(half){const x=0;a.ell(x,-19.5+b,3.4,10.6,'#fbf7ec',{sw:1.4,stroke:'#77716b'});for(const y of[-25,-19.5,-14])a.line([[x-3,y+b],[x+3,y+b]],{sw:.8,stroke:'#b9b4aa'});a.line([[x,-29+b],[x,-10+b]],{sw:.8,stroke:'#b9b4aa'});}};
four('dog_front_half','Полсобаки, передняя половина',0,dog('front'));four('dog_back_half','Полсобаки, задняя половина',0,dog('back'));four('dog','Собака целиком',0,dog(null));
// Отлучка: застывшие герои, блеск пластика
const fz=(n,o,p)=>{for(const[sfx,modes]of[['frozen',['plastic']],['pose',['color']]])def(`char_${n}_${sfx}`,'frozen',a=>{a.outline=2.6;rig(a,o,{s:0,dir:'front',...p});},{frame:FR,modes});};
fz('mrak',{...chars.mrak,holdL:null,holdR:dagger},{armR:58,rFront:1,mouth:'open'});
fz('lucien',chars.lucien,{armL:100,mouth:'open'});
fz('elmira',{...chars.elmira,holdL:over(up(a=>{a.path('M-2.2,-2 L-2,-13 Q0,-16 2,-13 L2.2,-2Z',SK,{});}))},{armL:114,mouth:'open'});
fz('aldebrand',{...chars.aldebrand_no_helm,holdL:null,holdR:null},{armR:-84,mouth:'open'});
for(const n of['mrak','lucien','elmira','aldebrand'])def(`char_${n}_frozen_sit`,'frozen',a=>{a.outline=2.6;rig(a,chars[n],{s:0,dir:'front',sit:1});},{frame:FR,modes:['plastic']});
// Порванный скелет, драка
};
module.exports.names=Object.fromEntries(Object.entries(chars).map(([k,v])=>[k,v.ru]));
