import numpy as np, sys, time
from PIL import Image
from scipy.ndimage import gaussian_filter
from raster import *; from pintura import *; import corte
S=int(sys.argv[1]) if len(sys.argv)>1 else 2048; t0=time.time(); D='/home/user/work/obrero/'; RB='/home/user/work/rb/m107_'
ab=lambda p: np.asarray(Image.open(p).convert('RGB').resize((S,S),Image.LANCZOS)).astype('f4')/255
z=np.load(D+'base.npz'); hu=np.load(D+'huesos.npz'); mg=np.load(D+'manga.npz'); m,pos,nor,esc=raster(z,0,S); O=ab(RB+'body_color.tga'); n0=ab(RB+'body_normal.tga'); yy,xx=np.mgrid[0:S,0:S]*2048./S; k48=2048/S
ga=lambda a,r: gaussian_filter(a,r/k48); ao=np.asarray(Image.open(D+'ao_cuerpo.png').convert('L').resize((S,S),Image.BICUBIC)).astype('f4')/255
idx=np.nonzero(m); P,N=pos[idx],nor[idx]; X,Y=xx[idx],yy[idx]; L=Capa(O[idx],P,N); x,y,zz=P.T; C0=O[idx]; R_,G_,B_=C0.T
lum=C0@np.array([.3,.5,.2]); suave=ga(O@np.array([.3,.5,.2]),26)[idx]; det=np.clip(lum/np.maximum(suave,.04),.4,1.7)
# --- 1. qué es cada cosa
mano=((Y>1690)&((X<485)|(X>1560)))&(zz<1.15)&(abs(x)>.5); bota=(zz<.16)&(abs(x)<.35)&(X>420)&(X<1640); torso=(X>560)&(X<1480)&(Y>120)&(Y<1440)
sat=C0.max(1)-C0.min(1); nar=ga(np.where(((O[...,0]-O[...,2])>.26)&(xx>560)&(xx<1480)&(yy>120)&(yy<1440),1.,0),1.2)[idx]
fr=((Y>215)&(Y<385))|((Y>1210)&(Y<1385)); banda=ga(np.where((O.max(2)-O.min(2)<.17)&(O.mean(2)>.42)&(xx>560)&(xx<1480)&(((yy>215)&(yy<385))|((yy>1210)&(yy<1385))),1.,0),1.0)[idx]
polera=((sat<.16)&(lum>.33)&~mano&~bota&~(banda>.3))|((X>880)&(X<1170)&(Y>1500)); azul=~(mano|bota|polera)&(nar<.5)&(banda<.5)
print('nar',(nar>.5).sum(),'banda',(banda>.5).sum(),'polera',polera.sum(),'mano',mano.sum(),'bota',bota.sum(),'azul',azul.sum())
gr=fbm(P*9,101,5); gm=fbm(P*34,102,5); gf=fbm(P*160,103,3)
az=np.array([.205,.250,.300])*(1-.0)*np.ones((len(P),1)); az=mez(az,np.array([.285,.300,.305]),paso(.45,.70,gr)*.7); az=az*(.78+.42*gm)[:,None]*(det**1.35)[:,None]*np.clip(suave/.30,.6,1.3)[:,None]**.5
na=np.array([.60,.245,.095])*np.ones((len(P),1)); na=mez(na,np.array([.47,.27,.155]),paso(.42,.68,gr)*.8); na=na*(.74+.46*gm)[:,None]*(det**1.8)[:,None]
ba=np.array([.52,.52,.475])*(.62+.62*gm)[:,None]*(det**1.4)[:,None]; po=np.array([.47,.45,.40])*(.7+.5*gm)[:,None]*(det**1.2)[:,None]
C=az; C=mez(C,na,nar); C=mez(C,ba,banda); C=np.where(polera[:,None],po,C); bo=np.array([.085,.075,.066])*(.7+.8*gm)[:,None]+C0*.35; C=np.where(bota[:,None],bo,C)
Tp,n3=piel_muerta(P,1); dp=np.clip(lum/np.maximum(ga(O@np.array([.3,.5,.2]),14)[idx],.05),.4,1.5)**1.5; pm=Tp*dp[:,None]*.95; C=np.where(mano[:,None],pm,C); L.C=C.astype('f4')
L.R=np.where(banda>.5,.42,np.where(bota,.55,np.where(mano,.62,.90))).astype('f4'); neutro=np.zeros(len(P),'f4')
# --- 2. antebrazo izquierdo desnudo
E,ax,LEN,e1,e2=mg['E'],mg['ax'],float(mg['LEN']),mg['e1'],mg['e2']; d=P-E; t=d@ax/LEN; rad=d-(d@ax)[:,None]*ax; th=np.arctan2(rad@e2,rad@e1); fin=corte.fin_manga(th)
br=(x>.3)&(t>-.6)&~mano&(zz<1.45); sm=(fin-t)*LEN; sm=np.where(br,sm+(ruido(P*320,111)-.5)*.007,1)   # <0: piel
pb=Tp*(.92+.12*fbm(P*240,112,3))[:,None]; vb=venas(P,40,113)*.55; pb=mez(pb,np.array([.20,.16,.23]),vb); pb*=(1-.75*np.exp(-np.clip(-sm,0,None)/.012))[:,None]
k=paso(.0006,-.0006,sm); hil=np.exp(-((sm-.002)/.002)**2)*br; L.C=mez(L.C,L.C*.55+.12,hil*.6); L.C=mez(L.C,pb,k).astype('f4'); neutro=np.maximum(neutro,k); L.R=L.R*(1-k)+.6*k; L.h-=k*.002; L.h+=hil*.0012
bc=E+ax*LEN*.62; dirb=np.cos(1.9)*e1+np.sin(1.9)*e2; cb=bc+dirb*.028; s=dist(P,cb,.036,115,.5,55); s=np.where(k>.5,s,1); herida(L,s,.006,ax,40,1.0,1.4,.018)
hs=tajo(P,cb-ax*.030,cb+ax*.032,.0075,116,.35,70); hb=paso(.0005,-.0012,hs)*(s<-.004); L.C=mez(L.C,np.array([.66,.60,.47])*(.75+.4*fbm((P-(P@ax)[:,None]*ax)*500+P*40,117,3))[:,None],hb*.92).astype('f4'); L.R=L.R*(1-hb)+.45*hb; L.h+=hb*.004   # el hueso
# --- 3. ropa rota
Ta=az/np.maximum(det[:,None]**1.35,.3)*.8
def pielrota(b=.8): return mez(Tp*.62,np.array([.17,.022,.020]),paso(.30,.55,fbm(P*55,121,4)+.15*(b-.5))*b)
fre=N[:,1]<.35; esp=N[:,1]>-.2; tr=~mano&~bota&(k<.5)
def romper(s,abajo,cond,sem,g=.0022,R=.9):
    s=np.where(cond&tr,s,1); rotura(L,s,abajo,sem,g,0,R); global neutro; neutro=np.maximum(neutro,paso(.0005,-.001,s)*.85); return s
