"""Контактные листы для docs/preview."""
import json,sys
from PIL import Image,ImageDraw,ImageFont
G,OUT=sys.argv[1:3];M=json.load(open(f'{G}/assets/manifest.json'));F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',13);BG='#e6dbc6'
def sheet(items,cols,name,pad=16):
    items=[(n,i.resize((i.width*2,i.height*2),Image.NEAREST)) for n,i in items]
    rows=[items[i:i+cols] for i in range(0,len(items),cols)];tl=lambda n:ImageDraw.Draw(Image.new('L',(1,1))).textlength(n,font=F);cw=[int(max([max(r[k][1].width,tl(r[k][0])) for r in rows if k<len(r)]+[90]))+pad for k in range(cols)];hs=[max(i.height for _,i in r)+34 for r in rows]
    S=Image.new('RGB',(sum(cw)+pad,sum(hs)+pad),BG);d=ImageDraw.Draw(S);y=pad
    for r,h in zip(rows,hs):
        x=pad
        for k,(n,i) in enumerate(r):
            S.paste(i,(x+(cw[k]-i.width)//2,y+h-34-i.height),i);w=d.textlength(n,font=F);d.text((x+(cw[k]-w)/2,y+h-28),n,fill='#4a3a30',font=F);x+=cw[k]
        y+=h
    S.save(f'{OUT}/{name}.png')
it=[]
for n,c in M['characters'].items():
    W,H=c['cell'];I=Image.open(f'{G}/assets/characters/{n}/{n}.png').convert('RGBA');it.append(('Боб с листом' if n=='bob_leveled' else c['name_ru'].split(',')[0],I.crop((0,0,W,H)).crop(I.crop((0,0,W,H)).getbbox())))
for n,s in M['sprites'].items():
    if s['group']=='frozen' and n.endswith('frozen'):
        x,y,W,H=s['region'];it.append(('В Отлучке: '+{'mrak':'Мрак','lucien':'Люсьен','elmira':'Эльмира','aldebrand':'Альдебранд'}[n.split('_')[1]],Image.open(f'{G}/assets/frozen/frozen.png').crop((x,y,x+W,y+H))))
sheet(it,7,'characters')
def grp(gs,cols,name,skip=()):
    o=[]
    for n,s in M['sprites'].items():
        if s['group'] in gs and not any(k in n for k in skip):
            x,y,W,H=s['region'];g=s['group'];o.append((n.replace('item_','').replace('ui_',''),Image.open(f'{G}/assets/{g}/{g}{"_color" if s["staged"] else ""}.png').convert('RGBA').crop((x,y,x+W,y+H))))
    o.sort(key=lambda t:t[1].height);sheet(o,cols,name)
grp(['props'],9,'props',('screen_ridge',));grp(['items','ui'],9,'items_ui');grp(['buildings'],5,'buildings');grp(['dice'],7,'dice',('shadow',))
o=[]
for n,t in M['tiles'].items():
    q=M['tile_sheets'][t['sheet']];a,b=t['atlas'];I=Image.open(f'{G}/assets/tiles/{t["sheet"]}_color.png').crop((a*q['W'],b*q['H'],(a+1)*q['W'],(b+1)*q['H']));o.append((n,I.crop(I.getbbox())))
sheet(o,9,'tiles')
