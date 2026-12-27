#!/usr/bin/env python3
# O lobo (M19), numa pele só, facetada, com as cores do lobo de antes. Escreve assets/modelos/lobo.glb: python3 referencia/modelos/lobo.py
import math
from math import cos, sin, radians as rad
from pele import ponto, face, mix, anel, liga, tampa, caixinha, tubo, grava, V, OSSOS, CORES, ACESOS

CORES.update(pelo="#5b6270", escuro="#383e4a", claro="#a4abb6", olho="#ffcf40", dente="#f1ece0", nariz="#17181c")
ACESOS["olho"] = 1
E_,P_,C_,N_="escuro","pelo","claro","nariz"
# ---------- ossos: nome: (pai, pivô)
O=OSSOS
O.update({"lombo":(None,(0,.70,-.08)),"quadril":("lombo",(0,.71,-.18)),"peito":("lombo",(0,.71,.04)),"costelas":("peito",(0,.66,.10)),"crista":("peito",(0,.84,.24)),
 "pescoco":("peito",(0,.755,.36)),"nuca":("pescoco",(0,.85,.45)),"cabeca":("nuca",(0,.925,.535)),"mandibula":("cabeca",(0,.875,.635)),"olhos":("cabeca",(0,.962,.70)),
 "rabo_1":("quadril",(0,.775,-.45)),"rabo_2":("rabo_1",(0,.70,-.545)),"rabo_3":("rabo_2",(0,.605,-.625)),"rabo_4":("rabo_3",(0,.495,-.68)),"rabo_fim":("rabo_4",(0,.36,-.71))})
for l,s in(("e",1),("d",-1)):
    O["orelha_"+l]=("cabeca",(s*.085,1.03,.575))
    O["escapula_"+l]=("peito",(s*.10,.81,.20)); O["umero_"+l]=("escapula_"+l,(s*.115,.60,.33)); O["ante_"+l]=("umero_"+l,(s*.125,.475,.20)); O["mao_"+l]=("ante_"+l,(s*.122,.20,.232)); O["dedos_f_"+l]=("mao_"+l,(s*.122,.045,.262))
    O["coxa_"+l]=("quadril",(s*.10,.67,-.345)); O["canela_"+l]=("coxa_"+l,(s*.122,.435,-.215)); O["jarrete_"+l]=("canela_"+l,(s*.112,.235,-.435)); O["dedos_t_"+l]=("jarrete_"+l,(s*.112,.045,-.395))
# ---------- tronco e pescoço: um tubo só, da garupa à nuca
cost={"peito":.5,"costelas":.5}
T=[anel(.725,-.480,-20,.062,.058,.065,"quadril", gordo=1.09),
 anel(.700,-.425,-8,.130,.122,.135,"quadril",sh=.62, gordo=1.09),
 anel(.685,-.315,0,.168,.155,.160,"quadril",sh=.62, gordo=1.09),
 anel(.690,-.150,0,.146,.138,.152,mix("lombo","quadril",.5),sh=.6, gordo=1.09),
 anel(.675,-.010,0,.156,.150,.192,mix("lombo","peito",.5),sh=.62, gordo=1.09),
 anel(.660,.130,0,.182,.192,.240,cost,sh=.58,lo=.62, gordo=1.09),
 anel(.670,.262,8,.190,.222,.255,"peito",sh=.55,lo=.6, gordo=1.09),
 anel(.735,.355,30,.182,.195,.265,mix("peito","pescoco",.45),sh=.6,lo=.64,vy=-.02, gordo=1.09),
 anel(.810,.425,44,.186,.175,.235,mix("pescoco","nuca",.25),sh=.62,lo=.68,vy=-.03, gordo=1.09),  # a gola: pelo mais grosso, que cai por cima
 anel(.848,.462,44,.138,.130,.160,mix("pescoco","nuca",.6),sh=.62,lo=.62, gordo=1.09),
 anel(.905,.530,34,.114,.100,.128,mix("nuca","cabeca",.5),sh=.62,lo=.62, gordo=1.09)]
