# Gera assets/chao_leve.png: as texturas do chão já prontas, com as mesmas contas do chao.gdshader (e o minério, que só existe aqui). Uso: python3 referencia/chao_leve.py
# Uma camada embaixo da outra, 8 × 8 blocos de 16 pixels cada. RGB = por quanto multiplicar a cor do bloco (128 = 1). A = quanto é grama.
import numpy as np
from PIL import Image
N=128
def sorte(x,y,z):
    with np.errstate(over='ignore'):
        u=lambda v:np.asarray(v,dtype=np.int64).astype(np.uint32)
        n=u(x)*np.uint32(374761393)+u(y)*np.uint32(668265263)+u(z)*np.uint32(1442695041)
        n=(n^(n>>np.uint32(13)))*np.uint32(1274126177); n=(n^(n>>np.uint32(15)))*np.uint32(2246822519)
        return ((n^(n>>np.uint32(16)))&np.uint32(65535)).astype(float)/65535
Y,X=np.mgrid[0:N,0:N]   # linha = altura (ou z), coluna = x
def liso(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
def mancha(casas,z):    # ruído suave que se repete a cada N
    p=X/N*casas; q=Y/N*casas; i=np.floor(p).astype(int); j=np.floor(q).astype(int); f=liso(0,1,p-i); g=liso(0,1,q-j)
    s=lambda a,b:sorte(a%casas,b%casas,z)
    return (s(i,j)*(1-f)+s(i+1,j)*f)*(1-g)+(s(i,j+1)*(1-f)+s(i+1,j+1)*f)*g
def base(p): return np.floor(sorte(X,Y,p)*4)/3-.5, sorte(X>>2,Y>>2,p+1)-.5
def camada(fator,grama=None):
    f=np.asarray(fator); f=np.repeat(f[...,None],3,2) if f.ndim==2 else f
    a=np.zeros((N,N)) if grama is None else grama
    return np.dstack([np.clip(f*128,0,255),a*255]).round().astype(np.uint8)
saida=[]
g,t=base(33); saida.append(camada(1+g*.17+t*.10,np.ones((N,N))))            # 0 grama por cima
g,t=base(41); torrao=sorte(X>>1,Y>>1,43); terra=1+g*.16+t*.14+np.where(torrao>.93,.28,np.where(torrao<.07,-.20,0))
saida.append(camada(terra))                                                 # 1 terra
desce=16-(Y%16)-.5; ate=2+np.floor(sorte(X,(Y//16),3)*4); g2,t2=base(33)
e=np.clip(ate-desce+.5,0,1); sombra=1-.28*np.clip(ate+1-desce+.5,0,1)
saida.append(camada(terra*sombra*(1-e)+(1+g2*.17+t2*.10)*.96*e,e))          # 2 terra com a grama escorrendo
g,t=base(57); veio=sorte(X//5+Y//3,Y//2,61); saida.append(camada(1+g*.11+t*.16-np.where(veio>.90,.20,0)))  # 3 pedra
g,t=base(65); qx=X+np.where((Y>>3)%2==0,0,5); junta=((Y&7)==0)|(qx%11==0); tij=sorte(qx//11,Y>>3,74)
r=(.86+.26*tij+g*.12)*np.where(junta,.62,1); m=liso(.50,.78,mancha(5,9))*(sorte(X>>1,Y>>1,75)>=.35)*.65
cor=np.array([0x95,0x8f,0x82])/255; saida.append(camada(r[...,None]*(1-m[...,None])+(np.array([.40,.50,.21])/cor)*(1+g*.25)[...,None]*m[...,None]))  # 4 ruína
g,t=base(73); saida.append(camada(1+g*.035+t*.045+np.where(sorte(X,Y,81)>.985,.06,0)))                     # 5 neve
g,t=base(81); w=liso(.35,.75,mancha(3,9)); l=(1+g*.18+t*.20)[...,None]*(1-w[...,None]*(1-np.array([.62,.60,.58])))
m=liso(.52,.80,mancha(2,40))*(.6+.4*(t>=0))*.75; cor=np.array([0x5d,0x51,0x33])/255
saida.append(camada(l*(1-m[...,None])+(np.array([.36,.42,.19])/cor)*(1+g*.2)[...,None]*m[...,None]))       # 6 lama
o=.55*mancha(9,5)+.45*mancha(18,6); saida.append(camada(o))                                                # 7 onda da água
# 8 a 10: minério na rocha, na ordem do Mundo.Bloco (cobre, estanho, ferro). A = quanto é metal. O chao.gdshader usa estas também.
def minerio(p,fazer):
    g,t=base(p); f=1+g*.11+t*.16-np.where(sorte(X//5+Y//3,Y//2,p+4)>.90,.20,0); a=np.zeros((N,N)); r=np.random.default_rng(p)
    for y in range(0,N,16):
        for x in range(0,N,16): fazer(f[y:y+16,x:x+16],a[y:y+16,x:x+16],r)
    return camada(f,a)
def por(f,a,x,y,v):
    if 0<=x<16 and 0<=y<16: f[y,x]=v; a[y,x]=1
def funda(f,a,x,y):     # a pedra em volta escurece: o metal parece encaixado nela
    if 0<=x<16 and 0<=y<16 and a[y,x]==0: f[y,x]=.62
def pepitas(f,a,r):     # bolotas redondas
    for cx,cy in [(4,4),(11,5),(5,11),(12,12)]:
        cx+=r.integers(-1,2); cy+=r.integers(-1,2); g=r.integers(2,4)
        for y in range(-g-1,g+2):
            for x in range(-g-1,g+2):
                d=np.hypot(x,y)
                if d<g-.3: por(f,a,cx+x,cy+y,1.25 if x+y<-1 else (.98 if x+y<2 else .72))
                elif d<=g+.9: funda(f,a,cx+x,cy+y)
def cristais(f,a,r):    # pontas em pé, claras de um lado
    for cx,alto,pe in [(3,8,14),(7,12,15),(11,9,14),(13,5,8),(2,4,5)]:
        cx+=r.integers(-1,1); alto+=r.integers(-1,2)
        for k in range(alto):
            w=0 if k>alto-2 else 1
            for x in range(-w,w+1): por(f,a,cx+x,pe-k,1.22 if x<0 else (1.05 if x==0 else .74))
            funda(f,a,cx+w+1,pe-k); funda(f,a,cx-w-1,pe-k)
def faixas(f,a,r):      # camadas deitadas, que ondulam
    for y0 in (2,7,12):
        y0+=r.integers(-1,2); fase=r.uniform(0,6); de=r.integers(0,3); ate=16-r.integers(0,3)
        for x in range(de,ate):
            y=y0+int(round(np.sin(x/2.6+fase)*1.1))
            for k,v in enumerate((1.45,1.0,.62)): por(f,a,x,y+k,v)
            funda(f,a,x,y-1); funda(f,a,x,y+3)
def cacos(f,a,r):       # cacos pretos de quina viva, encostados um no outro, com uma faísca clara em cada
    for cx,cy,g,inc in [(4,11,4.3,.45),(11,12,3.5,-.5),(10,5,4.5,.3),(3,4,3.4,-.35)]:
        cx+=r.integers(-1,2); cy+=r.integers(-1,2)
        for y in range(-6,7):
            for x in range(-6,7):
                u=x+inc*y; d=max(abs(u),abs(y-inc*x*.6))+.45*abs(u*.7+y*.7)   # quadrado torto com uma ponta cortada
                if d<g: por(f,a,cx+x,cy+y,1.5 if u+y>g*.55 else (.7 if u-y>g*.4 else 1.05))
        for x,y in ((-1,1),(0,1)) if g>3 else ((0,1),):   # sem metal: sai na cor da pedra, bem clara
            if 0<=cx+x<16 and 0<=cy+y<16: f[cy+y,cx+x]=1.75; a[cy+y,cx+x]=.25
saida+=[minerio(89,pepitas),minerio(97,cristais),minerio(105,faixas)]
# 11 tábua deitada, de 4 pixels, com emenda desencontrada; 12 tijolo de pedra, certinho e sem musgo. O número é o do Mundo.Bloco.
g,t=base(121); fila=Y//4; qx=X+(fila%3)*11; qual=sorte(qx//32,fila,122); veio=sorte(X//6+fila*7,Y,123)
saida.append(camada((.86+.26*qual+g*.06-np.where(veio>.82,.09,0))*np.where((Y%4==0)|(qx%32==0),.66,1)))
g,t=base(129); fila=Y//8; qx=X+(fila%2)*8; qual=sorte((qx%N)//16,fila,130); luz=np.where(Y%8==7,1.12,1.)
saida.append(camada((.90+.20*qual+g*.07+t*.05)*luz*np.where((Y%8==0)|(qx%16==0),.62,1)))
saida.append(minerio(113,cacos))                                           # 13 carvão na rocha, A = quanto é carvão
Image.fromarray(np.vstack(saida),'RGBA').save('assets/chao_leve.png',optimize=True); print(len(saida),'camadas')
