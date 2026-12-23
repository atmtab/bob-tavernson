"""Раскладки пробных сцен (общие для превью и Godot-демо) и превью из готовых атласов."""
import json,os,sys
from PIL import Image
G=sys.argv[1];OUT=sys.argv[2]
M=json.load(open(f'{G}/assets/manifest.json'))
import random
class Sc:
    def __init__(s,name,title,bg):s.d=dict(name=name,title=title,background=bg,floor=[],walls=[],sprites=[]);s.R=random.Random(7)
    def f(s,x,y,t,st='color'):s.d['floor'].append([x,y,t,st])
    def w(s,x,y,t,st='color'):s.d['walls'].append([x,y,t,st])
    def p(s,n,x,y,z=0,st='color',scale=1):s.d['sprites'].append(dict(kind='sprite',name=n,x=x,y=y,z=z,stage=st,scale=scale))
    def c(s,n,x,y,anim='idle_se',z=0):s.d['sprites'].append(dict(kind='char',name=n,x=x,y=y,z=z,anim=anim))
def tavern():
    s=Sc('tavern','Пролог. Вы сидите в таверне','#2b1d2a');W,H=11,9
    for x in range(W):
        for y in range(H):s.f(x,y,f'tavern_floor_{(x*3+y*5+x*y)%3 if (x+y)%4 else 0}')
    for x in range(W):
        t={2:'wall_tavern_window',4:'wall_tavern_brace',8:'wall_cellar_door_closed',10:'wall_tavern_window'}.get(x,'wall_tavern');s.w(x,0,t+'_ne')
    for y in range(H):
        t={1:'wall_tavern_brace',3:'wall_tavern_screen_window',5:'wall_tavern_window',7:'wall_tavern_exit'}.get(y,'wall_tavern');s.w(0,y,t+'_nw')
    s.p('hearth',5.1,.05);s.p('shelf_bottles_a',1,.0);s.p('shelf_bottles_a',2,.0)
    for i,k in enumerate(['left','mid','mid','right']):s.p('bar_'+k,.6+i,1.7)
    s.p('bar_beer_tap',2.1,1.72);s.p('mug',1.55,1.85,53);s.c('bob',2.6,.95)
    s.p('rug_round',5.6,4.2);s.p('barrel',.2,.2)
    def tab(n,x,y,who,nw=(),kind='table_round'):
        s.p(kind,x,y)
        for (dx,dy,c,a) in who:
            s.p('stool',x+dx,y+dy);s.c(c,x+dx+.01,y+dy+.01,a)
    tab(1,2,4,[(-.75,0,'smith','sit_se'),(0,.8,'widow','sit_ne')],kind='table_feast')
    tab(2,5.6,4.2,[(-.75,0,'dwarf_red','sit_se'),(0,-.75,'dwarf_gray','sit_sw'),(.75,0,'dwarf_black','sit_nw')])
    tab(3,2,7,[(-.75,0,'guest_hero','sit_se'),(0,-.75,'gravedigger','sit_sw')],kind='table_feast')
    tab(4,9.4,6.6,[(0,-.75,'stranger','sit_sw')]);s.p('mug',9.4,6.6,35)
    tab(5,5.6,7.2,[(-.75,0,'marta','sit_se'),(0,-.75,'baker','sit_sw')],kind='table_a');tab(6,8.2,3.9,[(-.75,0,'barber','sit_se')],kind='table_round')
    s.p('bedroll',9.9,1.9);s.p('door_schemes',8.8,2.1);s.p('broken_lockpicks',7.5,1.2);s.p('burnt_ram',10,3.2)
    s.c('aldebrand',7.1,1.0,'idle_se');s.c('mrak',8.4,.75,'idle_ne');s.c('lucien',9.2,.9,'idle_sw');s.c('elmira',7.9,1.9,'idle_ne');s.p('chandelier',5.6,5.8,20)
    s.p('umbrella_stand',.25,6.1);return s.d
