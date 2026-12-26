# Gera assets/chao_leve.png, o desenho dos blocos nas duas pinturas (chao.gdshader e chao_leve.gdshader).
# Uso: python3 referencia/chao_leve.py [lascas|placas|suave] [saida.png]. As versões prontas ficam em referencia/chao/; tools/chao.sh troca a do jogo.
# Uma camada embaixo da outra, 8 × 8 blocos de 16 pixels, que se repetem sem emenda. Linha maior = mais alto no mundo.
# RGB = por quanto multiplicar a cor do bloco (128 = 1). A = quanto é grama, metal ou, na lama, água.
import sys
import numpy as np
from PIL import Image
N=128
VERSAO=(sys.argv+['lascas'])[1]; SAIDA=(sys.argv+['']*2)[2] or 'assets/chao_leve.png'
assert VERSAO in ('lascas','placas','suave'), VERSAO
def sorte(x,y,z):
    with np.errstate(over='ignore'):
        u=lambda v:np.asarray(v,dtype=np.int64).astype(np.uint32)
        n=u(x)*np.uint32(374761393)+u(y)*np.uint32(668265263)+u(z)*np.uint32(1442695041)
        n=(n^(n>>np.uint32(13)))*np.uint32(1274126177); n=(n^(n>>np.uint32(15)))*np.uint32(2246822519)
        return ((n^(n>>np.uint32(16)))&np.uint32(65535)).astype(float)/65535
