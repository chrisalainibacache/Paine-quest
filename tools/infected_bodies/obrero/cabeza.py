import numpy as np, sys, time
from PIL import Image
from scipy.ndimage import gaussian_filter, gaussian_filter1d
from raster import *; from pintura import *
S=int(sys.argv[1]) if len(sys.argv)>1 else 2048; t0=time.time(); D='/home/user/work/obrero/'; RB='/home/user/work/rb/m107_'
ab=lambda p: np.asarray(Image.open(p).convert('RGB').resize((S,S),Image.LANCZOS)).astype('f4')/255
z=np.load(D+'base.npz'); hu=np.load(D+'huesos.npz'); m,pos,nor,esc=raster(z,1,S); O=ab(RB+'head_color.tga'); n0=ab(RB+'head_normal.tga'); yy,xx=np.mgrid[0:S,0:S]*2048./S
ao=np.asarray(Image.open(D+'ao_cabeza.png').convert('L').resize((S,S),Image.BICUBIC)).astype('f4')/255
# --- 1. la marca del casco en la frente: se iguala con la piel de abajo
k2048=2048/S; ga=lambda a,r: gaussian_filter(a,(r/k2048,r/k2048,0) if a.ndim==3 else r/k2048)
L0=ga(O.mean(2),2.5); a,b=int(405/k2048),int(530/k2048); g=L0[a+5:b+5]-L0[a-5:b-5]; fila=a+np.argmax(np.where((yy[a:b]>447)&(yy[a:b]<np.where(np.abs(xx[a:b]-1024)<330,480,500)),g,-1),0); fila=gaussian_filter1d(np.median(np.stack([np.roll(fila,i) for i in range(-4,5)]),0).astype(float),3)
cols=np.arange(S); arr=np.stack([O[np.clip((fila-12-i).astype(int),0,S-1),cols] for i in range(0,16,3)]).mean(0); aba=np.stack([O[np.clip((fila+9+i).astype(int),0,S-1),cols] for i in range(0,16,3)]).mean(0)
rz=gaussian_filter1d(np.clip(aba/np.maximum(arr,.05),1,1.75),40/k2048,axis=0); arriba=paso(4,-4,yy/k2048-fila[None])*1.0
piel_ori=paso(.30,.42,ga(O.mean(2),5)); hacia=paso(230,330,yy); w=arriba*np.where(yy<330,hacia,1)*np.maximum(piel_ori,.35); O=O*(1+(rz[None]-1)*w[...,None])
# costura: se rehace la franja con lo de arriba y lo de abajo
f_=yy/k2048-fila[None]; h_=int(9/k2048); r1=np.clip((fila-h_-2).astype(int),0,S-1); r2=np.clip((fila+h_+2).astype(int),0,S-1); u_=np.clip((f_+h_)/(2*h_),0,1)[...,None]; B1=ga(O,3.0)
det_=np.take_along_axis(O-B1,np.clip((yy/k2048+2.2*h_).astype(int),0,S-1)[...,None].repeat(3,2),0); O=np.where((abs(f_)<=h_)[...,None],B1[r1,cols][None]*(1-u_)+B1[r2,cols][None]*u_+det_,O)
O=np.clip(O,0,1)
idx=np.nonzero(m); P,N=pos[idx],nor[idx]; L=Capa(O[idx],P,N); x,y,zz=P.T
interior=((xx<720)&(yy>1180))[idx]; ojo=interior&((xx>400)&(yy>1700))[idx]; boca=interior&~ojo; piel_uv=~interior
lum=(O@np.array([.3,.5,.2]))[idx]; suave=ga(O@np.array([.3,.5,.2]),22)[idx]; pelo=(1-paso(.27,.40,ga(O.mean(2),6)[idx]))*paso(1.625,1.715,zz+.012*(fbm(P*60,91,3)-.5))*piel_uv; pelo=pelo*(1-paso(-.045,-.06,y)*paso(.066,.058,abs(x))*paso(1.752,1.742,zz))
# --- 2. piel muerta
det=np.clip(lum/np.maximum(suave,.05),.45,1.5)**1.35; vol=np.clip(suave/.62,.55,1.25)**.55
T,n3=piel_muerta(P,1)
livor=paso(1.60,1.50,zz)*.45; T=mez(T,np.array([.41,.33,.36]),livor)
C=T*det[:,None]*vol[:,None]; C=C*.80+L.C*.20*np.array([.82,.88,.88]); 
import corte; mch=corte.mechones(P,4); ph=L.C*np.array([.62,.57,.52])*(.35+1.0*mch)[:,None]; C=mez(C,ph,pelo); L.h+=pelo*(mch-.5)*.0016+pelo*(det-1)*.0006
# manchas de putrefacción chicas y poros sucios
C*=(1-.16*paso(.58,.80,fbm(P*110,9,4))*(1-pelo))[:,None]
# venas
rv=paso(.42,.60,fbm(P*16,14,3)); zona=np.clip(np.maximum(paso(1.60,1.55,zz),np.maximum(paso(.040,.062,abs(x))*(zz>1.62)*.9,paso(1.715,1.74,zz)*.8)),0,1); ve=venas(P,62,60)*zona*(.35+.65*rv)*(1-pelo)
C=mez(C,np.array([.17,.135,.21]),ve*.42); L.h+=ve*.0004
# ojeras hundidas y párpados
for s in (1,-1):
    e=np.array([s*.032,-.110,1.686]); d=np.linalg.norm((P-e)/np.array([1.35,1.2,.95]),axis=1); q=np.exp(-(d/.0165)**2)*(1.12 if s>0 else 1.0); C=C*(1-np.clip(q,0,1)[:,None]*np.array([.62,.80,.72])); q2=np.exp(-((d-.021)/.007)**2)*.35; C=C*(1-q2[:,None]*np.array([.35,.55,.42]))
