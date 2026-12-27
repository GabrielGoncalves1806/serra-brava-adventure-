#!/usr/bin/env python3
# O goblin (M19), numa pele só, com as cores do goblin de antes. Escreve assets/modelos/goblin.glb: python3 referencia/modelos/goblin.py
# A faca, o porrete, a panela do chefe e o topete estão todos na mesma pele, cada um no seu osso: quem não está em uso encolhe até sumir (CorpoDeGoblin.mostrar), e o bicho continua sendo um desenho só.
import math
from math import cos, sin, tau
from pele import ponto, face, mix, liga, tampa, caixinha, tubo, galho, grava, V, OSSOS, CORES, ACESOS

CORES.update(pele="#649a38", clara="#a8cc62", escura="#456f2b", rosa="#d58a68", nariz="#84aa40", pano="#a8483a", pano_escuro="#7c3330", corda="#d1b06c", osso="#efe5ca", madeira="#7a5233", ferro="#5b6169", ferro_claro="#8b929b", olho="#ffd84a", preto="#1b1614", cabelo="#3a2a26")
ACESOS["olho"] = .25
P_,C_,E_,R_,N_="pele","clara","escura","rosa","preto"
# ---------- ossos: nome: (pai, pivô)
O=OSSOS
O.update({"quadril":(None,(0,.36,0)),"cintura":("quadril",(0,.45,0)),"peito":("cintura",(0,.58,-.005)),"barriga":("cintura",(0,.48,.04)),"pescoco":("peito",(0,.72,-.005)),"cabeca":("pescoco",(0,.785,.005)),
 "mandibula":("cabeca",(0,.865,-.01)),"olhos":("cabeca",(0,.955,.15)),"testa":("cabeca",(0,1.005,.15)),"topete":("cabeca",(0,1.09,-.02)),"panela":("cabeca",(0,1.02,.0))})
for l,s in(("e",1),("d",-1)):
    O["orelha_"+l]=("cabeca",(s*.175,.945,-.02)); O["ponta_"+l]=("orelha_"+l,(s*.345,.995,-.055))
    O["braco_"+l]=("peito",(s*.150,.665,-.005)); O["ante_"+l]=("braco_"+l,(s*.196,.525,-.018)); O["mao_"+l]=("ante_"+l,(s*.226,.385,.010))
    O["coxa_"+l]=("quadril",(s*.088,.345,0)); O["canela_"+l]=("coxa_"+l,(s*.104,.205,.022)); O["pe_"+l]=("canela_"+l,(s*.102,.068,-.022)); O["dedos_"+l]=("pe_"+l,(s*.108,.024,.075))
O["faca"]=("mao_d",(-.232,.350,.018)); O["porrete"]=("mao_d",(-.232,.350,.018))
# ---------- uma volta deitada, com frente e costas diferentes. k = 0 atrás, n/4 = +X, n/2 = na frente
def volta(y,z,w,tras,frente,peso,n=10,cai=None,quadrado=1.):
    r=[]
    for k in range(n):
        a=tau*k/n; s,c=sin(a),-cos(a); q=quadrado; s=math.copysign(abs(s)**q,s); c=math.copysign(abs(c)**q,c)
        r.append(ponto(w*s,y+(cai[k%len(cai)] if cai else 0),z+c*(frente if c>0 else tras),peso[k] if isinstance(peso,list) else peso))
    return r
def anelao(rs,mats):  # rosca fechada: a última volta emenda na primeira
    for a,b,m in zip(rs,rs[1:]+rs[:1],mats): liga(a,b,m)
def frente(de_tras,da_frente,meio=None):  # peso por ponto: barriga na frente
    return [da_frente if k in(4,5,6) else (meio or de_tras) if k in(3,7) else de_tras for k in range(10)]