Y,X=np.mgrid[0:N,0:N]
def liso(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
def mancha(casas,z,altas=None):    # ruído suave que se repete a cada N
    altas=altas or casas
    p=X/N*casas; q=Y/N*altas; i=np.floor(p).astype(int); j=np.floor(q).astype(int); f=liso(0,1,p-i); g=liso(0,1,q-j)
    s=lambda a,b:sorte(a%casas,b%altas,z)
    return (s(i,j)*(1-f)+s(i+1,j)*f)*(1-g)+(s(i,j+1)*(1-f)+s(i+1,j+1)*f)*g
def degraus(v,n): return np.round(v*n)/n    # poucos tons: continua pixel, não vira foto
def grao(z,quanto): return (np.floor(sorte(X,Y,z)*4)/3-.5)*quanto
def anda(m,x,y): return np.roll(m,(y,x),(0,1))    # o desenho mudado de lugar, dando a volta
def cacos(nx,ny,z,torto=5.,treme=.8):
    """Pedaços irregulares encaixados. Devolve o número de cada um, a distância até a beirada e o lugar dentro dele (-1 a 1)."""
    px=X+(mancha(8,z+1)-.5)*torto*2+(mancha(21,z+2)-.5)*torto*.6; py=Y+(mancha(8,z+3)-.5)*torto*2+(mancha(21,z+4)-.5)*torto*.6
    lx,ly=N/nx,N/ny; d1=np.full((N,N),9e9); d2=d1.copy(); qual=np.zeros((N,N),int); ox=np.zeros((N,N)); oy=ox.copy()
    for j in range(ny):
        for i in range(nx):
            cx=(i+.5+(j%2)*.5+(sorte(i,j,z+5)-.5)*treme)*lx; cy=(j+.5+(sorte(i,j,z+6)-.5)*treme)*ly
            dx=(px-cx+N/2)%N-N/2; dy=(py-cy+N/2)%N-N/2; d=np.hypot(dx/lx,dy/ly); perto=d<d1
            d2=np.where(perto,d1,np.minimum(d2,d)); qual=np.where(perto,j*nx+i,qual); ox=np.where(perto,dx/lx,ox); oy=np.where(perto,dy/ly,oy); d1=np.where(perto,d,d1)
    return qual,(d2-d1)*min(lx,ly),ox*2,oy*2
def cor3(f): f=np.asarray(f,float); return np.repeat(f[...,None],3,2) if f.ndim==2 else f
def camada(f,a=None): return np.dstack([np.clip(cor3(f)*128,0,255),(np.zeros((N,N)) if a is None else a)*255]).round().astype(np.uint8)
def media(f,alvo=1.): return cor3(f)*(np.asarray(alvo)/cor3(f).mean((0,1)))    # de longe só sobra a média: ela não pode mudar a cor do lugar
def carimbo(f,partes,x,y):    # partes = (dx, dy, cor)
    for dx,dy,v in partes: f[(y+dy)%N,(x+dx)%N]=v

def grama(z):
    r=np.random.default_rng(z)
    f=degraus(.88+.13*mancha(13,z)+.11*mancha(32,z+1),24)+grao(z,.05); quantos=700 if VERSAO=='suave' else 1500
    f=cor3(f).copy()
    for k in range(quantos):    # folhinhas: um pé escuro e a ponta clara, cada uma pra um lado
        x,y=r.integers(0,N,2); dx,dy=[(0,1),(1,1),(-1,1),(1,0),(-1,0),(0,1)][r.integers(6)]; v=r.uniform(.97,1.16) if VERSAO!='suave' else r.uniform(.98,1.09)
        c=np.array([1.0+(v-1)*.6,1.,.94])*v; n=r.integers(2,5)
        carimbo(f,[(-dx,-dy,f[(y-dy)%N,(x-dx)%N]*.90)]+[(dx*i,dy*i,c*(.94+.035*i)) for i in range(n)],x,y)
    return media(f)
def seixo(f,x,y,r,tom):    # pedrinha: clara em cima, escura embaixo, com a sombra na terra
    l,a=[(2,1),(2,2),(3,2),(4,3),(5,3)][r.choice(5,p=[.34,.26,.2,.13,.07])]; claro=r.uniform(.74,1.)
    for i in range(l):
        f[(y-1)%N,(x+i)%N]*=.72
        for j in range(a):
            if a<3 or i not in (0,l-1) or j==1: f[(y+j)%N,(x+i)%N]=tom*claro*(1.14 if j==a-1 else (.80 if j==0 else 1.))
def terra(z):
    r=np.random.default_rng(z); tom=np.array([1.04,1.30,1.80])    # o cinza quente da pedrinha, em cima do marrom
    if VERSAO=='suave': f=degraus(.86+.16*mancha(10,z)+.16*mancha(26,z+1),18)+grao(z,.05)
    else:
        q,b,ox,oy=cacos(13,16,z,5)
        f=degraus(.92+.17*sorte(q,1,z)+oy*.045-np.where(b<1.1,.10,0)*(mancha(16,z+8)>.52)+grao(z,.06),22)
    f=cor3(f).copy()
    for k in range(5 if VERSAO=='suave' else 10):    # raiz fina que desce torta
        x,y=(int(v) for v in r.integers(0,N,2)); lado=1 if r.random()<.5 else -1
        for i in range(r.integers(7,15)):
            carimbo(f,[(0,0,np.array([1.22,1.24,1.22])),(0,-1,f[(y-1)%N,x%N]*.80)],x,y)
            x+=lado if r.random()<.72 else 0; y-=1 if r.random()<.55 else 0
    for k in range(40 if VERSAO=='suave' else 78): seixo(f,*r.integers(0,N,2),r,tom)
    return media(f,(.985,1.,1.06))
def pedra(z=57):
    if VERSAO=='suave':    # camadas deitadas, que ondulam
        onda=Y+(mancha(4,z)-.5)*14+(mancha(11,z+1)-.5)*5
        faixa=np.floor(onda/8); f=.92+.13*sorte(faixa%16,0,z)+.13*mancha(9,z+2,24)+grao(z,.04)-np.where((onda%8<1)&(mancha(12,z+3)>.45),.17,0)
        return media(degraus(f,24))
    if VERSAO=='lascas':    # lascas chapadas, como as pedras soltas do jogo
        q,b,ox,oy=cacos(7,12,z,4,.95); lado=sorte(q,2,z)-.5
        f=.90+.21*sorte(q,1,z)+(ox*lado+oy*.5)*.07+grao(z,.015)
        return media(degraus(f+np.where((b<1.)&(oy>0),.07,0)-np.where((b<1.)&(oy<=0),.09+.10*(mancha(9,z+9)>.58),0),26))    # umas quinas abrem em rachadura
    q,b,ox,oy=cacos(7,12,z,6)    # placas: a luz pega em cima, e a rachadura some e volta
    f=.93+.14*sorte(q,1,z)+oy*.035+.07*(mancha(26,z+7)-.5)+grao(z,.045)
    abre=mancha(9,z+9); racha=(b<1.15)&(abre>.47)
    f=f+np.where((b<2.4)&(oy<0)&~racha,.055,0)*(abre>.47)-np.where((b<2.4)&(oy>=0)&~racha,.04,0)*(abre>.47)
    f=np.where(racha,.76+.10*(b/1.15),f)
    return media(degraus(f,24))
def corta(altura,largo,meia,z,vario):    # pedra ou tijolo cortado: beirada clara em cima, escura embaixo. Devolve o tom e onde é junta
    fila=Y//altura; f=np.zeros((N,N)); junta=np.zeros((N,N),bool); r=np.random.default_rng(z)
    for k in range(N//altura):
        if vario:
            cortes=[0]
            while cortes[-1]<N-largo*1.7: cortes.append(cortes[-1]+int(r.integers(int(largo*.75),int(largo*1.35))))
        else: cortes=list(range(0,N,largo))
        cortes=[c+(k%2)*meia for c in cortes]
        for i,c in enumerate(cortes):
            fim=cortes[i+1] if i+1<len(cortes) else cortes[0]+N; w=fim-c; tom=r.uniform(.88,1.12)
            for x in range(w):
                for y in range(altura):
                    v=tom*(1.10 if y==altura-1 else (.88 if y==1 else 1.))*(1.05 if x==1 else (.94 if x==w-1 else 1.))
                    canto=(x in (1,w-1)) and (y in (1,altura-1)) and r.random()<.45
                    f[k*altura+y,(c+x)%N]=v; junta[k*altura+y,(c+x)%N]=x==0 or y==0 or canto
    return f,junta
def ruina(z=65):
    f,junta=corta(8,12,5,z,True); f=f+grao(z,.07)+(mancha(24,z+1)-.5)*.10
    f=np.where(junta,.60,f)
    perto=np.minimum(1,junta*.35+anda(junta,0,1)*.2)    # o musgo cresce da junta pra fora
    m=np.clip((mancha(7,9)-.58)*4+perto*.9-.25,0,1)*(sorte(X>>1,Y>>1,75)>.22); m=degraus(m,3)*.72
    musgo=np.array([.40,.49,.22])/(np.array([0x95,0x8f,0x82])/255)*(1+grao(76,.34)+.08*(anda(m,0,-1)<m))[...,None]
    return cor3(f)*(1-m[...,None])+musgo*m[...,None]
def neve(z=73):
    onda=np.sin((Y*2+X+(mancha(4,z)-.5)*46)/N*2*np.pi*4)    # o vento penteia
    f=1+onda*.026+(mancha(6,z+1)-.5)*.06+grao(z,.012); f=degraus(f,70)
    if VERSAO=='lascas': q,b,ox,oy=cacos(9,9,z,4); f=degraus(.985+.045*sorte(q,1,z)+(ox+oy)*.012,90)
    brilho=sorte(X,Y,81)>.988; sombra=np.clip(1-f,0,1)[...,None]
    c=cor3(f)*(1+sombra*np.array([-.35,0,.5]))+brilho[...,None]*.06
    return media(c,.965),brilho.astype(float)
def lama(z=81):
    r=np.random.default_rng(z); t=.72*mancha(9,z)+.28*mancha(17,z+7); f=.90+.13*mancha(14,z+1)+.12*mancha(30,z+2)+grao(z,.07)
    if VERSAO=='lascas': q,b,ox,oy=cacos(12,12,z,5); f=.91+.17*sorte(q,1,z)+(ox+oy)*.03
    f=cor3(degraus(f,20)).copy(); poca=t>.745; beira=(t>.69)&~poca; seca=liso(.42,.80,mancha(7,40))*(sorte(X>>1,Y>>1,z+4)>.25)*(t<.6)
    f[beira]*=np.array([.80,.79,.78]); f[poca]=np.array([.86,.97,1.22]); f[poca&anda(~poca,0,-1)]*=.80; f[poca&(mancha(12,z+6,40)>.62)]*=1.14
    if VERSAO!='suave':
        for k in range(5):    # rastro de casco: dois dedos afundados, com a borda levantada
            x,y=(int(v) for v in r.integers(0,N,2)); vx,vy=[(5,5),(-5,5),(6,2),(2,6)][r.integers(4)]
            for i in range(5):
                s=(i%2)*3; carimbo(f,[(a+s,b,f[(y+b)%N,(x+a+s)%N]*(.66 if b<2 else 1.14)) for a in (0,2) for b in (0,1,2)],x,y) if not poca[y%N,x%N] else None
                x+=vx; y+=vy
    m=degraus(seca*.72,3)[...,None]; musgo=np.array([.36,.42,.19])/(np.array([0x5d,0x51,0x33])/255)*(1+grao(z+5,.25))[...,None]
    return f*(1-m)+musgo*m,poca*1.
def tabua(z=121):    # de 4 pixels, com emenda desencontrada, veio e nó
    fila=Y//4; qx=(X+(fila%3)*11)%N; qual=sorte(qx//32,fila,z+1); veio=mancha(12,z+2,64)
    f=.90+.20*qual-np.where(veio>.66,.10,0)+np.where(veio<.28,.05,0)+grao(z,.035)+np.where(Y%4==3,.05,0)
    no=(sorte(qx//32,fila,z+3)>.72)&(np.abs(qx%32-20)<2)&(np.abs(Y%4-2)<1.5); f=np.where(no,f*.78,f)
    return media(np.where((Y%4==0)|(qx%32==0),.64,f),.955)
def tijolo(z=129):
    f,junta=corta(8,16,8,z,False); f=f*.5+.5+grao(z,.05)+(mancha(20,z+1)-.5)*.10; return media(np.where(junta,.62,f),.955)
# Minério na rocha: a pedra é a mesma da parede em volta, então não aparece quadrado em volta dele. A = quanto é metal.
def minerio(p,fazer):
    f=pedra()[...,0].copy(); f=.35+.65*f; a=np.zeros((N,N)); r=np.random.default_rng(p)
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
def cacos_de_carvao(f,a,r):       # cacos pretos de quina viva, encostados um no outro, com uma faísca clara em cada
    for cx,cy,g,inc in [(4,11,4.3,.45),(11,12,3.5,-.5),(10,5,4.5,.3),(3,4,3.4,-.35)]:
        cx+=r.integers(-1,2); cy+=r.integers(-1,2)
        for y in range(-6,7):
            for x in range(-6,7):
                u=x+inc*y; d=max(abs(u),abs(y-inc*x*.6))+.45*abs(u*.7+y*.7)   # quadrado torto com uma ponta cortada
                if d<g: por(f,a,cx+x,cy+y,1.5 if u+y>g*.55 else (.7 if u-y>g*.4 else 1.05))
        for x,y in ((-1,1),(0,1)) if g>3 else ((0,1),):   # sem metal: sai na cor da pedra, bem clara
            if 0<=cx+x<16 and 0<=cy+y<16: f[cy+y,cx+x]=1.75; a[cy+y,cx+x]=.25
chao=terra(41); desce=16-(Y%16)-.5; pe=sorte(X,Y//16,3); vizinho=np.minimum(anda(pe,1,0),anda(pe,-1,0))    # a grama escorre em tufos
ate=2.2+np.floor(np.clip(pe*.6+mancha(32,4)*.5,0,1)*4.6)+(pe>vizinho+.45); e=(desce<ate)*1.
folha=media(grama(33))*(1.06-.045*desce)[...,None]*np.where((ate-desce<1)&(pe>.4),1.12,1.)[...,None]
sombra=np.where((desce>=ate)&(desce<ate+1),.66,np.where((desce>=ate)&(desce<ate+2),.86,1.))[...,None]
n,brilho=neve(); l,agua=lama()
onda=.55*mancha(9,5)+.45*mancha(18,6)
saida=[camada(grama(33),np.ones((N,N))),camada(chao),camada(chao*sombra*(1-e[...,None])+folha*.97*e[...,None],e),camada(pedra()),camada(ruina()),
    camada(n,brilho),camada(l,agua),camada(onda),    # 7 é a onda da água
    minerio(89,pepitas),minerio(97,cristais),minerio(105,faixas),    # 8 a 10, na ordem do Mundo.Bloco: cobre, estanho, ferro
    camada(tabua()),camada(tijolo()),minerio(113,cacos_de_carvao)]    # 11 em diante, o número do Mundo.Bloco
Image.fromarray(np.vstack(saida)).save(SAIDA,optimize=True); print(VERSAO,len(saida),'camadas em',SAIDA)