costas=[E_,P_,P_,C_,C_,P_,P_,E_]; lado=[E_,P_,P_,P_,P_,P_,P_,E_]
for a,b,m in zip(T,T[1:],[lado,lado,lado,costas,costas,costas,[E_,P_,P_,C_,C_,P_,P_,E_],[E_,P_,C_,C_,C_,C_,P_,E_],[E_,E_,P_,P_,P_,P_,E_,E_],[E_,P_,P_,P_,P_,P_,P_,E_]]): liga(a,b,m)
tampa(T[0],P_,False); tampa(T[-1],P_)
# a gola cai em pontas: uma sim, outra não, pra trás
for k,(dx,dy,dz) in {1:(1.04,-.010,-.050),7:(1.04,-.010,-.050),2:(1.0,.01,.012),6:(1.0,.01,.012),3:(1.12,-.030,-.040),5:(1.12,-.030,-.040),4:(1,-.012,-.02),0:(1,0,-.01)}.items():
    x,y,z=V[T[8][k]]; V[T[8][k]]=(round(x*dx,4),round(y+dy,4),round(z+dz,4))
# ---------- cabeça
H=[anel(.893,.462,30,.112,.122,.105,mix("nuca","cabeca",.45)),
 anel(.950,.560,4,.160,.112,.125,"cabeca",sh=.62,lo=.80,vy=-.030,su=.86,sd=.80),
 anel(.948,.655,-2,.130,.100,.095,"cabeca",sh=.64,lo=.74,vy=-.012,su=.82),
 anel(.922,.712,-10,.086,.070,.052,"cabeca",sh=.64,lo=.80,vy=-.004,su=.85),
 anel(.908,.782,-8,.067,.058,.036,"cabeca",sh=.68,lo=.86,vy=0,su=.85),
 anel(.900,.848,-4,.054,.048,.029,"cabeca",sh=.68,lo=.86,vy=0,su=.85)]
for a,b,m in zip(H,H[1:],[[E_,P_,P_,P_,P_,P_,P_,E_],[P_,P_,C_,C_,C_,C_,P_,P_],[P_,E_,C_,N_,N_,C_,E_,P_],[P_,C_,C_,N_,N_,C_,C_,P_],[P_,C_,C_,N_,N_,C_,C_,P_]]): liga(a,b,m)
tampa(H[-1],C_)
# bochecha: dois tufos de cada lado
for s in(1,-1):
    for (y,z,dx,dy,dz,t) in((.915,.580,.050,-.055,-.060,.048),(.865,.578,.030,-.065,-.045,.040)):
        x=s*(.146 if y>.9 else .122); a=ponto(x-s*.02,y+t,z+.01,"cabeca"); b=ponto(x-s*.03,y-t,z+.015,"cabeca"); c=ponto(x-s*.012,y-.005,z+t*1.3,"cabeca"); d=ponto(x+s*dx*.6,y+dy,z+dz,"cabeca")
        q=[(a,c,d),(c,b,d),(b,a,d)]
        for t3 in q: face(C_ if y<.9 else P_,*(t3 if s<0 else t3[::-1]))
# focinho: nariz
caixinha(N_,"cabeca",[(-.033,.951,.828),(.033,.951,.828),(.030,.903,.842),(-.030,.903,.842),(-.025,.941,.880),(.025,.941,.880),(.013,.906,.873),(-.013,.906,.873)])
# mandíbula
J=[[ponto(x,y,z,w) for x,y,z in q] for q,w in(([(-.070,.886,.630),(.070,.886,.630),(.052,.832,.645),(-.052,.832,.645)],"mandibula"),([(-.054,.873,.745),(.054,.873,.745),(.040,.832,.752),(-.040,.832,.752)],"mandibula"),([(-.040,.868,.828),(.040,.868,.828),(.026,.840,.820),(-.026,.840,.820)],"mandibula"))]
for a,b in zip(J,J[1:]):
    for k,m in enumerate((N_,C_,C_,C_)): face(m,a[k],b[k],b[(k+1)%4],a[(k+1)%4])