# ---------- tronco: baixinho, barrigudo, de ombro caído
b1,b2,b3=mix("quadril","barriga",.45),mix("cintura","barriga",.85),mix("cintura","barriga",.6)
T=[volta(.275,-.005,.075,.065,.065,"quadril"),volta(.335,0,.150,.125,.130,"quadril"),
 volta(.420,.004,.186,.140,.182,frente(mix("quadril","cintura",.5),b1)),
 volta(.500,.008,.188,.136,.198,frente(mix("cintura","peito",.15),b2,b3)),
 volta(.580,.004,.172,.134,.160,frente(mix("cintura","peito",.6),b3,mix("cintura","peito",.6))),
 volta(.655,-.004,.160,.126,.116,"peito"),volta(.712,-.006,.112,.096,.086,mix("peito","pescoco",.35)),volta(.765,-.014,.084,.080,.070,mix("pescoco","cabeca",.3)),volta(.815,-.040,.070,.062,.052,"cabeca")]
corpo=[P_,P_,P_,P_,C_,C_,P_,P_,P_,P_]
for a,b,m in zip(T,T[1:],[P_,P_,corpo,corpo,corpo,P_,P_,P_]): liga(a,b,m)
tampa(T[0],P_,False); tampa(T[-1],P_)
# umbigo
i=[ponto(x,y,z,"barriga") for x,y,z in((-.014,.492,.2045),(.014,.492,.2045),(0,.470,.2045))]; face(E_,*i)
# ---------- lenço no pescoço, de pontas rasgadas, com o nó atrás
anelao([volta(.742,-.004,.094,.090,.090,mix("peito","pescoco",.5)),volta(.726,-.002,.150,.130,.140,"peito"),volta(.640,.0,.186,.158,.170,"peito",cai=[0,.034]),volta(.672,0,.150,.120,.118,"peito")],["pano_escuro"]*4)
for dx,g in((.030,-.5),(-.026,.35)):
    galho([(dx*.3,.700,-.128),(dx,.655,-.168),(dx*2.0,.585,-.186)],(.020,.026),"peito","pano_escuro",3)
# ---------- tanga: a barra vai com as coxas; o cós é uma corda
def com_as_coxas(n,q0):  # atrás ela fica com o quadril: sentado, forra o chão
    r=[]
    for k in range(n):
        s=sin(tau*k/n); quanto=q0*(.4 if k in(0,1,n-1) else 1); lado="coxa_e" if s>.05 else "coxa_d" if s<-.05 else None
        r.append({"quadril":round(1-quanto,3),lado:quanto} if lado else {"quadril":round(1-quanto,3),"coxa_e":quanto/2,"coxa_d":quanto/2})
    return r
ba=[0,.045,-.01,.050,.012]
S=[volta(.428,.003,.170,.128,.166,mix("quadril","cintura",.4)),volta(.436,.003,.200,.154,.196,mix("quadril","cintura",.4)),volta(.396,.002,.205,.160,.196,"quadril"),
 volta(.318,.004,.226,.182,.212,com_as_coxas(10,.45)),volta(.212,.008,.244,.200,.236,com_as_coxas(10,.80),cai=ba),volta(.246,.006,.206,.164,.198,com_as_coxas(10,.80))]
