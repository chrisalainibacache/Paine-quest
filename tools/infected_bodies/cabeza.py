# cabeza.py <tipo> [tamaño]: pinta la cabeza infectada (y el pelo suelto) de cualquier Rocketbox. Todo en el espacio del obrero (Q).
import numpy as np, sys, time, glob
from PIL import Image
from scipy.ndimage import gaussian_filter
import azar; from tipos import T as TT, RB
t_=sys.argv[1]; C_=TT[t_]; azar.OFF=C_['sem']+50
from raster import *; from pintura import *; import corte
S=int(sys.argv[2]) if len(sys.argv)>2 else 2048; t0=time.time(); D='/home/user/work/inf/'+t_+'/'; TX=RB+C_['src']+'/Textures/'+C_['pre']+'_'
ab=lambda p,m='RGB': np.asarray(Image.open(p).convert(m).resize((S,S),Image.LANCZOS)).astype('f4')/255
z=np.load(D+'base.npz'); m,pos,nor,esc,ex=raster(z,1,S,np.concatenate([z['Q'],z['G'],z['I'][:,None,None].repeat(3,1)],-1)); O=ab(glob.glob(TX+'head_color*.tga')[0]); n0=ab(TX+'head_normal.tga'); yy,xx=np.mgrid[0:S,0:S]*2048./S; k48=2048/S
ao=np.asarray(Image.open(D+'ao1.png').convert('L').resize((S,S),Image.BICUBIC)).astype('f4')/255; ga=lambda a,r: gaussian_filter(a,(r/k48,r/k48,0) if a.ndim==3 else r/k48); GR=np.array([.3,.5,.2])
idx=np.nonzero(m); P,N=ex[idx][:,:3],nor[idx]*np.array([C_['esp'],1,1]); isl=np.round(ex[idx][:,7]).astype(int); x,y,zz=P.T; X,Y=xx[idx],yy[idx]; CA=set(C_['cara']); W0=lambda c: np.full(len(P),c,'f4')
ojo=ex[idx][:,5]>.5; boca=((X<430)&(Y>1180)|((X<720)&(Y>1650)))&~ojo; gorra=np.isin(isl,C_.get('gorra',[])); piel_uv=~(ojo|boca|gorra); L=Capa(O[idx],P,N)
if C_.get('casco_marca'):   # la marca del casco en la frente: se iguala con la piel de abajo (igual que en el obrero)
    from scipy.ndimage import gaussian_filter1d
    L0=ga(O.mean(2),2.5); a,b=int(405/k48),int(530/k48); g_=L0[a+5:b+5]-L0[a-5:b-5]; fila=a+np.argmax(np.where((yy[a:b]>415)&(yy[a:b]<np.where(np.abs(xx[a:b]-1024)<330,480,505)),g_,-1),0); fila=gaussian_filter1d(np.median(np.stack([np.roll(fila,i) for i in range(-4,5)]),0).astype(float),3); cols=np.arange(S)
    arr=np.stack([O[np.clip((fila-12-i).astype(int),0,S-1),cols] for i in range(0,16,3)]).mean(0); aba=np.stack([O[np.clip((fila+9+i).astype(int),0,S-1),cols] for i in range(0,16,3)]).mean(0); rz=gaussian_filter1d(np.clip(aba/np.maximum(arr,.05),1,1.75),40/k48,axis=0); w=paso(4,-4,yy/k48-fila[None])*np.where(yy<330,paso(150,330,yy),1); O=O*(1+(rz[None]-1)*w[...,None]); f_=yy/k48-fila[None]; h_=int(10/k48); r1=np.clip((fila-h_-2).astype(int),0,S-1); r2=np.clip((fila+h_+2).astype(int),0,S-1); u_=np.clip((f_+h_)/(2*h_),0,1)[...,None]; B1=ga(O,3.0); O=np.clip(np.where((abs(f_)<=h_)[...,None],B1[r1,cols][None]*(1-u_)+B1[r2,cols][None]*u_,O),0,1); L.C=O[idx].astype('f4')