def dungeon():
    s=Sc('dungeon','Глава 3. Дракон первого уровня','#17142a');W,H=11,9
    for x in range(W):
        for y in range(H):
            d=abs(x-4)+abs(y-2);t='treasure_floor_1' if d<3 else 'treasure_floor_0' if d<5 else ['dungeon_floor_0','dungeon_floor_1','dungeon_floor_2','dungeon_floor_moss','dungeon_floor_0','dungeon_floor_pantry'][(x*7+y*3)%6];s.f(x,y,t)
    for x in range(W):s.w(x,0,{1:'wall_dungeon_torch_blue',3:'wall_dungeon_wallpaper',6:'wall_dungeon_torch_blue',7:'wall_dungeon_cracked',9:'wall_dungeon_broken'}.get(x,'wall_dungeon')+'_ne')
    for y in range(H):s.w(0,y,{1:'wall_dungeon_cracked',2:'wall_dungeon_torch_blue',4:'wall_dungeon_riddle_door',6:'wall_dungeon_wallpaper',7:'wall_dungeon_step_sign'}.get(y,'wall_dungeon')+'_nw')
    s.p('pedestal_jar_of_fate',4,1.6);s.p('gold_pile',2.4,1.1);s.p('gold_pile',5.6,1.0);s.p('gold_pile',2.2,2.6);s.p('item_travel_sack',5.1,2.4)
    s.p('villain_mirror_active',1,4.6);s.p('mark_die_shadow_2x2',8,3);s.p('d20_01',8.0,3.0);s.p('item_cork_dragon',5.4,4.8);s.p('mark_target',0,0) if 0 else None
    for q in((5,4),(6,5),(5,6)):s.f(*q,'mark_target')
    s.f(7,6,'mark_help');s.f(3,6,'mark_move');s.f(4,6,'mark_move')
    s.c('aldebrand_no_helm',4.1,5,'idle_se');s.c('gustav',6.6,4.4,'idle_sw');s.c('bob_torch',7,6,'walk_nw');s.p('char_elmira_frozen',2.7,5.6);s.c('character_sheet',8.1,6.6,'walk_nw');s.c('stool_mimic',5.6,7.4,'walk_ne');s.c('skeleton',9.4,1.6,'idle_sw')
    s.p('brazier_blue',.4,8);s.p('rubble',9.6,.6);s.p('coffin_shelf_bones',9.6,7.4);s.p('wardrobe_destroyed',2,7.6);s.p('item_bottle_empty',6.4,7.8);return s.d
def town(white):
    s=Sc('whiteness' if white else 'town','Белизна съедает улицу: четыре стадии' if white else 'Глава 2. Нижние Завязки','#fbf7ec' if white else '#8fb6bd');W,H=17,13
    st=lambda x:'color' if not white or x<6 else 'faded' if x<9 else 'pencil' if x<13 else 'blank'
    path=set((x,7) for x in range(W))|set((x,8) for x in range(5,9))|set((5,y) for y in range(7,H))|set((11,y) for y in range(3,8))
    plaza=set((x,y) for x in range(5,10) for y in range(5,10))
    for x in range(W):
        for y in range(H):
            k=st(x+.5)
            if k=='blank':s.f(x,y,'white_grid');continue
            if (x,y) in plaza:t=f'cobble_{(x*5+y*3)%3 if (x*y)%5==0 else (x+y)%2}'
            elif (x,y) in path:
                A=path|plaza;m=((x-1,y) in A or x==0)*1+((x,y-1) in A)*2+((x+1,y) in A or x==W-1)*4+((x,y+1) in A or y==H-1 and x==5)*8;t=f'path_{m:02d}'
            else:t=f'grass_{[0,0,1,0,2,0,0][(x*3+y*5)%7]}'
            s.f(x,y,t,k)
    for x in range(W):
        if x not in(10,11,12) and st(x+.5)!='blank':s.w(x,0,'wall_city_ne',st(x+.5))
    def P(n,x,y,z=0,**k):
        q=st(x)
        if q!='blank':s.p(n,x,y,z,st=q,**k)
    P('city_gate_closed',11,-.1);P('gate_sign',12.7,1.6)
    P('house_tavern',2.6,5);P('house_bakery',7.4,2.6);P('house_small_0',3.0,1.8);P('house_shop',2.4,10.2);P('house_widow',13.9,4.6);P('house_archive',9.0,11.6);P('house_small_1',14.4,10.3)
    P('well',7.2,7.1);P('market_stall',5.4,9.1);P('street_lamp',9.6,5.1);P('street_lamp',4.7,6.2);P('notice_board',9.6,8.8);P('tavern_sign',4.2,6.4)
    for n,x,y in[('tree',.6,2),('tree_autumn',5.1,1.6),('tree',9.4,2.0),('tree',15.8,1.6),('tree_autumn',15.6,8.4),('tree',12.2,9.4),('tree',5.2,11.9),('bush',9.4,3.6),('bush',.5,7.9),('bush',12.4,11.6),('bush',12.4,6.2),('barrel',1.0,6.2),('crate',.7,8.6),('sack',4.1,9.2),('fence_a',12,8.4),('fence_a',13,8.4),('scarecrow_dummy',6.6,11.2),('grave',16,6)]:P(n,x,y)
    if not white:
        for n,x,y,a in[('bob_sack',8.6,6.7,'idle_se'),('guido',10,1.2,'idle_se'),('marta',7.6,4.4,'idle_se'),('baker',6.9,4.3,'idle_se'),('vesy',4.7,10.6,'idle_se'),('widow',13,6.4,'idle_sw'),('zubchik',8.2,9.1,'idle_se'),('rat',7.6,9.5,'idle_se'),('rat',8.8,9.6,'idle_sw'),('newbie',9.2,7.4,'walk_sw'),('dog',3.4,7.9,'walk_se'),('aglaya',10.6,10.7,'idle_ne'),('character_sheet',5.5,5.7,'walk_se'),('barber',12.2,7.4,'walk_nw')]:s.c(n,x,y,a)
        s.p('barrel_cart',6.2,5.2);s.p('char_lucien_frozen',12.6,5.6)
    else:
        for n,x,y,a in[('bob_sack',7.7,7.0,'idle_se'),('character_sheet',6.8,6.9,'idle_se')]:s.c(n,x,y,a)
        s.c('dog_front_half',12.6,7.1,'idle_se');s.p('tree_crooked_sketch',14.6,5.4)
        for x,y in((13,7),(14,7)):s.f(x,y,'white_sketch_road')
        for x,y in((13,6),(14,6),(13,8),(14,5)):s.f(x,y,'white_sketch_grass')
    return s.d