# nariz, orejas y labios necrosados
C*=(1-.45*mancha(P,(0,-.142,1.640),.012,4,.7,60)*piel_uv)[:,None]
lab=np.exp(-(((zz-1.6125)/.0135)**2+(x/.030)**2)**2)*(y<-.10)*piel_uv; C=mez(C,C*np.array([.45,.30,.34]),lab*.8); gri=1-paso(0,.05,abs(fbm(P*np.array([420,420,60]),15,2)-.5)); C*=(1-.55*gri*lab)[:,None]; L.h-=gri*lab*.0006
L.C=np.where(piel_uv[:,None],C,L.C).astype('f4'); L.R=np.where(piel_uv,.62+.18*n3,.4).astype('f4'); L.R=np.where(pelo>.5,.70,L.R)
L.h+=(fbm(P*420,21,2)-.5)*.00025*piel_uv
# --- 3. heridas
s=dist(P,(-.058,-.070,1.640),.024,31,.55,48,(1,1,1.25)); s=np.where(piel_uv,s,1); s=np.where((P@np.array([.0,1,0]))<-.02,s,1)      # mejilla derecha arrancada
herida(L,s,.0042,(-.15,-.35,1),2)
s2=dist(P,(.050,-.005,1.795),.030,32,.85,34,(.9,1.7,1)); s2=np.where(piel_uv,s2,1); herida(L,s2,.0025,(.3,1,.1),3,.8); L.R=np.where(s2<.004,np.maximum(L.R,.72),L.R)               # cuero cabelludo
hs=paso(-.011,-.016,s2); C=np.array([.60,.54,.42])*(.7+.5*fbm(P*200,34,3))[:,None]; L.C=mez(L.C,C,hs*.9).astype('f4'); sut=(1-paso(0,.03,abs(fbm(P*90,35,2)-.5)))*hs; L.C*=(1-.7*sut)[:,None]; L.R=L.R*(1-hs)+.5*hs   # hueso
s3=dist(P,(.060,-.020,1.545),.036,33,.45,45,(1,1,.95)); s3=np.where(piel_uv&(x>.012),s3,1); herida(L,s3,.0055,(.25,.1,1),4,1.0,1.4,.022)   # mordida del cuello
# rasguños en la frente
for i,(cx,cz,an) in enumerate(((-.020,1.745,.55),(-.012,1.742,.52),(-.004,1.741,.50))):
    u=(x-cx)*np.cos(an)+(zz-cz)*np.sin(an); v=-(x-cx)*np.sin(an)+(zz-cz)*np.cos(an); q=np.where((y<-.03)&piel_uv,abs(u)-(.0007*(1-(v/.022)**2)+(ruido(P*500,41+i)-.5)*.0007),1); q=np.where(abs(v)<.024,q,1); herida(L,q,.0010,(0,0,1),6+i,.7,.6,.0018); L.R=np.where(q<.002,np.maximum(L.R,.72),L.R)
