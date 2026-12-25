# Gera assets/chao_leve.png: as texturas do chão já prontas, com as mesmas contas do chao.gdshader. Uso: python3 referencia/chao_leve.py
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
Image.fromarray(np.vstack(saida),'RGBA').save('assets/chao_leve.png',optimize=True); print(len(saida),'camadas')