anelao(S,["corda","corda",["pano","pano","pano_escuro","pano","pano","pano","pano","pano_escuro","pano","pano"],["pano","pano_escuro","pano","pano","pano","pano","pano","pano","pano_escuro","pano"],"pano_escuro","pano_escuro"])
# a ponta da corda, pendurada
galho([(.095,.415,.184),(.108,.360,.222),(.104,.295,.240)],(.013,.012),{"quadril":.6,"coxa_e":.4},"corda",3)
# ---------- cabeça: larga embaixo, de cocuruto baixo
H=[volta(.842,.008,.166,.132,.166,"cabeca",cai=[-.066,-.066,-.056,-.022,0,0,0,-.022,-.056,-.066]),volta(.872,.010,.196,.152,.186,"cabeca"),volta(.925,.002,.208,.170,.176,"cabeca"),volta(.995,-.004,.198,.168,.166,"cabeca"),volta(1.055,-.012,.160,.140,.136,"cabeca"),volta(1.100,-.022,.086,.084,.078,"cabeca")]
for a,b,m in zip(H,H[1:],[[P_]*4+[P_,P_]+[P_]*4,P_,P_,P_,P_]): liga(a,b,m)
tampa(H[-1],P_); tampa(H[0],N_,False)
# bochecha: sobe do canto da boca
for s in(1,-1):
    a,b,c,d,e=[ponto(s*x,y,z,"cabeca") for x,y,z in((.186,.868,.075),(.118,.852,.158),(.205,.930,.060),(.140,.925,.142),(.184,.888,.142))]
    for q in((a,b,e),(b,d,e),(d,c,e),(c,a,e)): face(P_,*(q if s>0 else q[::-1]))
# queixo: a mandíbula inteira, com a boca escura por cima
J=[[ponto(x,y,z,"mandibula") for x,y,z in q] for q in(
 [(-.128,.822,-.030),(.128,.822,-.030),(.096,.764,-.030),(-.096,.764,-.030)],
 [(-.172,.826,.070),(.172,.826,.070),(.122,.742,.066),(-.122,.742,.066)],
 [(-.132,.822,.150),(.132,.822,.150),(.090,.738,.150),(-.090,.738,.150)],
 [(-.058,.814,.196),(.058,.814,.196),(.044,.750,.190),(-.044,.750,.190)])]
for a,b in zip(J,J[1:]):
    for k,m in enumerate((N_,C_,C_,C_)): face(m,a[k],b[k],b[(k+1)%4],a[(k+1)%4])
face(C_,*J[-1][::-1]); face(P_,*J[0])
# língua
caixinha("rosa","mandibula",[(-.050,.822,.030),(.050,.822,.030),(.056,.836,.030),(-.056,.836,.030),(-.040,.820,.150),(.040,.820,.150),(.036,.838,.146),(-.036,.838,.146)])
# papada: fecha o vão entre o pescoço e o queixo
q1=[ponto(x,y,z,mix("pescoco","cabeca",.5)) for x,y,z in((-.076,.800,.040),(.076,.800,.040),(.070,.728,.060),(-.070,.728,.060))]; q2=[ponto(x,y,z,mix("cabeca","mandibula",.7)) for x,y,z in((-.094,.790,.110),(.094,.790,.110),(.070,.744,.120),(-.070,.744,.120))]
for k in range(4): face(C_,q1[k],q2[k],q2[(k+1)%4],q1[(k+1)%4])
face(C_,*q1); face(C_,*q2[::-1])
def dente(x,y,z,h,w,r):  # fechado: triangulos() acerta o lado
    a=[ponto(x-r,y,z-r*.7,w),ponto(x+r,y,z-r*.7,w),ponto(x,y,z+r*.9,w)]; t=ponto(x*1.02,y+h,z-.002,w)
    for i,j in((0,1),(1,2),(2,0)): face("osso",a[i],a[j],t)
    face("osso",*a[::-1])