face(C_,*J[-1][::-1]); face(C_,*J[0])
def dente(x,y,z,h,w,r=.0085):
    a=[ponto(x-r,y,z-r,w),ponto(x+r,y,z-r,w),ponto(x,y,z+r*1.3,w)]; t=ponto(x,y+h,z+.002,w); s=1 if h<0 else -1
    for i,j in((0,1),(1,2),(2,0)): face("dente",*((a[i],a[j],t) if s>0 else (a[j],a[i],t)))
for s in(1,-1):
    dente(s*.038,.882,.822,-.038,"cabeca",.010); dente(s*.029,.866,.806,.030,"mandibula",.008); dente(s*.052,.880,.762,-.020,"cabeca",.009)
# garganta: fecha o vão entre o pescoço e a mandíbula
q1=[ponto(x,y,z,mix("nuca","cabeca",.55)) for x,y,z in((-.088,.880,.520),(.088,.880,.520),(.060,.790,.505),(-.060,.790,.505))]
q2=[ponto(x,y,z,mix("cabeca","mandibula",.5)) for x,y,z in((-.058,.880,.660),(.058,.880,.660),(.044,.836,.672),(-.044,.836,.672))]
for k,m in enumerate((P_,C_,C_,C_)): face(m,q1[k],q2[k],q2[(k+1)%4]); face(m,q1[k],q2[(k+1)%4],q1[(k+1)%4])
# orelhas: casca escura e o miolo claro
for l,s in(("e",1),("d",-1)):
    w="orelha_"+l; a=ponto(s*.146,.998,.585,w); b=ponto(s*.040,1.040,.600,w); c=ponto(s*.098,1.005,.515,w); t=ponto(s*.128,1.180,.552,w); m=ponto(s*.096,1.048,.580,w)
    for q,mt in(((b,a,m),P_),((a,t,m),P_),((t,b,m),P_),((a,c,t),E_),((c,b,t),E_)): face(mt,*(q if s>0 else q[::-1]))
# olhos: cova escura, íris, pupila e brilho. A íris mora no osso `olhos`, que achata pra piscar
def rosto(s,u,v,fora):  # um ponto na face que vai da sobrancelha ao focinho: u de trás pra frente, v de baixo pra cima
    a,b,c,d=[V[H[i][1 if s>0 else 7]] for i in(2,3)]+[V[H[i][2 if s>0 else 6]] for i in(2,3)]
    q=[(1-v)*((1-u)*c[k]+u*d[k])+v*((1-u)*a[k]+u*b[k]) for k in range(3)]; e=[a[k]-d[k] for k in range(3)]; g=[b[k]-c[k] for k in range(3)]
    n=[e[1]*g[2]-e[2]*g[1],e[2]*g[0]-e[0]*g[2],e[0]*g[1]-e[1]*g[0]]; t=math.hypot(*n); n=[q0/t for q0 in n]
    if n[0]*s<0: n=[-q0 for q0 in n]
    return tuple(q[k]+n[k]*fora for k in range(3))
def losango(m,w,s,pts,fora):
    i=[ponto(*rosto(s,u,v,fora),w) for u,v in pts]; face(m,*(i[::-1] if s>0 else i))
for s in(1,-1):
    losango(N_,"cabeca",s,[(.00,.86),(.42,.22),(1.02,.20),(.72,.84)],.0035)
    losango("olho","olhos",s,[(.12,.78),(.46,.36),(.90,.32),(.66,.76)],.0070)
    losango(N_,"olhos",s,[(.42,.70),(.52,.38),(.68,.38),(.62,.72)],.0095)
    losango("dente","olhos",s,[(.38,.74),(.40,.62),(.49,.62),(.49,.75)],.0115)
# ---------- crista: tufos escuros no dorso, que levantam quando o pelo arrepia
for z,y,t,h in((.045,.822,.052,.050),(.135,.850,.062,.056),(.220,.882,.070,.062),(.295,.915,.070,.064)):
    a=ponto(-t*.85,y-.030,z+.02,"crista"); b=ponto(t*.85,y-.030,z+.02,"crista"); c=ponto(0,y-.020,z+t*1.1,"crista"); d=ponto(0,y+h*.55,z-t*1.5,"crista")
    face(E_,a,c,d); face(E_,c,b,d); face(E_,b,a,d)