torsoP=(abs(x)<.24)&(zz>.93)
s=romper(tajo(P,(-.140,-.11,1.275),(-.018,-.13,1.065),.036,122,.55,45,.15),Ta,fre&torsoP,122)
s=romper(tajo(P,(-.122,-.12,1.243),(-.040,-.13,1.10),.023,123,.5,60,.15),pielrota(1.),fre&torsoP&(s<0),123,.0025,.4); q=tajo(P,(-.116,-.12,1.230),(-.046,-.13,1.112),.019,124,.4,70,.15); herida(L,np.where(s<-.001,q,1),.004,(.6,0,-1),44,.9,.8,.008)
for i,(A,B,w) in enumerate((((.02,.12,1.40),(-.10,.12,1.22),.010),((.055,.12,1.385),(-.065,.12,1.185),.013),((.09,.12,1.35),(-.02,.12,1.17),.009))):
    s=romper(tajo(P,A,B,w,125+i,.6,55,.15),Ta,esp&torsoP,125+i); romper(tajo(P,np.array(A)*.75+np.array(B)*.25,np.array(A)*.3+np.array(B)*.7,w*.5,135+i,.5,70,.15),pielrota(1.),esp&torsoP&(s<0),135+i,.002,.4)
s=romper(dist(P,(.135,-.12,1.045),.020,131,.8,38,(1.4,2,1)),Ta,fre&torsoP,131); s=romper(dist(P,(-.12,-.05,.985),.026,132,.9,30,(1.8,3,.8)),Ta,torsoP,132)
hR=hu['Bip01 R UpperArm'][0]; eR=hu['Bip01 R Forearm'][0]; wR=hu['Bip01 R Hand'][0]; pR=hR*.45+eR*.55; s=romper(dist(P,pR+np.array([-.02,-.045,.03]),.034,141,.65,38,(1,1,1.5)),pielrota(.9),(x<-.2),141,.0025,.5); q=tajo(P,pR+np.array([.0,-.05,.055]),pR+np.array([-.045,-.05,-.005]),.009,142,.4,70); herida(L,np.where(s<-.002,q,1),.0035,(-1,0,-1),46,.9,.8,.008)
kR=hu['Bip01 R Calf'][0]; s=romper(dist(P,kR+np.array([0,-.075,.015]),.046,143,.65,28,(1,2,1.1)),pielrota(.75),(x<0)&(zz<.75),143,.003,.55); q=dist(P,kR+np.array([.004,-.075,.010]),.022,144,.6,50,(1,2,1.2)); herida(L,np.where(s<-.003,q,1),.003,(0,0,1),47,.95,.8,.010)
hL=hu['Bip01 L Thigh'][0]; s=romper(tajo(P,(.075,-.09,.80),(.150,-.08,.665),.016,145,.6,45,.15),pielrota(.6),(x>0)&(zz<.95)&fre,145,.0025,.6)
romper(tajo(P,(.13,-.06,.36),(.095,-.07,.20),.017,146,.6,40,.15),pielrota(.5),(x>0)&(zz<.5),146,.0025,.6); romper(tajo(P,(-.15,.05,.33),(-.12,.06,.17),.014,147,.6,40,.15),pielrota(.4),(x<0)&(zz<.5),147,.0025,.6)
# --- 4. mugre: grasa de taller, barro en las piernas, polvo
gra=paso(.52,.72,fbm(P*13,151,5)); L.C*=(1-.38*gra*(k<.5))[:,None]; bar=paso(.42,.05,zz)*paso(.30,.62,fbm(P*26,152,5)+paso(.30,.0,zz)*.30); cb_=np.array([.255,.205,.150])*(.65+.6*gf)[:,None]; L.C=mez(L.C,cb_,bar*np.where(bota,.42,.8)).astype('f4'); L.h+=bar*(fbm(P*220,153,3)-.4)*.0014; L.R=L.R*(1-bar)+.93*bar
usa=paso(.62,.80,fbm(P*np.array([60,60,24]),154,4)); L.C=mez(L.C,L.C*1.25+.045,usa*.4*(~mano)).astype('f4')
# --- 5. sangre
la=np.arctan2(x,-(y-.01))*.13; atr=np.arctan2(x,(y+.01))*.13; tel=~mano
r=np.random.RandomState(8)
def mj(a,v,cond=True): sangre(L,a*cond*tel,v,True,.0002)
em=mancha(P,(.01,-.12,1.44),.085,161,1.0,17,.010,(1,1.3,1.35))*fre*torsoP; mj(em*(.62+.38*paso(.35,.62,fbm(P*45,162,4))),.55)
li=[(l,r.uniform(.0,.05),r.uniform(.10,.30),r.uniform(.0012,.0038)) for l in np.linspace(-.075,.095,13)+r.uniform(-.006,.006,13)]; mj(chorros(la,1.42-zz,li,31),.45,(y<.03)&torsoP)
em=mancha(P,(.115,-.01,1.475),.105,163,.95,16,.010); mj(em*(.66+.34*paso(.35,.62,fbm(P*45,164,4))),.45,abs(x)<.4)
li=[(l,r.uniform(.0,.04),r.uniform(.12,.34),r.uniform(.0014,.0042)) for l in np.linspace(.02,.17,10)]; mj(chorros(atr,1.44-zz,li,33),.5,(y>-.02)&torsoP)
sL=hu['Bip01 L UpperArm'][0]; aL=(E-sL)/np.linalg.norm(E-sL); dA=P-sL; tA=dA@aL; ra=dA-tA[:,None]*aL; f1=np.cross(aL,[0,1,0]); f1/=np.linalg.norm(f1); f2=np.cross(aL,f1); lA=np.arctan2(ra@f2,ra@f1)*.055
li=[(l,r.uniform(-.02,.05),r.uniform(.10,.26),r.uniform(.0014,.0036)) for l in np.linspace(-.15,.15,11)]; mj(chorros(lA,tA,li,35),.45,(x>.18)&(k<.5))
em=mancha(P,E+ax*LEN*.24,.085,165,.8,20,.012); mj(em*.85,.4,(x>.3)&(k<.5))
lF=th*.038; li=[(l,r.uniform(.0,.10),r.uniform(.05,.20),r.uniform(.0008,.0026)) for l in np.linspace(-.11,.11,13)]; sangre(L,chorros(lF,t*LEN-.08,li,37)*(k>.5)*(s*0+1),.2)
sangre(L,mancha(P,cb,.052,166,.8,38)*(k>.5)*.75*(dist(P,cb,.036,115,.5,55)>0),.3)
for sg,W,c in ((1,hu['Bip01 L Hand'][0],.60),(-1,wR,.50)):   # manos: sangre seca y mugre en dedos y uñas
    dm=np.linalg.norm(P-W,axis=1); q=mano&(x*sg>0); a=paso(c,c-.16,fbm(P*42,167+sg,5)-.9*(dm-.10)*(1 if sg>0 else 1.4)); sangre(L,a*q*(.6+.4*paso(.4,.6,fbm(P*120,169,3))),.45); neg=paso(.135,.185,dm)*q; L.C*=(1-.55*neg)[:,None]