# --- piel sana: su tono se empareja al del obrero, venga de quien venga
cara_=piel_uv&(y<-.06)&(zz<1.70)&(zz>1.60); lumO=O@GR; med=np.median(lumO[idx][cara_]); print('piel',np.median(O[idx][cara_],0).round(2)); lum=lumO[idx]; suave=ga(lumO,22)[idx]
# --- dónde hay pelo
modo=C_['pelo']; alto=np.abs(lumO-ga(lumO,4)); ener=ga(alto,14)[idx]/np.maximum(suave,.08); osc=1-paso(.45,.68,ga(O.mean(2),6)[idx]/med)
if modo==0: pelo=W0(0)
elif modo==1: pelo=osc
else: pelo=np.maximum(osc,paso(C_.get('en0',.030),C_.get('en1',.045),ener))
frente=(y<-.045)&(abs(x)<.062)&(zz<C_.get('linea',1.745)); pi=C_.get('piso',1.60); pelo=np.maximum(pelo,paso(.0,.02,y)*paso(1.665,1.69,zz)) if modo==2 else pelo; pelo=np.where(np.isin(isl,C_.get('pelo_islas',[])),1,pelo*paso(pi,pi+.05,zz)*(~frente))*piel_uv; nac=paso(-.02,-.05,y)*paso(1.76,1.73,zz); pelo=np.where(np.isin(isl,C_.get('pelo_islas',[])),pelo,pelo*np.where(modo==2,1-nac*(abs(x)<.058),1))
# --- piel muerta
det=np.clip(lum/np.maximum(suave,.05),.45,1.5)**1.35; vol=np.clip(suave/med,.55,1.25)**.55
T,n3=piel_muerta(P,1); livor=paso(1.60,1.50,zz)*.45; T=mez(T,np.array([.41,.33,.36]),livor); T=T*np.array(C_.get('piel_tono',(1,1,1)))
C=T*det[:,None]*vol[:,None]; C=C*.82+np.clip(L.C/np.maximum(med,.2)*.62,0,1)*.18*np.array([.82,.88,.88]); mch=corte.mechones(P,4)
if modo==1: ph=np.clip(L.C*1.25+.012,0,1)*np.array([.62,.57,.52])*(.45+.9*mch)[:,None]*np.minimum(1,.17/np.maximum(lum,.02))[:,None]
else: ph=L.C**1.15*np.array([.50,.47,.45])*(.55+.6*mch)[:,None]*np.clip(det,.5,1.6)[:,None]
C=mez(C,ph,pelo); L.h+=pelo*(mch-.5)*(.0014 if modo==1 else .0006)+pelo*(det-1)*.0008
C*=(1-.16*paso(.58,.80,fbm(P*110,9,4))*(1-pelo))[:,None]
rv=paso(.42,.60,fbm(P*16,14,3)); zona=np.clip(np.maximum(paso(1.60,1.55,zz),np.maximum(paso(.040,.062,abs(x))*(zz>1.62)*.9,paso(1.715,1.74,zz)*.8)),0,1); ve=venas(P,62,60)*zona*(.35+.65*rv)*(1-pelo); C=mez(C,np.array([.17,.135,.21]),ve*.42); L.h+=ve*.0004
for s in (1,-1):
    e=np.array([s*.032,-.110,1.686]); d=np.linalg.norm((P-e)/np.array([1.35,1.2,.95]),axis=1); q=np.exp(-(d/.0165)**2)*(1.12 if s>0 else 1.0); C=C*(1-np.clip(q,0,1)[:,None]*np.array([.62,.80,.72])); q2=np.exp(-((d-.021)/.007)**2)*.35; C=C*(1-q2[:,None]*np.array([.35,.55,.42]))
