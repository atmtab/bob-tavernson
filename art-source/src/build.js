const fs=require('fs'),path=require('path'),{execSync}=require('child_process');
const {Art}=require('./engine');
const pwRoot=execSync('npm root -g').toString().trim();const {chromium}=require(require.resolve('playwright',{paths:[pwRoot,process.cwd()]}));
const defs=[];const def=(name,cat,fn,o={})=>defs.push({name,cat,fn,o});
for(const m of['tiles','props','chars'])if(fs.existsSync(__dirname+`/${m}.js`))require(`./${m}`)(def);
const filt=process.argv[2]?new RegExp(process.argv[2]):null,OUT=process.env.OUT||'raw',SC=+(process.env.SCALE||.5);
(async()=>{fs.mkdirSync(OUT,{recursive:true});const jobs=[];
  for(const d of defs){if(filt&&!filt.test(d.name))continue;const modes=d.o.modes||(d.o.ww?['color','faded','pencil']:['color']);
    for(const m of modes){const a=new Art(d.name,m);d.fn(a,m);const[W,H,ox,oy]=d.o.frame||[640,560,320,420];
      jobs.push({file:d.name+(m==='color'?'':'__'+m),svg:a.svg(W,H,ox,oy),W,H,ox,oy,cat:d.cat,tile:!!d.o.tile,fixed:!!d.o.frame,mode:m,name:d.name,line:a.outline>0,char:d.o.char,ru:d.o.ru,dir:d.o.dir,fr:d.o.fr});}}
  const b=await chromium.launch({executablePath:fs.existsSync('/opt/pw-browsers/chromium/chrome-linux64/chrome')?'/opt/pw-browsers/chromium/chrome-linux64/chrome':undefined}).catch(()=>chromium.launch());
  const pages=await Promise.all([0,1,2,3].map(()=>b.newPage()));let i=0;
  await Promise.all(pages.map(async pg=>{while(i<jobs.length){const j=jobs[i++];
    const svg=j.svg;
    const data=await pg.evaluate(async({svg,w,h})=>{const im=new Image();im.src='data:image/svg+xml;charset=utf-8,'+encodeURIComponent(svg);await im.decode();const c=document.createElement('canvas');c.width=w;c.height=h;c.getContext('2d').drawImage(im,0,0,w,h);return c.toDataURL('image/png').slice(22);},{svg,w:j.W*SC,h:j.H*SC});
    fs.writeFileSync(`${OUT}/${j.file}.png`,Buffer.from(data,'base64'));}}));
  await b.close();fs.writeFileSync(`${OUT}/jobs${filt?'_part':''}.json`,JSON.stringify(jobs.map(({svg,...r})=>r)));console.log(jobs.length,'sprites');
})();
