"""Собирает PNG из raw/ в атласы и ресурсы Godot 4 (TileSet, сцены предметов, SpriteFrames)."""
import json,os,re,shutil,sys
from collections import OrderedDict,defaultdict
from PIL import Image
RAW,OUT=sys.argv[1],sys.argv[2]
jobs=json.load(open(f'{RAW}/jobs.json'));TW,TH=64,32
A=f'{OUT}/assets';shutil.rmtree(A,ignore_errors=True)
def mk(p):os.makedirs(os.path.dirname(p),exist_ok=True);return p
def w(p,t):open(mk(p),'w',encoding='utf-8').write(t)
def img(f):return Image.open(f'{RAW}/{f}.png').convert('RGBA')
STAGES=['color','faded','pencil'];SFX={'color':'','faded':'__faded','pencil':'__pencil'}
manifest={'tile_size':[TW,TH],'projection':'screen = ((x-y)*32, (x+y)*16)','tiles':{},'sprites':{},'characters':{}}
by=defaultdict(dict)
for j in jobs:by[j['name']][j['mode']]=j
# ---------- тайлы ----------
sheets=OrderedDict()
def tilesheet(key,names,W,H,ax,ay,cols):
    st=[s for s in STAGES if all(s in by[n] for n in names)]
    for s in st:
        S=Image.new('RGBA',(cols*W,-(-len(names)//cols)*H))
        for i,n in enumerate(names):
            j=by[n][s];im=img(j['file']).crop((j['ox']-ax,j['oy']-ay,j['ox']-ax+W,j['oy']-ay+H))
            full=img(j['file']).getbbox();assert full[0]>=j['ox']-ax and full[1]>=j['oy']-ay and full[2]<=j['ox']-ax+W and full[3]<=j['oy']-ay+H,(n,full)
            S.paste(im,(i%cols*W,i//cols*H))
        S.save(mk(f'{A}/tiles/{key}_{s}.png'))
    sheets[key]=dict(names=names,W=W,H=H,ax=ax,ay=ay,cols=cols,stages=st)
tiles=[j for j in jobs if j['tile'] and j['mode']=='color' or j['cat']=='tiles/walls' and j['mode']=='color']
fl=[j['name'] for j in tiles if j['cat']=='tiles/floors' and 'faded' in by[j['name']]]
wh=[j['name'] for j in tiles if j['cat']=='tiles/floors' and 'faded' not in by[j['name']]]
mkd=[j['name'] for j in tiles if j['cat']=='tiles/markers' and '2x2' not in j['name']]
wl=[j['name'] for j in tiles if j['cat']=='tiles/walls']
tilesheet('floors',fl,64,32,32,16,8);tilesheet('white',wh,64,32,32,16,4);tilesheet('markers',mkd,64,32,32,16,4)
tilesheet('walls',wl,88,136,44,108,10)
ext=[];subs=[];srcs=[];sid=0;names_map={}
for key,s in sheets.items():
    for st in s['stages']:
        t=f't{sid}';ext.append(f'[ext_resource type="Texture2D" path="res://assets/tiles/{key}_{st}.png" id="{t}"]')
        L=[f'[sub_resource type="TileSetAtlasSource" id="src{sid}"]',f'resource_name = "{key}_{st}"',f'texture = ExtResource("{t}")',f'texture_region_size = Vector2i({s["W"]}, {s["H"]})']
        o=(s['ax']-s['W']//2,s['ay']-s['H']//2)
        for i,n in enumerate(s['names']):
            c=f'{i%s["cols"]}:{i//s["cols"]}/0';L.append(f'{c} = 0')
            if o!=(0,0):L.append(f'{c}/texture_origin = Vector2i({o[0]}, {o[1]})')
            if key=='walls':L.append(f'{c}/y_sort_origin = {12 if n.startswith("curb") else -12}')
            L.append(f'{c}/custom_data_0 = "{n}"')
            if st==s['stages'][0]:manifest['tiles'][n]={'sheet':key,'atlas':[i%s['cols'],i//s['cols']],'sources':{}}
            manifest['tiles'][n]['sources'][st]=sid
        subs.append('\n'.join(L));srcs.append(f'sources/{sid} = SubResource("src{sid}")');sid+=1
w(f'{A}/tiles/world_tileset.tres',f'[gd_resource type="TileSet" load_steps={2*sid+1} format=3]\n\n'+'\n'.join(ext)+'\n\n'+'\n\n'.join(subs)+f'\n\n[resource]\ntile_shape = 1\ntile_layout = 5\ntile_size = Vector2i({TW}, {TH})\ncustom_data_layer_0/name = "tile_name"\ncustom_data_layer_0/type = 4\n'+'\n'.join(srcs)+'\n')
manifest['tile_sheets']={k:{x:v[x] for x in('W','H','ax','ay','cols')} for k,v in sheets.items()}
# ---------- предметы: общий кадр для всех стадий, чтобы менять только текстуру ----------
def pack(rects,maxw=1024):
    x=y=h=0;pos={}
    for n,(W,H) in sorted(rects.items(),key=lambda t:(-t[1][1],t[0])):
        if x+W+2>maxw:x=0;y+=h;h=0
        pos[n]=(x+1,y+1);x+=W+2;h=max(h,H+2)
    return pos,(maxw,y+h)
def group(key,sel,scene=True):
    names=[n for n in by if sel(next(iter(by[n].values())))]
    ims,box={},{}
    for n in names:
        b=None
        for m,j in by[n].items():
            im=img(j['file']);ims[n,m]=im;q=im.getbbox();b=q if b is None else(min(b[0],q[0]),min(b[1],q[1]),max(b[2],q[2]),max(b[3],q[3]))
        assert b[0]>0 and b[1]>0 and b[2]<im.width and b[3]<im.height,(n,b,im.size)
        box[n]=b
    pos,size=pack({n:(b[2]-b[0],b[3]-b[1]) for n,b in box.items()})
    used=max(pos[n][0]+box[n][2]-box[n][0] for n in names)+1;size=(used,size[1])
    single=all(len(by[n])==1 for n in names)
    pages=[None] if single else STAGES
    for s in pages:
        S=Image.new('RGBA',size)
        for n in names:
            m=next(iter(by[n])) if single else (s if s in by[n] else 'color')
            S.paste(ims[n,m].crop(box[n]),pos[n])
        S.save(mk(f'{A}/{key}/{key}{"" if single else "_"+s}.png'))
    tex=f'res://assets/{key}/{key}{"" if single else "_color"}.png'
    for n in names:
        j=next(iter(by[n].values()));b=box[n];x,y=pos[n];W,H=b[2]-b[0],b[3]-b[1];ax,ay=j['ox']-b[0],j['oy']-b[1]
        manifest['sprites'][n]={'group':key,'region':[x,y,W,H],'anchor':[ax,ay],'staged':not single}
        if scene:manifest['sprites'][n]['scene']=f'res://assets/{key}/scenes/'+(j['cat'].split('/')[1]+'/' if '/' in j['cat'] else '')+f'{n}.tscn'
        if scene:
            sub=j['cat'].split('/')[1]+'/' if '/' in j['cat'] else ''
            w(f'{A}/{key}/scenes/{sub}{n}.tscn',f'[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Texture2D" path="{tex}" id="1"]\n\n[node name="{n}" type="Sprite2D"]\ntexture = ExtResource("1")\ncentered = false\noffset = Vector2({-ax}, {-ay})\nregion_enabled = true\nregion_rect = Rect2({x}, {y}, {W}, {H})\n')
        if key in('items','ui'):
            w(f'{A}/{key}/icons/{n}.tres',f'[gd_resource type="AtlasTexture" load_steps=2 format=3]\n\n[ext_resource type="Texture2D" path="{tex}" id="1"]\n\n[resource]\natlas = ExtResource("1")\nregion = Rect2({x}, {y}, {W}, {H})\n')
group('props',lambda j:j['cat'].startswith('props/') and j['cat']!='props/buildings')
group('buildings',lambda j:j['cat']=='props/buildings')
group('items',lambda j:j['cat']=='items');group('ui',lambda j:j['cat']=='ui',False)
group('dice',lambda j:j['cat']=='dice' or j['name']=='mark_die_shadow_2x2');group('frozen',lambda j:j['cat']=='frozen')
# кость в полёте
fr=[manifest['sprites'][f'd20_tumble_{i}'] for i in range(8)]
# ---------- персонажи ----------
def frames_tres(path,tex,anims):
    sub=[];an=[];k=0
    for name,rects,fps,loop in anims:
        fs=[]
        for(x,y,W,H,mg) in rects:
            sub.append(f'[sub_resource type="AtlasTexture" id="f{k}"]\natlas = ExtResource("1")\nregion = Rect2({x}, {y}, {W}, {H})'+(f'\nmargin = Rect2({mg[0]}, {mg[1]}, {mg[2]}, {mg[3]})' if mg else ''))
            fs.append(f'{{\n"duration": 1.0,\n"texture": SubResource("f{k}")\n}}');k+=1
        an.append(f'{{\n"frames": [{", ".join(fs)}],\n"loop": {"true" if loop else "false"},\n"name": &"{name}",\n"speed": {fps}\n}}')
    w(path,f'[gd_resource type="SpriteFrames" load_steps={k+2} format=3]\n\n[ext_resource type="Texture2D" path="{tex}" id="1"]\n\n'+'\n\n'.join(sub)+'\n\n[resource]\nanimations = ['+', '.join(an)+']\n')
mw=max(f['region'][2] for f in fr);mh=max(f['region'][3] for f in fr)
frames_tres(f'{A}/dice/d20_tumble_frames.tres','res://assets/dice/dice.png',[('tumble',[(*f['region'],(mw//2-f['anchor'][0],(mh-f['region'][3])//2,mw-f['region'][2],mh-f['region'][3])) for f in fr],16.0,True)])
C=defaultdict(dict);RU={}
for j in jobs:
    if j.get('char'):C[j['char']][j['dir'],j['fr']]=j;RU[j['char']]=j['ru']
DIRS=['se','sw','ne','nw'];FR=['idle_0','idle_1','blink','walk_0','walk_1','walk_2','walk_3','sit']
for c,fs in C.items():
    b=None;ims={k:img(j['file']) for k,j in fs.items()}
    for im in ims.values():
        q=im.getbbox();assert q[0]>0 and q[1]>0 and q[2]<im.width and q[3]<im.height,(c,q);b=q if b is None else(min(b[0],q[0]),min(b[1],q[1]),max(b[2],q[2]),max(b[3],q[3]))
    j=next(iter(fs.values()));half=max(j['ox']-b[0],b[2]-j['ox'])+2;up=j['oy']-b[1]+2;dn=b[3]-j['oy']+2;W,H=2*half,up+dn
    S=Image.new('RGBA',(W*8,H*4))
    for r,d in enumerate(DIRS):
        for k,f in enumerate(FR):S.paste(ims[d,f].crop((j['ox']-half,j['oy']-up,j['ox']+half,j['oy']+dn)),(k*W,r*H))
    S.save(mk(f'{A}/characters/{c}/{c}.png'));manifest['characters'][c]={'name_ru':RU[c],'cell':[W,H],'anchor':[half,up],'rows':DIRS,'columns':FR}
    an=[]
    for r,d in enumerate(DIRS):
        q=lambda *i:[(k*W,r*H,W,H,None) for k in i]
        an+=[(f'idle_{d}',q(0,1,0,1,0,2),2.5,True),(f'walk_{d}',q(3,4,5,6),7.0,True),(f'sit_{d}',q(7),1.0,True)]
    frames_tres(f'{A}/characters/{c}/{c}_frames.tres',f'res://assets/characters/{c}/{c}.png',an)
    w(f'{A}/characters/{c}/{c}.tscn',f'[gd_scene load_steps=2 format=3]\n\n[ext_resource type="SpriteFrames" path="res://assets/characters/{c}/{c}_frames.tres" id="1"]\n\n[node name="{c}" type="AnimatedSprite2D"]\nsprite_frames = ExtResource("1")\nanimation = &"idle_se"\nautoplay = "idle_se"\ncentered = false\noffset = Vector2({-half}, {-up})\n')
P=[tuple(map(int,l.split())) for l in open(f'{RAW}/palette.txt')]
S=Image.new('RGB',(16,-(-len(P)//16)));S.putdata(P+[(0,0,0)]*(S.width*S.height-len(P)));S.save(mk(f'{A}/palette.png'))
w(f'{A}/manifest.json',json.dumps(manifest,ensure_ascii=False,indent=1))
print('tiles',len(manifest['tiles']),'sprites',len(manifest['sprites']),'chars',len(C),'sources',sid)
for r,_,f in os.walk(A):
    for x in f:
        if x.endswith('.png') and '/characters/' not in r:print(x,Image.open(f'{r}/{x}').size,os.path.getsize(f'{r}/{x}')//1024,'KB')
