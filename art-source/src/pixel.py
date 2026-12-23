"""raw0 (рендер без сглаживания) -> raw: общая палитра, жёсткая альфа, контур в один пиксель."""
import json,os,sys
import numpy as np
from PIL import Image
from multiprocessing import Pool
SRC,DST=sys.argv[1],sys.argv[2];N=80
INK=np.array([59,35,23]);KEEP=['c4d6a0','584966','4a4862','4a5a30','93b06a','c9c3b6','e6e0d2','6a5a96','cbb591','5f8238','8fb457','6f9a45','f0bf94','fbf7ec','c98a4b'];GR=(119,113,107);PAPER=(251,247,236)
def lab(c):
    c=np.asarray(c,float)/255;c=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
    m=c@np.array([[.4122214708,.2119034982,.0883024619],[.5363325363,.6806995451,.2817188376],[.0514459929,.1073969566,.6299787005]]);m=np.cbrt(m)
    return m@np.array([[.2104542553,1.9779984951,.0259040371],[.7936177850,-2.4285922050,.7827717662],[-.0040720468,.4505937099,-.8086757660]])
def palette(jobs):
    from collections import Counter
    C=Counter()
    for j in jobs:
        if j['mode']!='color' or (j.get('char') and j['fr']!='idle_0'):continue
        a=np.array(Image.open(f"{SRC}/{j['file']}.png"));p=a[a[...,3]==255][:,:3];u,n=np.unique(p,axis=0,return_counts=True)
        for c,k in zip(map(tuple,u),n):C[c]+=min(int(k),400)**.5
    cs=np.array(list(C));w=np.array([C[tuple(c)] for c in cs]);L=lab(cs)*[1,1.6,1.6]
    rg=np.random.default_rng(3);idx=[int(((cs-INK)**2).sum(1).argmin())]
    while len(idx)<N:
        d=np.min([((L-L[i])**2).sum(1) for i in idx],0)*w;idx.append(int(d.argmax()))
    K=L[idx].copy()
    for _ in range(25):
        a=((L[:,None]-K[None])**2).sum(2).argmin(1)
        for k in range(1,N):
            if (a==k).any():K[k]=np.average(L[a==k],axis=0,weights=w[a==k])
    a=((L[:,None]-K[None])**2).sum(2).argmin(1);P=[cs[(((L-K[k])**2).sum(1)).argmin()] for k in range(N)];P[0]=INK
    for h in KEEP:
        c=np.array([int(h[i:i+2],16) for i in(0,2,4)]);d=((np.array(P)-c)**2).sum(1);d[0]=1e9;P[int(d.argmin())]=c
    return np.unique(np.array(P),axis=0)
def fade(P):
    g=(P@[.3,.59,.11])[:,None];d=P+(g-P)*.62;return np.round(d+(np.array(PAPER)-d)*.5).astype(int)
cache={}
def snap(px,P,key):
    out=np.empty_like(px);u,inv=np.unique(px,axis=0,return_inverse=True);inv=inv.ravel();LP=lab(P)*[1,1.6,1.6];LU=lab(u)*[1,1.6,1.6]
    return P[((LU[:,None]-LP[None])**2).sum(2).argmin(1)][inv].astype(np.uint8)
def nb(m):
    q=np.pad(m,1);return q[:-2,1:-1],q[2:,1:-1],q[1:-1,:-2],q[1:-1,2:]
def work(a):
    j,P=a;im=np.array(Image.open(f"{SRC}/{j['file']}.png").convert('RGBA'));A=im[...,3]
    pal={'color':P,'plastic':np.vstack([P,[[255,255,255]]]),'faded':fade(P),'pencil':np.array([PAPER,GR,(178,172,164),(214,208,197)])}[j['mode']]
    if j['mode']=='pencil' and 'sketch' in j['name']:pal=np.vstack([pal,P])
    op=A>=200;out=np.zeros_like(im)
    if op.any():out[op,:3]=snap(im[op][:,:3],pal,j['mode'])
    out[op,3]=255
    # тени и свет: полупрозрачность остаётся, но в несколько ступеней
    se=(A>8)&~op;out[se,:3]=im[se][:,:3]//16*16+8;out[se,3]=np.round(A[se]/32.).clip(1,6)*32
    if j['line']:
        ink=pal[((pal-(fade(INK[None])[0] if j['mode']=='faded' else GR if j['mode']=='pencil' else INK))**2).sum(1).argmin()]
        isink=op&(out[...,:3]==ink).all(2)
        ext=np.any([~n for n in nb(op)],0)&op;solid=np.all([(~o)|i for o,i in zip(nb(op),nb(isink))],0)
        # внешний ряд снимаем, только если за вторым рядом контура есть тело фигуры
        q=np.pad(op,2);c=slice(2,-2);thick=((~q[1:-3,c])&q[4:,c])|((~q[3:-1,c])&q[:-4,c])|((~q[c,1:-3])&q[c,4:])|((~q[c,3:-1])&q[c,:-4])
        kill=ext&isink&solid&thick;out[kill]=0
    if j['cat']in('tiles/floors','tiles/markers') and '2x2' not in j['name']:
        ox,oy=int(j['ox']/2),int(j['oy']/2);M=np.zeros(A.shape,bool)
        for y in range(32):
            h=2*min(y,31-y)+1;M[oy-16+y,ox-h:ox+h]=1
        out[~M]=0
    Image.fromarray(out).save(f"{DST}/{j['file']}.png")
if __name__=='__main__':
    os.makedirs(DST,exist_ok=True);jobs=json.load(open(f'{SRC}/jobs.json'));P=palette(jobs);np.savetxt(f'{DST}/palette.txt',P,fmt='%d')
    with Pool(4) as p:p.map(work,[(j,P) for j in jobs],chunksize=20)
    for j in jobs:
        for k in('W','H','ox','oy'):j[k]=j[k]//2
    json.dump(jobs,open(f'{DST}/jobs.json','w'));print(len(jobs),len(P))