C*=(1-.45*mancha(P,(0,-.142,1.640),.012,4,.7,60))[:,None]; lab=np.exp(-(((zz-1.6125)/.0135)**2+(x/.030)**2)**2)*(y<-.10); C=mez(C,C*np.array([.45,.30,.34]),lab*.8); gri=1-paso(0,.05,abs(fbm(P*np.array([420,420,60]),15,2)-.5)); C*=(1-.55*gri*lab)[:,None]; L.h-=gri*lab*.0006
L.C=np.where(piel_uv[:,None],C,L.C).astype('f4'); L.R=np.where(piel_uv,.62+.18*n3,.4).astype('f4'); L.R=np.where(pelo>.5,.72,L.R); L.h=np.where(piel_uv,L.h+(fbm(P*420,21,2)-.5)*.00025,0)
if gorra.any(): import tela; tela.gorra(L,gorra,ga(lumO,7)[idx],suave,P)
# --- heridas
libre=W0(1); pu=lambda s: np.where(piel_uv,s,1)
if 'mejilla' in CA:
    s=dist(P,(-.058,-.070,1.640),.024,31,.55,48,(1,1,1.25)); s=np.where(y<-.02,pu(s),1); herida(L,s,.0042,(-.15,-.35,1),2)
if 'labios' in CA:   # sin labios de un lado: se ven encía y dientes
    s=dist(P,(.026,-.122,1.610),.021,36,.55,60,(1.25,1,.80)); s=np.where(y<-.06,pu(s),1); herida(L,s,.0030,(1,0,.2),8,.9); dz=abs(zz-1.6115); fil=paso(.0085,.0070,dz)*(s<-.003)*(x<.045); jun=paso(.0002,.0011,abs(((x+.0008*np.sign(zz-1.6115))/.0062+.5)%1-.5)*.0062)*paso(.0002,.0009,dz)
    dc=np.array([.60,.50,.31])*(.55+.55*fbm(P*170,37,3))[:,None]*(.25+.75*jun)[:,None]; L.C=mez(L.C,dc,fil*.95).astype('f4'); L.R=L.R*(1-fil)+.45*fil; L.h+=fil*(jun*.0012+.0012)
if 'cuero' in CA:
    s2=pu(dist(P,(.050,-.005,1.795),.030,32,.85,34,(.9,1.7,1))); herida(L,s2,.0025,(.3,1,.1),3,.8); L.R=np.where(s2<.004,np.maximum(L.R,.72),L.R); hs=paso(-.011,-.016,s2); C=np.array([.60,.54,.42])*(.7+.5*fbm(P*200,34,3))[:,None]; L.C=mez(L.C,C,hs*.9).astype('f4'); sut=(1-paso(0,.03,abs(fbm(P*90,35,2)-.5)))*hs; L.C*=(1-.7*sut)[:,None]; L.R=L.R*(1-hs)+.5*hs
    r=np.random.RandomState(C_['sem']+3); li=[(l,r.uniform(.0,.012),r.uniform(.03,.11),r.uniform(.0006,.0016)) for l in np.linspace(.012,.075,8)]; sangre(L,chorros(np.arctan2(x,-y)*.075,1.785-zz,li,15)*piel_uv,.35)
s3=W0(1)
if 'cuello' in CA: s3=dist(P,(.060,-.020,1.545),.036,33,.45,45,(1,1,.95)); s3=np.where(x>.012,pu(s3),1); herida(L,s3,.0055,(.25,.1,1),4,1.0,1.4,.022)
if 'rasguños' in CA:
    for i,(cx,cz,an) in enumerate(((-.030,1.728,.62),(-.021,1.725,.58),(-.012,1.722,.55),(-.050,1.655,.70),(-.042,1.650,.66))):
        if i<3 and 'solo_mejilla' in CA: continue
        l=.022 if i<3 else .026; u=(x-cx)*np.cos(an)+(zz-cz)*np.sin(an); v=-(x-cx)*np.sin(an)+(zz-cz)*np.cos(an); q=np.where((y<-.03)&piel_uv,abs(u)-(.0008*(1-(v/l)**2)+(ruido(P*170,41+i)-.5)*.0009),1); q=np.where(abs(v)<l+.002,q,1); herida(L,q,.0010,(0,0,1),6+i,.7,.6,.0018); L.R=np.where(q<.002,np.maximum(L.R,.72),L.R)