for x,h,r in((.078,.050,.017),(-.100,.040,.015),(.022,.022,.011),(-.040,.026,.012)): dente(x,.812,.196-abs(x)*.62,h,"mandibula",r)
for x,h,r in((.112,-.026,.012),(-.060,-.022,.011)): dente(x,.846,.186-abs(x)*.62,h,"cabeca",r)
# nariz: comprido, caído na ponta, com as ventas
galho([(0,.985,.150),(0,.938,.196),(0,.912,.262),(0,.884,.322),(0,.852,.352)],(.030,.044,.040,.034),"cabeca","nariz",6)
for s in(1,-1): galho([(s*.018,.900,.176),(s*.044,.896,.196),(s*.050,.890,.236)],(.020,.024),"cabeca","nariz",4)
# olhos grandes e saltados, de fenda; a sobrancelha é um osso à parte
def olho(s):
    em=lambda u,v,f,w="olhos": ponto(s*(.092+u*.054-f*.012),.956+v*.050+u*.010,.158-u*.030+f*.055,w)  # u pra fora, v pra cima, f pra frente
    cova=[em(u*1.28,v*1.30,-.25,"cabeca") for u,v in((-1,-.05),(-.45,-.95),(.45,-.85),(1.05,.15),(.40,.95),(-.45,.90))]
    globo=[em(u,v,-.02) for u,v in((-1,-.05),(-.45,-.95),(.45,-.85),(1.05,.15),(.40,.95),(-.45,.90))]; meio=[em(u*.52,v*.55,.42) for u,v in((-1,-.05),(-.45,-.95),(.45,-.85),(1.05,.15),(.40,.95),(-.45,.90))]
    def q(m,*i): face(m,*(i if s>0 else i[::-1]))
    for k in range(6):
        j=(k+1)%6; q(E_,cova[k],cova[j],globo[j],globo[k]); q("olho",globo[k],globo[j],meio[j],meio[k])
    q("olho",*meio)
    pup=[em(u,v,.62) for u,v in((-.30,0),(-.08,-.60),(.14,0),(-.08,.60))]; q(N_,*pup)
    q("osso",*[em(u,v,.70) for u,v in((.06,.16),(.30,.18),(.28,.44),(.06,.42))])
    # sobrancelha: grossa por dentro, sobe pra fora
    c=lambda x,y,z: ponto(s*x,y,z,"testa")
    a=[c(.022,.985,.158),c(.022,1.022,.150),c(.022,1.012,.206),c(.022,.978,.204)]; b=[c(.110,1.012,.138),c(.106,1.046,.120),c(.112,1.040,.178),c(.116,1.006,.180)]; t=c(.186,1.050,.080)
    for k in range(4): face(E_,a[k],b[k],b[(k+1)%4],a[(k+1)%4]); face(E_,b[k],t,b[(k+1)%4])
    face(E_,*a[::-1])
for s in(1,-1): olho(s)
# orelhas: concha comprida, de miolo rosa, em dois pedaços pra ponta atrasar
for l,s in(("e",1),("d",-1)):
    a_,p_="orelha_"+l,"ponta_"+l; secoes=[(0,.052,.030,a_),(.075,.074,.034,a_),(.190,.082,.026,mix(a_,p_,.45)),(.300,.056,.018,p_)]
    base=(.160,.935,-.018); d=(.935,.300,-.190); rr=[]
    for t,h,g,w in secoes:
        cx,cy,cz=[base[k]+d[k]*t for k in range(3)]; cz-=.10*t*t*4*.3
        rr.append([ponto(s*(cx-.31*v*h),cy+.95*v*h,cz+f*g,w) for v,f in((1,0),(.62,.62),(0,-.10),(-.62,.62),(-1,0),(0,-1))])
    for a,b in zip(rr,rr[1:]):
        for k,m in enumerate((P_,R_,R_,P_,P_,P_)): face(m,a[k],b[k],b[(k+1)%6],a[(k+1)%6])
    t=ponto(s*(base[0]+d[0]*.415),base[1]+d[1]*.415,-.135,p_)
    for k,m in enumerate((P_,R_,R_,P_,P_,P_)): face(m,rr[-1][k],t,rr[-1][(k+1)%6])
    face(P_,*rr[0])
# argola de osso na direita
cx,cy,cz=-.300,.905,-.050; aro=[]
for k in range(5):
    a=tau*k/5; ux,uy=cos(a),sin(a); aro.append([ponto(cx+ux*(.027+f*.010),cy+uy*(.027+f*.010),cz+g*.010,"ponta_d") for f,g in((1,0),(-.6,.9),(-.6,-.9))])
for k in range(5):
    a,b=aro[k],aro[(k+1)%5]
    for j in range(3): face("osso",a[j],b[j],b[(j+1)%3],a[(j+1)%3])