S=[tavern(),dungeon(),town(0),town(1)];os.makedirs(f'{G}/demo',exist_ok=True);json.dump(S,open(f'{G}/demo/scenes.json','w'),ensure_ascii=False,indent=0)
cache={}
def im(p):
    if p not in cache:cache[p]=Image.open(f'{G}/assets/{p}').convert('RGBA')
    return cache[p]
os.makedirs(OUT,exist_ok=True)
for d in S:
    ops=[];sc=lambda x,y:((x-y)*32,(x+y)*16)
    for i,(x,y,t,st) in enumerate(d['floor']+d['walls']):
        e=M['tiles'][t];q=M['tile_sheets'][e['sheet']];st=st if st in e['sources'] else 'color';px,py=sc(x,y);a,b=e['atlas']
        wall=e['sheet']=='walls';ops.append(((1,y*16+x*16-12,0) if wall else (0,i,0),im(f'tiles/{e["sheet"]}_{st}.png').crop((a*q['W'],b*q['H'],(a+1)*q['W'],(b+1)*q['H'])),px-q['ax'],py-q['ay']))
    for i,o in enumerate(d['sprites']):
        px,py=sc(o['x'],o['y'])
        if o['kind']=='char':
            e=M['characters'][o['name']];W,H=e['cell'];an,di=o['anim'].split('_');c={'idle':0,'walk':3,'sit':7}[an];r=e['rows'].index(di);I=im(f'characters/{o["name"]}/{o["name"]}.png').crop((c*W,r*H,c*W+W,r*H+H));ax,ay=e['anchor'];k=1
        else:
            e=M['sprites'][o['name']];x,y,W,H=e['region'];g=e['group'];I=im(f'{g}/{g}{"_"+o["stage"] if e["staged"] else ""}.png').crop((x,y,x+W,y+H));ax,ay=e['anchor'];k=o['scale']
            if k!=1:I=I.resize((round(W*k),round(H*k)),Image.NEAREST);ax*=k;ay*=k
        flat=o['name'] in('rug_round','broken_lockpicks','door_schemes','mark_die_shadow_2x2')
        ops.append(((.5 if flat else 1,py,i),I,px-ax,py-ay-o['z']//2))
    ops.sort(key=lambda t:t[0]);x0=min(o[2] for o in ops)-20;y0=min(o[3] for o in ops)-20;x1=max(o[2]+o[1].width for o in ops)+20;y1=max(o[3]+o[1].height for o in ops)+20
    C=Image.new('RGBA',(int(x1-x0),int(y1-y0)),d['background'])
    for _,I,x,y in ops:C.alpha_composite(I,(round(x-x0),round(y-y0)))
    C.convert('RGB').resize((C.width*2,C.height*2),Image.NEAREST).save(f'{OUT}/{d["name"]}.png');print(d['name'],C.size)