if 'ojo' in CA:   # cuenca vacía y sangre que baja
    e=np.array([-.032,-.105,1.686]); s=dist(P,e,.0135,38,.45,90,(1.25,1.6,.85)); s=pu(s); herida(L,s,.0035,(0,.3,1),9,.45,.8,.012); r=np.random.RandomState(9); li=[(-.032+d,.0,l,w) for d,l,w in ((-.010,.050,.0014),(-.002,.085,.0024),(.006,.036,.0011),(.011,.060,.0015))]; sangre(L,chorros(x,1.680-zz,li,24)*piel_uv*(y<-.05),.25)
# --- sangre
fu=C_.get('sangre',1.0); lat=np.arctan2(x,-(y+.015))*.075
bo=np.linalg.norm((P-np.array([0,-.128,1.606]))/np.array([1.25,1,.95]),axis=1); q=.031*fu*(1+1.0*(fbm(P*48,51,5)-.5)*2)-bo; emb=paso(-.004,.006,q)*piel_uv*(y<-.03); sangre(L,emb*(.45+.55*paso(.38,.62,fbm(P*90,52,3))),C_.get('seca',.55)); sm=mancha(P,(.034,-.112,1.622),.026,64,1.0,40,.009,(1.5,1.3,.62))*piel_uv*(y<-.03)*C_.get('corrida',0); sangre(L,sm*(.30+.6*paso(.40,.60,fbm(P*np.array([60,60,260]),65,3))),.25)
em2=mancha(P,(0,-.115,1.578),.028*fu,53,1.1,42,.009,(1.15,1.4,1.0))*piel_uv*(y<-.02); sangre(L,em2*(.35+.65*paso(.40,.60,fbm(P*np.array([190,190,55]),54,4)))*C_.get('menton',1.0),C_.get('seca',.6))
em3=mancha(P,(.012,-.075,1.525),.045*fu,56,1.1,30,.010)*piel_uv*(y<.0); sangre(L,em3*(.25+.6*paso(.42,.60,fbm(P*np.array([170,170,40]),57,4))),.65)
r=np.random.RandomState(C_['sem']+5); li=[(l,r.uniform(.012,.03),r.uniform(.03,.13),r.uniform(.0005,.0016)) for l in np.linspace(-.026,.028,6)+r.uniform(-.005,.005,6)]; sangre(L,chorros(lat,1.625-zz,li,3)*piel_uv*(y<.0),.4)
if 'mejilla' in CA: li=[(l,r.uniform(.0,.02),r.uniform(.04,.10),r.uniform(.0006,.0017)) for l in np.linspace(-.085,-.055,6)]; sangre(L,chorros(lat,1.625-zz,li,9)*piel_uv,.1)
if 'cuello' in CA:
    li=[(l,r.uniform(.0,.025),r.uniform(.05,.16),r.uniform(.0008,.0026)) for l in np.linspace(.018,.105,12)]; sangre(L,chorros(np.arctan2(x,-y)*.062,1.545-zz,li,12)*piel_uv,.1); sangre(L,mancha(P,(.055,-.02,1.515),.045,55,.8,35)*piel_uv*(s3>0)*.9,.25)