mug=paso(.45,.70,fbm(P*50,171,4))*mano; L.C=mez(L.C,L.C*np.array([.55,.47,.38]),mug*.6).astype('f4')
mj(mancha(P,(-.075,-.12,1.12),.055,172,.9,24,.008)*.8,.45,fre&torsoP&(L.h>-.0021)); li=[(l,r.uniform(.0,.03),r.uniform(.10,.30),r.uniform(.0012,.0034)) for l in np.linspace(-.115,-.03,7)]; mj(chorros(la,1.09-zz,li,39),.4,(y<.0)&(abs(x)<.2)&(zz>.5))
mj(mancha(P,kR+np.array([0,-.075,-.02]),.055,173,.9,26,.008)*.7,.5,(x<0)&(zz<.8)&(L.h>-.0025)); li=[(l,.0,r.uniform(.06,.22),r.uniform(.0012,.0030)) for l in np.linspace(-.035,.03,6)]; mj(chorros(x-kR[0],kR[2]-.02-zz,li,41),.45,(x<0)&(y<.0)&(zz<.55))
# muñeca izquierda: una costra de sangre continua entre antebrazo y mano tapa el cambio de pieza
wL=hu['Bip01 L Hand'][0]; tw=(P-E)@ax/LEN; en=(x>.45)&(tw>.80)&(tw<1.22); q=paso(.62,.44,fbm(P*48,181,5)+abs(tw-1.0)*1.5); sangre(L,q*en*(.55+.45*paso(.38,.6,fbm(P*130,182,3))),.5)
sal=paso(.70,.735,fbm(P*190,174,2))*paso(.46,.64,fbm(P*8,175,3)); mj(sal*.85,.5); sangre(L,sal*mano*.8,.4)
# --- 6. a la textura
def plano(v): a=np.zeros((S,S)+v.shape[1:],'f4'); a[idx]=v; return a
gx,gy=normal_de(plano(L.h),m,esc,1.0); nn=n0*2-1; q=plano(neutro)[...,None]; nn=nn*(1-q)+np.array([0,0,1.])*q; lim=1.7; NN=sumar_normal(nn*.5+.5,np.clip(gx,-lim,lim),np.clip(gy,-lim,lim))
A=plano(L.C)*(.40+.60*ao)[...,None]; RR=np.full((S,S),.8,'f4'); RR[idx]=np.clip(L.R,.05,1); f=relleno(m)
for n,a in (('color',A),('normal',NN)): Image.fromarray((np.clip(a[f[0],f[1]],0,1)*255+.5).astype('u1')).save(D+'cuerpo_%s.png'%n)
o=np.zeros((S,S,3),'f4'); o[...,0]=1; o[...,1]=RR[f[0],f[1]]; Image.fromarray((o*255).astype('u1')).save(D+'cuerpo_rug.png'); print('cuerpo',round(time.time()-t0,1),'s')