# ---------- topete: três tufos, jogados pra trás
for x,y,z,dx,h,r in((0,1.075,.005,.012,.150,.046),(.040,1.070,-.030,.050,.100,.034),(-.040,1.072,-.034,-.044,.112,.034)):
    galho([(x,y,z),(x+dx*.5,y+h*.55,z-.030),(x+dx,y+h,z-.105)],(r,r*.72),"topete","cabelo",5)
# ---------- panela do chefe: funda, de borda clara, com o cabo pra trás
pw="panela"; K=[volta(1.000,-.004,.224,.205,.205,pw),volta(.998,-.004,.252,.232,.232,pw),volta(1.030,-.004,.252,.232,.232,pw),volta(1.034,-.006,.232,.212,.212,pw),volta(1.110,-.010,.222,.202,.202,pw),volta(1.180,-.014,.160,.146,.146,pw)]
for a,b,m in zip(K,K[1:],["ferro_claro"]*3+["ferro"]*2): liga(a,b,m)
tampa(K[-1],"ferro"); liga(K[0],[ponto(*V[i],pw) for i in H[3]],"preto")
caixinha("madeira",pw,[(-.020,1.030,-.430),(.020,1.030,-.430),(.026,1.066,-.440),(-.026,1.066,-.440),(-.020,1.016,-.215),(.020,1.016,-.215),(.022,1.046,-.215),(-.022,1.046,-.215)])
# ---------- braços: ombro redondo, antebraço grosso, mão grande
def mao(l,s,fecha):
    w="mao_"+l; x0,y0,z0=s*.230,.352,.016
    a=[ponto(x0+s*x,y0+y,z0+z,w) for x,y,z in((-.026,.040,-.030),(.026,.040,-.030),(.030,.040,.034),(-.026,.040,.036))]
    b=[ponto(x0+s*x,y0+y,z0+z,w) for x,y,z in((-.036,.002,-.042),(.036,.002,-.042),(.040,0,.048),(-.036,0,.050))]
    c=[ponto(x0+s*x,y0+y,z0+z,w) for x,y,z in((-.030,-.036,-.036),(.030,-.036,-.036),(.032,-.038,.042),(-.030,-.038,.044))]
    for p,q in((a,b),(b,c)):
        for k in range(4): face(C_,p[k],p[(k+1)%4],q[(k+1)%4],q[k])
    face(C_,*a[::-1]); face(C_,*c)
    galho([(x0-s*.024,y0+.014,z0+.030),(x0-s*.050,y0-.006,z0+.052),(x0-s*(.030 if fecha else .058),y0-.034,z0+.066)],(.017,.016),w,C_,4)  # polegar
    for k,zz in enumerate((-.026,.004,.034)):  # três dedos
        if fecha: galho([(x0+s*.026,y0-.026,z0+zz),(x0+s*.006,y0-.056,z0+zz+.004),(x0-s*.034,y0-.040,z0+zz+.006)],(.017,.017),w,C_,4)
        else: galho([(x0+s*.004,y0-.028,z0+zz),(x0+s*.012,y0-.062,z0+zz*1.25),(x0+s*.002,y0-.098,z0+zz*1.45+.008)],(.017,.015),w,C_,4)
for l,s in(("e",1),("d",-1)):
    br,an,ma="braco_"+l,"ante_"+l,"mao_"+l
    tubo([(s*.108,.700,-.006),(s*.146,.690,-.006),(s*.172,.628,-.008),(s*.190,.560,-.014),(s*.198,.520,-.018),(s*.210,.465,-.010),(s*.224,.405,.006),(s*.229,.372,.014)],
     [(.036,.050),(.062,.066),(.060,.064),(.049,.051),(.046,.048),(.053,.056),(.038,.041),(.032,.034)],
     [mix("peito",br,.3),mix("peito",br,.7),br,br,mix(br,an,.5),an,mix(an,ma,.35),ma],[P_,P_,P_,P_,P_,P_,[P_,P_,C_,C_,P_,P_]],n=6)
    mao(l,s,l=="d")