for s_ in (1,-1): sangre(L,chorros(x,1.641-zz,[(s_*.0065,.0,.020,.0010)],20)*piel_uv*(y<-.11),.3); sangre(L,chorros(x,1.677-zz,[(s_*.030+d,0,l,.0006) for d,l in ((-.007,.016),(.005,.030))],22+s_)*piel_uv*(y<-.07),.55)
sal=paso(.735,.77,fbm(P*330,58,2))*paso(.50,.65,fbm(P*25,59,2)); sangre(L,sal*piel_uv*.7,.6); mug=paso(.48,.70,fbm(P*32,61,4))*piel_uv; L.C=mez(L.C,L.C*np.array([.62,.55,.45]),mug*.55).astype('f4')
sp=mancha(P,(.055,.03,1.74),.05,62,1.1,26,.012)*pelo; sangre(L,sp*(.35+.55*paso(.4,.6,fbm(P*np.array([160,160,50]),63,3))),.6)
# --- boca y ojos
cb=L.C[boca]; d=paso(.33,.50,cb.mean(1)); pb=P[boca]; nb=fbm(pb*150,70,3); cb=cb*np.array([.20,.09,.09]); dt=np.array([.60,.49,.29])*(.55+.7*nb)[:,None]; cb=mez(cb,dt,d); cb=mez(cb,np.array([.085,.008,.008]),paso(.46,.62,fbm(pb*95,71,3))*.8); L.C[boca]=cb; L.R[boca]=.80; metal=W0(0); metal[boca]=1-d; L.h[boca]=0
E=O[idx][ojo]; ux,uy=X[ojo],Y[ojo]; om=np.zeros((S,S),bool); om[idx]=ojo; lu=ga(lumO,1.5); os_=om&(lu<.16); cx,cy=np.median(xx[os_]),np.median(yy[os_]); rr=np.hypot(ux-cx,uy-cy); print('iris',cx.round(),cy.round(),os_.sum())
ang=np.arctan2(uy-cy,ux-cx); q=np.stack([np.cos(ang)*3,np.sin(ang)*3,rr*.06],1); vs=1-paso(0,.045,abs(fbm(q+np.stack([rr*.03]*3,1),80,3)-.5)); esc_=np.array([.86,.82,.68])*(.8+.25*fbm(q*2,81,3))[:,None]; esc_=mez(esc_,np.array([.45,.06,.05]),vs*paso(34,70,rr)*.85); esc_=mez(esc_,np.array([.38,.08,.06]),paso(55,110,rr)*.75)
IR=36.; iris=E.mean(1)[:,None]*np.array([.75,.80,.80])*.6+np.array([.62,.67,.66])*.66; pup=paso(15,10,rr); iris=mez(iris,np.array([.25,.28,.29]),pup*.75); iris=iris*(1-.45*paso(IR-9,IR,rr))[:,None]; iris=mez(iris,np.array([.74,.76,.72]),paso(.42,.62,fbm(q*1.4,83,2))*.35); oc=mez(iris,esc_,paso(IR-2,IR+3,rr))
L.R[ojo]=.10; L.h[ojo]=0; vacio=(x[ojo]<0)&('ojo' in CA); oc=np.where(vacio[:,None],np.array([.035,.004,.004]),oc); L.C[ojo]=oc; L.R[ojo]=np.where(vacio,.75,.10); metal[ojo]=vacio*1.
if 'final' in C_: C_['final'](L,P,N,dict(piel=piel_uv,pelo=pelo,ojo=ojo,boca=boca,cabeza=True))
if C_.get('vivo'):   # una persona viva: su cara de siempre, cansada y con hollín; la pintura de muerto queda aparte, para cuando muere
    muerto=L.C.copy(); vi=O[idx].copy(); hol=paso(.50,.74,fbm(P*24,301,5))*piel_uv*.30; vi=mez(vi*np.array([.93,.90,.88]),np.array([.16,.13,.11]),hol*.6)
    for s_ in (1,-1): d=np.linalg.norm((P-np.array([s_*.032,-.110,1.676]))/np.array([1.4,1.2,.8]),axis=1); vi*=(1-np.exp(-(d/.014)**2)[:,None]*np.array([.16,.24,.20])*piel_uv[:,None])
    L.C=vi.astype('f4'); L.h[:]=0; L.R=np.where(piel_uv,.52,np.where(ojo,.12,.45)).astype('f4'); metal[:]=0