# --- 4. sangre
fi=np.arctan2(x,-(y+.015)); lat=fi*.075; baja=1.625-zz
bo=np.linalg.norm((P-np.array([0,-.128,1.606]))/np.array([1.25,1,.95]),axis=1); q=.034*(1+1.0*(fbm(P*48,51,5)-.5)*2)-bo; emb=paso(-.004,.006,q)*piel_uv*(y<-.03); sangre(L,emb*(.45+.55*paso(.38,.62,fbm(P*90,52,3))),.55)
q=np.array([0,-.115,1.578]); em2=mancha(P,q,.030,53,1.1,42,.009,(1.15,1.4,1.0))*piel_uv*(y<-.02); sangre(L,em2*(.35+.65*paso(.40,.60,fbm(P*np.array([190,190,55]),54,4))),.6)
em3=mancha(P,(.012,-.075,1.525),.045,56,1.1,30,.010)*piel_uv*(y<.0); sangre(L,em3*(.25+.6*paso(.42,.60,fbm(P*np.array([170,170,40]),57,4))),.65)
r=np.random.RandomState(5); li=[(l,r.uniform(.012,.03),r.uniform(.03,.13),r.uniform(.0005,.0016)) for l in np.linspace(-.026,.028,6)+r.uniform(-.005,.005,6)]; sangre(L,chorros(lat,baja,li,3)*piel_uv*(y<.0),.4)
li=[(l,r.uniform(.0,.02),r.uniform(.04,.10),r.uniform(.0006,.0017)) for l in np.linspace(-.085,-.055,6)]; sangre(L,chorros(lat,1.625-zz,li,9)*piel_uv,.1)       # bajo la mejilla
fc=np.arctan2(x,-(y+.0)); li=[(l,r.uniform(.0,.025),r.uniform(.05,.16),r.uniform(.0008,.0026)) for l in np.linspace(.018,.105,12)]; sangre(L,chorros(fc*.062,1.545-zz,li,12)*piel_uv,.1)
sangre(L,mancha(P,(.055,-.02,1.515),.045,55,.8,35)*piel_uv*(s3>0)*.9,.25)
li=[(l,r.uniform(.0,.012),r.uniform(.03,.11),r.uniform(.0006,.0016)) for l in np.linspace(.012,.075,8)]; sangre(L,chorros(np.arctan2(x,-(y-.0))*.075,1.785-zz,li,15)*piel_uv,.35)   # del cuero cabelludo
for s_ in (1,-1): li=[(s_*.0065,.0,.020,.0010)]; sangre(L,chorros(x,1.641-zz,li,20)*piel_uv*(y<-.11),.3)
for s_ in (1,-1): li=[(s_*.030+d,0,l,.0006) for d,l in ((-.007,.016),(.005,.030))]; sangre(L,chorros(x,1.677-zz,li,22+s_)*piel_uv*(y<-.07),.55)
sal=paso(.735,.77,fbm(P*330,58,2))*paso(.50,.65,fbm(P*25,59,2)); sangre(L,sal*piel_uv*.7,.6)
mug=paso(.48,.70,fbm(P*32,61,4))*piel_uv; L.C=mez(L.C,L.C*np.array([.62,.55,.45]),mug*.55).astype('f4')
# --- 5. dientes, boca y ojos
cb=L.C[boca]; d=paso(.45,.62,cb.mean(1)); pb=P[boca]; nb=fbm(pb*150,70,3); cb=cb*np.array([.20,.09,.09]); dt=np.array([.60,.49,.29])*(.55+.7*nb)[:,None]; cb=mez(cb,dt,d); cb=mez(cb,np.array([.085,.008,.008]),paso(.46,.62,fbm(pb*95,71,3))*.8); L.C[boca]=cb; L.R[boca]=.80; metal=np.zeros(len(P),'f4'); metal[boca]=1-d
E=O[idx][ojo]; ux,uy=xx[idx][ojo],yy[idx][ojo]; lu=ga(O.mean(2),1.5)
reg=(xx>430)&(xx<640)&(yy>1800)&(yy<2010); osc=np.where(reg&(lu<.16),1,0); cy,cx=(yy*osc).sum()/max(osc.sum(),1),(xx*osc).sum()/max(osc.sum(),1); rr=np.hypot(ux-cx,uy-cy); print('iris',cx,cy,osc.sum())
ang=np.arctan2(uy-cy,ux-cx); q=np.stack([np.cos(ang)*3,np.sin(ang)*3,rr*.06],1); vs=1-paso(0,.045,abs(fbm(q+np.stack([rr*.03]*3,1),80,3)-.5)); 
esc_=np.array([.86,.82,.68])*(.8+.25*fbm(q*2,81,3))[:,None]; esc_=mez(esc_,np.array([.45,.06,.05]),vs*paso(34,70,rr)*.85); esc_=mez(esc_,np.array([.38,.08,.06]),paso(55,110,rr)*.75)
IR=36.; iris=E.mean(1)[:,None]*np.array([.75,.80,.80])*.6+np.array([.62,.67,.66])*.66; pup=paso(15,10,rr); iris=mez(iris,np.array([.25,.28,.29]),pup*.75); iris=iris*(1-.45*paso(IR-9,IR,rr))[:,None]; iris=mez(iris,np.array([.74,.76,.72]),paso(.42,.62,fbm(q*1.4,83,2))*.35)
L.C[ojo]=mez(iris,esc_,paso(IR-2,IR+3,rr)); L.R[ojo]=.08; L.h[ojo]=0
# --- 6. a la textura
H=np.zeros((S,S),'f4'); H[idx]=L.h; gx,gy=normal_de(H,m,esc,1.0); lim=1.6; NN=sumar_normal(n0,np.clip(gx,-lim,lim),np.clip(gy,-lim,lim))
A=np.zeros((S,S,3),'f4'); A[idx]=L.C; A*=np.where((yy>1180)&(xx<720),.75+.25*ao,.42+.58*ao)[...,None]; RR=np.full((S,S),.8,'f4'); RR[idx]=np.clip(L.R,.05,1)
f=relleno(m); 
for n,a in (('color',A),('normal',NN)): Image.fromarray((np.clip(a[f[0],f[1]],0,1)*255+.5).astype('u1')).save(D+'cabeza_%s.png'%n)
MT=np.zeros((S,S),'f4'); MT[idx]=metal; o=np.zeros((S,S,3),'f4'); o[...,0]=1; o[...,1]=RR[f[0],f[1]]; o[...,2]=MT[f[0],f[1]]; Image.fromarray((o*255).astype('u1')).save(D+'cabeza_rug.png'); print('cabeza',round(time.time()-t0,1),'s')