# ---------- rabo: quatro gomos, peludo no meio e ponta escura
r=[O["rabo_%d"%k][1] for k in(1,2,3,4)]
rb=tubo([(0,.768,-.405),(0,.762,-.462),r[1],r[2],r[3],(0,.425,-.705)],[(.056,.052),(.064,.060),(.090,.086),(.106,.102),(.090,.086),(.054,.052)],
 ["quadril",mix("quadril","rabo_1",.6),mix("rabo_1","rabo_2",.5),mix("rabo_2","rabo_3",.5),mix("rabo_3","rabo_4",.5),"rabo_4"],[P_,P_,P_,E_,E_],ponta=(0,.345,-.715),bico=E_)
face(P_,*rb[0][::-1])  # tampa a raiz: de rabo em pé, dava pra ver dentro
# ---------- pernas: um tubo só da coxa ao pé
def pata(x,y0,z,w,dz):  # pé: quatro dedos sugeridos em duas pontas
    a=[ponto(x+u*w,yy,z+zz,dz) for u,yy,zz in((-.80,.074,-.030),(.80,.074,-.030),(.95,0,-.040),(-.95,0,-.040))]
    b=[ponto(x+u*w,yy,z+zz,dz) for u,yy,zz in((-.85,.060,.042),(.85,.060,.042),(1.12,0,.045),(-1.12,0,.045))]
    c=[ponto(x+u*w,yy,z+zz,dz) for u,yy,zz in((-.55,.034,.088),(.55,.034,.088),(.62,0,.094),(-.62,0,.094))]
    m=ponto(x,.050,z+.058,dz)
    for q,r_ in((a,b),(b,c)):
        for k in(1,3): face(E_,q[k],r_[k],r_[(k+1)%4],q[(k+1)%4])
    face(E_,a[0],b[0],b[1],a[1]); face(E_,b[0],c[0],m); face(E_,c[0],c[1],m); face(E_,c[1],b[1],m); face(E_,b[0],m,b[1])
    face(E_,*c[::-1]); face(E_,*a)
for l,s in(("e",1),("d",-1)):
    esc,um,an,ma,df=[q+l for q in("escapula_","umero_","ante_","mao_","dedos_f_")]
    # ombro: a massa que aparece por cima do peito e segue a escápula
    tubo([(s*.105,.835,.215),(s*.128,.755,.245),(s*.138,.640,.290),(s*.134,.545,.235),(s*.127,.470,.205),(s*.124,.345,.222),(s*.122,.215,.232),(s*.122,.135,.246),(s*.122,.066,.256)],
     [(.034,.060),(.058,.095),(.068,.108),(.064,.094),(.056,.070),(.046,.052),(.043,.046),(.038,.039),(.042,.042)],
     [esc,esc,mix(esc,um,.45),mix(um,an,.25),mix(um,an,.6),an,mix(an,ma,.5),ma,mix(ma,df,.5)],[P_,P_,P_,P_,[P_,P_,E_,E_,E_,P_][::s],E_,E_,E_],giro=0)
    pata(s*.122,0,.262,.053,df)
    cx,ca,ja,dt=[q+l for q in("coxa_","canela_","jarrete_","dedos_t_")]
    tubo([(s*.085,.775,-.345),(s*.112,.690,-.335),(s*.130,.575,-.300),(s*.126,.455,-.240),(s*.120,.385,-.285),(s*.114,.300,-.375),(s*.112,.232,-.430),(s*.112,.150,-.420),(s*.112,.066,-.400)],
     [(.040,.075),(.064,.122),(.072,.130),(.060,.092),(.052,.074),(.040,.054),(.037,.047),(.034,.037),(.040,.041)],
     [cx,cx,cx,mix(cx,ca,.5),ca,ca,mix(ca,ja,.5),ja,mix(ja,dt,.5)],[P_,P_,P_,P_,E_,E_,E_,E_],giro=0)
    pata(s*.112,0,-.395,.050,dt)

if __name__ == "__main__":
    grava("lobo")