# --- a la textura
H=np.zeros((S,S),'f4'); H[idx]=L.h; gx,gy=normal_de(H,m,esc,1.0); lim=1.6; NN=sumar_normal(n0,np.clip(gx,-lim,lim),np.clip(gy,-lim,lim)); A=np.zeros((S,S,3),'f4'); A[idx]=L.C; bo_=np.zeros((S,S),bool); bo_[idx]=boca|ojo; A*=np.where(bo_,.75+.25*ao,.42+.58*ao)[...,None]; RR=np.full((S,S),.8,'f4'); RR[idx]=np.clip(L.R,.05,1); f=relleno(m)
for n,a in (('color',A),('normal',NN)): Image.fromarray((np.clip(a[f[0],f[1]],0,1)*255+.5).astype('u1')).save(D+'cabeza_%s.png'%n)
if C_.get('vivo'): A2=np.zeros((S,S,3),'f4'); A2[idx]=muerto; A2*=np.where(bo_,.75+.25*ao,.42+.58*ao)[...,None]; Image.fromarray((np.clip(A2[f[0],f[1]],0,1)*255+.5).astype('u1')).save(D+'cabeza_muerto.png')
MT=np.zeros((S,S),'f4'); MT[idx]=metal; o=np.zeros((S,S,3),'f4'); o[...,0]=1; o[...,1]=RR[f[0],f[1]]; o[...,2]=MT[f[0],f[1]]; Image.fromarray((o*255).astype('u1')).save(D+'cabeza_rug.png')   # metal=1 en la boca y la cuenca: el negro no devuelve luz
db=np.zeros((S,S,3),'f4'); db[idx]=np.stack([pelo,gorra*1.,piel_uv*.4],1); Image.fromarray((db*255).astype('u1')).resize((512,512)).save(D+'dbg_cabeza.png')
g=glob.glob(TX+'opacity_color*.tga')
if g and 'opacity' not in str(C_.get('quitar','')):
    op=ab(g[0],'RGBA'); c=op[...,:3]; l=c@GR; b=ga(c,20); n=np.stack([xx,yy,xx*0],-1).reshape(-1,3)/2048; c=(c**1.15*np.array([.50,.47,.45] if modo==2 else [.85,.80,.75]))*(.62+.75*fbm(n*9,65,4).reshape(S,S))[...,None]; sg=paso(.60,.74,fbm(n*7,66,4)).reshape(S,S)*.7; c=c*(1-sg[...,None])+np.array([.16,.018,.016])*(.3+l)[...,None]*sg[...,None]; pz=op[...,3]*(1-paso(.66,.72,fbm(n*np.array([26,26,1]),67,3)).reshape(S,S)*C_.get('ralo',.6)); Image.fromarray((np.clip(np.dstack([c,pz]),0,1)*255).astype('u1')).save(D+'pelo.png')
g=glob.glob(TX+'helmet_color*.tga')
if g and '_helmet' not in C_.get('quitar',[]):   # casco: abollado, tiznado y con sangre; el escudo sin número ni letras
    c=ab(g[0]); xy=np.stack([xx,yy,xx*0],-1).reshape(-1,3)/2048; l=c@GR; es=(xx>.735*2048)&(yy>.72*2048)&(yy<.965*2048); c=np.where(es[...,None],np.array([.10,.035,.028])*(.6+.9*fbm(xy*20,90,4).reshape(S,S))[...,None],c); l=c@GR; c=(l[...,None]+(c-l[...,None])*.80)*.80; ti=paso(.46,.66,fbm(xy*7,91,5)).reshape(S,S); c=c*(1-.62*ti[...,None]); ra=(1-paso(0,.02,abs(fbm(xy*np.array([30,8,1]),92,3)-.5))).reshape(S,S)*paso(.55,.65,fbm(xy*9,93,3)).reshape(S,S); c=c*(1-.5*ra[...,None]); sg=paso(.60,.66,fbm(xy*9,94,5)).reshape(S,S)*(yy>900); c=c*(1-sg[...,None]*.85)+np.array([.15,.018,.016])*sg[...,None]*.8
    nn_=ab(TX+'helmet_normal.tga'); nn_=np.where(es[...,None],np.array([.5,.5,1.]),nn_); Image.fromarray((np.clip(c,0,1)*255).astype('u1')).save(D+'casco_color.png'); Image.fromarray((np.clip(nn_,0,1)*255).astype('u1')).save(D+'casco_normal.png'); o=np.zeros((S,S,3),'f4'); o[...,0]=1; o[...,1]=.55+.3*ti-.05*sg; Image.fromarray((np.clip(o,0,1)*255).astype('u1')).save(D+'casco_rug.png')
print('cabeza',t_,round(time.time()-t0,1),'s')