# ---------- pernas curtas e tortas, de pé grande
def pe(l,s):
    w,d="pe_"+l,"dedos_"+l; x0=s*.104
    A=[ponto(x0+s*x,y,z,w) for x,y,z in((-.036,.076,-.066),(.038,.076,-.066),(.046,0,-.078),(-.044,0,-.078))]
    B=[ponto(x0+s*x,y,z,w) for x,y,z in((-.044,.082,.010),(.050,.082,.008),(.062,0,.012),(-.052,0,.014))]
    C=[ponto(x0+s*x,y,z,mix(w,d,.5)) for x,y,z in((-.050,.054,.072),(.062,.054,.066),(.076,0,.070),(-.056,0,.078))]
    D=[ponto(x0+s*x,y,z,d) for x,y,z in((-.046,.040,.104),(.060,.040,.096),(.070,0,.100),(-.052,0,.110))]
    for a,b in((A,B),(B,C),(C,D)):
        for k in range(4): face(E_,a[k],b[k],b[(k+1)%4],a[(k+1)%4])
    face(E_,*A); face(E_,*D[::-1])
    for x,z,r in((-.032,.150,.027),(.008,.158,.025),(.046,.142,.023)): galho([(x0+s*x*.95,.024,.088),(x0+s*x*1.05,.026,z-.022),(x0+s*x*1.15,.010,z+.014)],(r,r*.92),d,E_,5)
for l,s in(("e",1),("d",-1)):
    cx,ca,p="coxa_"+l,"canela_"+l,"pe_"+l
    tubo([(s*.074,.385,-.002),(s*.090,.325,.002),(s*.100,.255,.012),(s*.104,.206,.018),(s*.104,.150,.0),(s*.103,.100,-.016),(s*.103,.056,-.022)],
     [(.062,.070),(.078,.086),(.068,.074),(.058,.062),(.056,.062),(.044,.047),(.044,.046)],
     [mix("quadril",cx,.35),cx,cx,mix(cx,ca,.5),ca,mix(ca,p,.4),p],[P_]*6,n=6)
    pe(l,s)
# ---------- armas: nascem de pé na mão, e a pose é que vira
hx,hy,hz=O["faca"][1]
galho([(hx,hy-.085,hz),(hx,hy-.05,hz),(hx,hy+.045,hz)],(.022,.026,.024),"faca","pano_escuro",5,bico=False)
L=[[ponto(hx+x,hy+y,hz+z,"faca") for x,z in((-g,a),(0,a-.012),(g,a),(g*.5,b),(-g*.5,b))] for y,a,b,g in((.040,-.034,.036,.015),(.120,-.050,.034,.014),(.210,-.052,.026,.012),(.300,-.030,.034,.008))]
for a,b in zip(L,L[1:]):
    for k in range(5): face("osso",a[k],b[k],b[(k+1)%5],a[(k+1)%5])
t=ponto(hx,hy+.385,hz+.044,"faca")
for k in range(5): face("osso",L[-1][k],t,L[-1][(k+1)%5])
face("osso",*L[0])
galho([(hx,hy-.105,hz),(hx,hy+.05,hz),(hx+.004,hy+.22,hz+.004),(hx,hy+.34,hz),(hx-.004,hy+.43,hz-.004),(hx,hy+.465,hz)],(.022,.028,.052,.076,.066,.034),"porrete","madeira",7,bico=False)
for x,y,z,dx,dz in((0,.345,.055,0,.085),(.058,.300,0,.085,0),(-.055,.385,0,-.080,0),(0,.300,-.055,0,-.080)): galho([(hx+x,hy+y,hz+z),(hx+x+dx,hy+y+.012,hz+z+dz)],(.021,),"porrete","osso",4)

if __name__ == "__main__":
    grava("goblin")
