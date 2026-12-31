# cuerpo.py <tipo> [tamaño]: pinta el cuerpo infectado de cualquier Rocketbox: ropa sucia y rota, piel, heridas, barro y sangre. Todo en el espacio del obrero (Q).
import numpy as np, sys, time, glob
from PIL import Image
from scipy.ndimage import gaussian_filter
import azar; from tipos import T as TT, RB
t_=sys.argv[1]; C_=TT[t_]; azar.OFF=C_['sem']
from raster import *; from pintura import *
S=int(sys.argv[2]) if len(sys.argv)>2 else 2048; t0=time.time(); D='/home/user/work/inf/'+t_+'/'; TX=RB+C_['src']+'/Textures/'+C_['pre']+'_'
ab=lambda p: np.asarray(Image.open(p).convert('RGB').resize((S,S),Image.LANCZOS)).astype('f4')/255
z=np.load(D+'base.npz'); m,pos,nor,esc,ex=raster(z,0,S,np.concatenate([z['Q'],z['G'],z['I'][:,None,None].repeat(3,1)],-1)); O=ab(glob.glob(TX+'body_color*.tga')[0]); n0=ab(TX+'body_normal.tga'); yy,xx=np.mgrid[0:S,0:S]*2048./S; k48=2048/S; GR=np.array([.3,.5,.2])
for x0,y0,x1,y1 in C_.get('tapar',[]):   # insignias y letreros de fábrica: se tapan con la tela de al lado
    a_,b_,c_,d_=[int(v*S) for v in (x0,y0,x1,y1)]; w,h=c_-a_,d_-b_; g_=6; ca=[O[y_:y_+h,x_:x_+w] for x_,y_ in ((a_-w-g_,b_),(c_+g_,b_),(a_,b_-h-g_),(a_,d_+g_)) if x_>=0 and y_>=0 and x_+w<=S and y_+h<=S]; src=max(ca,key=lambda q:np.percentile(q@GR,3)-.5*(q@GR).std())
    e=max(3,int(.006*S)); k=np.minimum(np.minimum(np.arange(w),np.arange(w)[::-1])[None]/e,np.minimum(np.arange(h),np.arange(h)[::-1])[:,None]/e).clip(0,1)[...,None]; O[b_:d_,a_:c_]=O[b_:d_,a_:c_]*(1-k)+src*k; n0[b_:d_,a_:c_]=n0[b_:d_,a_:c_]*(1-k)+np.array([.5,.5,1.])*k
ga=lambda a,r: gaussian_filter(a,(r/k48,r/k48,0) if a.ndim==3 else r/k48); ao=np.asarray(Image.open(D+'ao0.png').convert('L').resize((S,S),Image.BICUBIC)).astype('f4')/255
idx=np.nonzero(m); P,N=ex[idx][:,:3],nor[idx]*np.array([C_['esp'],1,1]); wm,wp,wb=ex[idx][:,3],ex[idx][:,4],ex[idx][:,6]; isl=np.round(ex[idx][:,7]).astype(int); X,Y=xx[idx],yy[idx]; x,y,zz=P.T; C0=O[idx]; L=Capa(C0,P,N); CU=set(C_['cuerpo']); W0=lambda c: np.full(len(P),c,'f4')
hu={k:v[:3,3] for k,v in np.load('/home/user/work/inf/ref.npz').items()}
lumO=O@GR; lum=C0@GR; suave=ga(lumO,26)[idx]; det=np.clip((ga(lumO,C_['det_suave'])[idx] if 'det_suave' in C_ else lum)/np.maximum(suave,.04),.4,1.7)
# --- qué es cada cosa: mano, zapato, piel, ropa
modo=C_.get('piel'); hay=modo is not None; mz=np.bincount(isl,zz)/np.maximum(np.bincount(isl),1); zap=(mz[isl]<.12)&(zz<C_.get('bota',.30)); mano=np.zeros(len(P),bool); piel=W0(0)
if hay:
    k=wm>.9; t=np.median(C0[k],0); cr=lambda c: np.stack([c[...,0]-c[...,1],c[...,1]-c[...,2]],-1)/np.maximum(c.mean(-1,keepdims=True),.05); e=np.linalg.norm(cr(ga(O,2.0))-cr(t[None,None]),axis=-1); q=ga((e<C_.get('tol',.22)).astype('f4'),1.5)[idx]
    donde=(wm>.35)|((wb>.4)&(modo=='brazos'))|((zz>1.32)&(abs(x)<.12)&(modo=='brazos'))|((zz<.16)&(modo=='brazos')); donde=donde*paso(.42,.58,suave/(t@GR)); piel=paso(.35,.65,q)*donde; q2=ga((e<.29).astype('f4'),1.5)[idx]; piel=np.maximum(piel,paso(.8,.95,wm)*paso(.25,.5,q2)); mano=wm>.5; print('piel',t.round(2),round(float(piel.mean()),3))
ropa=(piel<.5)&~zap
gr=fbm(P*9,101,5); gm=fbm(P*34,102,5); gf=fbm(P*160,103,3); li_=C_.get('limpio',.8)
# --- ropa: color de fábrica apagado, sucio y con los pliegues más marcados
B=ga(O,20)[idx]; lb=(B@GR)[:,None]; de=C_.get('viveza',.62); c=(lb+(B-lb)*de)*np.array(C_.get('tono',(1,1,1)))*li_
if 'blusa' in C_:   # la prenda de color fuerte pasa a otro color
    sat=(B.max(1)-B.min(1))/np.maximum(B.max(1),.05); k=paso(.10,.22,sat*(B[:,0]>B[:,2]+.02)*(B[:,2]>B[:,1]-.03)); c=mez(c,np.array(C_['blusa'])*(.45+.9*lb),k)
if 'ropa' in C_: c=C_['ropa'](c,C0,B,isl,P,N,det)
c=mez(c,c*np.array([.80,.72,.58]),paso(.42,.70,gr)*.75); c=c*(.76+.44*gm)[:,None]*(det**C_.get('pliegue',1.35))[:,None]; zc=(C0*.55+.02)*(.65+.7*gm)[:,None]; C=np.where(zap[:,None],zc,c)
for x0,y0 in C_.get('parche',[]):   # el parche MILICIA, el mismo de los soldados del juego
    pt=np.asarray(Image.open('/home/claude/paine-quest/assets/characters/milicia/soldado_soldado_body.jpg').convert('RGB')).astype('f4')/255; pt=pt[534:557,143:206]; w,h=.070,.0265; u,v=(X/2048-x0)/w,(Y/2048-y0)/h; k=(u>0)&(u<1)&(v>0)&(v<1); q=pt[np.clip((v[k]*23).astype(int),0,22),np.clip((u[k]*63).astype(int),0,62)]; C[k]=q*(.7+.45*gm[k])[:,None]
Tp,n3=piel_muerta(P,1); Tp=Tp*np.array(C_.get('piel_tono',(1,1,1))); dp=np.clip(lum/np.maximum(ga(lumO,14)[idx],.05),.4,1.5)**1.5; pm=Tp*dp[:,None]*.95; pm=mez(pm,np.array([.20,.16,.23]),venas(P,40,113)*.45*(wb>.3)); pm=C0*np.array([.92,.88,.86])*(.80+.25*gm)[:,None] if C_.get('vivo') else pm; C=mez(C,pm,piel); L.C=C.astype('f4'); L.R=np.where(zap,.62,np.where(piel>.5,.62,.90)).astype('f4'); neutro=W0(0)
# --- roturas y heridas
tr=ropa; fre=N[:,1]<.35; esp=N[:,1]>-.2; torso=(abs(x)<.24)&(zz>.93)&(wb<.5)
def pielrota(b=.8): return mez(Tp*.62,np.array([.17,.022,.020]),paso(.30,.55,fbm(P*55,121,4)+.15*(b-.5))*b)
def romper(s,b,cond,sem,g=.0022,R=.6):
    global neutro
    s=np.where(cond&tr,s,1); rotura(L,s,pielrota(b),sem,g,0,R); neutro=np.maximum(neutro,paso(.0005,-.001,s)*.85); return s
h_=lambda s,q,pr,eje,sem,**k: herida(L,np.where(s<-.002,q,1),pr,eje,sem,.92,.8,.008)
if 'panza' in CU:
    s=romper(tajo(P,(-.135,-.11,1.265),(-.020,-.13,1.075),.034,122,.6,45,.15),1.,fre&torso,122); h_(s,tajo(P,(-.118,-.12,1.235),(-.042,-.13,1.108),.022,124,.45,65,.15),.005,(.6,0,-1),44)
if 'costado' in CU: s=romper(dist(P,(.135,-.07,1.12),.045,131,.7,34,(1.0,2,1.3)),1.,torso&(x>.02),131); h_(s,dist(P,(.135,-.07,1.125),.027,132,.6,48,(1.0,2,1.3)),.005,(0,0,1),45)
if 'garras' in CU:
    for i,(A,B_,w) in enumerate((((.02,.12,1.40),(-.10,.12,1.22),.010),((.055,.12,1.385),(-.065,.12,1.185),.013),((.09,.12,1.35),(-.02,.12,1.17),.009))): s=romper(tajo(P,A,B_,w,125+i,.6,55,.15),1.,esp&torso,125+i); h_(s,tajo(P,np.array(A)*.8+np.array(B_)*.2,np.array(A)*.25+np.array(B_)*.75,w*.6,135+i,.5,70,.15),.003,(-.5,0,-1),50+i)
if 'garras_pecho' in CU:
    for i,(A,B_,w) in enumerate((((-.10,-.12,1.40),(.03,-.13,1.22),.011),((-.135,-.12,1.36),(0,-.13,1.165),.014),((-.15,-.12,1.30),(-.04,-.13,1.12),.009))): s=romper(tajo(P,A,B_,w,165+i,.6,55,.15),1.,fre&torso,165+i); h_(s,tajo(P,np.array(A)*.8+np.array(B_)*.2,np.array(A)*.25+np.array(B_)*.75,w*.6,175+i,.5,70,.15),.003,(.5,0,-1),55+i)
hR,eR,wR=hu['Bip01 R UpperArm'],hu['Bip01 R Forearm'],hu['Bip01 R Hand']; hL,eL,wL=hu['Bip01 L UpperArm'],hu['Bip01 L Forearm'],hu['Bip01 L Hand']
if 'manga' in CU: p=hR*.45+eR*.55; s=romper(dist(P,p+np.array([-.02,-.045,.03]),.038,141,.65,38,(1,1,1.5)),.9,(x<-.2),141); h_(s,tajo(P,p+np.array([.0,-.05,.055]),p+np.array([-.045,-.05,-.005]),.012,142,.4,70),.004,(-1,0,-1),46)
if 'brazo' in CU:   # antebrazo izquierdo mordido hasta el hueso (manga rota si la hay)
    ax=(wL-eL)/np.linalg.norm(wL-eL); lb_=np.linalg.norm(wL-eL); cb=eL+ax*lb_*.45+np.array([.012,-.038,.010]); br=(x>.3)&(wm<.5); romper(dist(P,cb,.062,114,.6,34),1.,br,114); s=dist(P,cb,.034,115,.5,55); s=np.where(br&((piel>.5)|(s<-.002)),s,1); herida(L,s,.0055,ax,40,1.0,1.4,.018); hs=tajo(P,cb-ax*.026,cb+ax*.028,.0062,116,.35,70); hb=paso(.0005,-.0012,hs)*(s<-.004); L.C=mez(L.C,np.array([.66,.60,.47])*(.75+.4*fbm(P*180,117,3))[:,None],hb*.92).astype('f4'); L.R=L.R*(1-hb)+.45*hb; L.h+=hb*.004
    lF=np.arctan2((P-eL)@np.cross(ax,[0,0,1.]),(P-eL)@np.array([0,0,1.]))*.038; tF=(P-eL)@ax; r=np.random.RandomState(C_['sem']+1); li=[(l,r.uniform(.09,.16),r.uniform(.05,.16),r.uniform(.0008,.0026)) for l in np.linspace(-.11,.11,13)]; sangre(L,chorros(lF,tF,li,37)*br*(s>0),.2,False); sangre(L,mancha(P,cb,.052,166,.8,38)*br*.8*(s>0),.3)
kR,kL=hu['Bip01 R Calf'],hu['Bip01 L Calf']
if 'rodilla' in CU: s=romper(dist(P,kR+np.array([0,-.075,.015]),.046,143,.65,28,(1,2,1.1)),.75,(x<0)&(zz<.75),143,.003); h_(s,dist(P,kR+np.array([.004,-.075,.010]),.022,144,.6,50,(1,2,1.2)),.003,(0,0,1),47)
if 'muslo' in CU: s=romper(tajo(P,(.070,-.09,.80),(.150,-.08,.655),.019,145,.6,45,.15),.9,(x>0)&(zz<.95)&fre,145,.0025); h_(s,tajo(P,(.082,-.09,.78),(.138,-.08,.675),.010,149,.5,60,.15),.0035,(.5,0,-1),48)
if 'canillas' in CU: romper(tajo(P,(.13,-.06,.36),(.095,-.07,.20),.017,146,.6,40,.15),.6,(x>0)&(zz<.5),146,.0025); romper(tajo(P,(-.15,.05,.33),(-.12,.06,.17),.014,147,.6,40,.15),.6,(x<0)&(zz<.5),147,.0025)
if 'gastado' in CU: romper(dist(P,(-.10,-.08,.975),.022,152,.9,30,(1.8,3,.8)),.3,torso,152); romper(dist(P,(.11,.10,1.02),.024,153,.9,30,(1.4,3,1)),.4,esp&torso,153)
# --- mugre, barro, polvo
su=C_.get('mugre',1.0); gra=paso(.52,.72,fbm(P*13,151,5)); L.C*=(1-.36*su*gra*(piel<.5))[:,None]; bar=paso(.42,.05,zz)*paso(.30,.62,fbm(P*26,152,5)+paso(.30,.0,zz)*.30)*su; cb_=np.array([.255,.205,.150])*(.65+.6*gf)[:,None]; L.C=mez(L.C,cb_,np.clip(bar*np.where(zap,.55,.8),0,1)).astype('f4'); L.h+=bar*(fbm(P*220,153,3)-.4)*.0014; L.R=L.R*(1-bar)+.93*bar
usa=paso(.62,.80,fbm(P*np.array([60,60,24]),154,4)); L.C=mez(L.C,L.C*1.2+.03,usa*.35*ropa).astype('f4')
# --- sangre
la=np.arctan2(x,-(y-.01))*.13; atr=np.arctan2(x,(y+.01))*.13; r=np.random.RandomState(C_['sem']+8); fu=C_.get('sangre',1.0); br=C_.get('brillo_sangre',1.0)
def mj(a,v,cond=True): a=a*cond; sangre(L,a*(piel<.5),v,True,.0002); sangre(L,a*(piel>=.5),v)
if 'pecho' in CU:
    em=mancha(P,(.01,-.12,1.43),.082*fu,161,1.0,17,.010,(1,1.3,1.35))*fre*torso; mj(em*(.62+.38*paso(.35,.62,fbm(P*45,162,4))),.55); li=[(l,r.uniform(.0,.05),r.uniform(.10,.30),r.uniform(.0012,.0038)) for l in np.linspace(-.075,.095,13)+r.uniform(-.006,.006,13)]; mj(chorros(la,1.42-zz,li,31),.45,(y<.03)&torso)
def empapar(c,r_,ejes,a,sem,cond=True):   # sangre que caló la tela: orilla más clara y centro oscuro, de borde disparejo
    q1=mancha(P,c,r_,sem,1.15,15,.012,ejes); q2=mancha(P,c,r_*.60,sem+1,1.2,28,.016,ejes); mj(np.clip(q1*(.34+.42*paso(.36,.62,fbm(P*42,sem+2,4)))+q2*.42,0,1)*a,C_.get('vejez',.30),cond)
for i_,(c_,r_,ej,a_) in enumerate(C_.get('manchas',[])):
    empapar(c_,r_,ej,a_,300+i_*7,(N[:,1]*np.sign(c_[1])>-.35)); an=np.linspace(-.7,.7,7)*r_*ej[0]; li=[(c_[0]+l,r.uniform(.0,.03),r.uniform(.07,.26),r.uniform(.0012,.0034)) for l in an]; mj(chorros(x,c_[2]-r_*.4-zz,li,60+i_),.4,(N[:,1]*np.sign(c_[1])>.1)&(wb<.5))
if 'cuello' in C_['cara']:
    hb_=C_.get('hombro',.5); empapar((.080,-.02,1.480),.105*hb_*fu,(1.2,1.2,1),.95,163,abs(x)<.4); li=[(l,r.uniform(.0,.04),r.uniform(.10,.30)*(.5+hb_),r.uniform(.0014,.0040)) for l in np.linspace(.02,.05+.14*hb_,5+int(6*hb_))]; mj(chorros(atr if C_['sem']%2000 else la,1.455-zz,li,33),.45,((y>-.02) if C_['sem']%2000 else (y<.03))&torso)
    dA=P-hL; aL=(eL-hL)/np.linalg.norm(eL-hL); tA=dA@aL; ra=dA-tA[:,None]*aL; f1=np.cross(aL,[0,1,0]); f1/=np.linalg.norm(f1); f2=np.cross(aL,f1); lA=np.arctan2(ra@f2,ra@f1)*.055; li=[(l,r.uniform(-.02,.05),r.uniform(.10,.26),r.uniform(.0014,.0036)) for l in np.linspace(-.15,.15,11)[::1 if hb_>.5 else 2]]; mj(chorros(lA,tA,li,35),.45,(x>.18))
if 'panza' in CU: mj(mancha(P,(-.075,-.12,1.12),.055,172,.9,24,.008)*.8,.45,fre&torso&(L.h>-.0021)); li=[(l,r.uniform(.0,.03),r.uniform(.10,.30),r.uniform(.0012,.0034)) for l in np.linspace(-.115,-.03,7)]; mj(chorros(la,1.09-zz,li,39),.4,(y<.0)&(abs(x)<.2)&(zz>.5))
if 'costado' in CU: mj(mancha(P,(.135,-.07,1.10),.075,176,.9,24,.008)*.85,.45,torso&(L.h>-.0021)); li=[(l,r.uniform(.0,.03),r.uniform(.12,.34),r.uniform(.0012,.0036)) for l in np.linspace(.07,.19,8)]; mj(chorros(la,1.09-zz,li,40),.4,(zz>.4)&(x>0))
if 'rodilla' in CU: mj(mancha(P,kR+np.array([0,-.075,-.02]),.055,173,.9,26,.008)*.7,.5,(x<0)&(zz<.8)&(L.h>-.0025)); li=[(l,.0,r.uniform(.06,.22),r.uniform(.0012,.0030)) for l in np.linspace(-.035,.03,6)]; mj(chorros(x-kR[0],kR[2]-.02-zz,li,41),.45,(x<0)&(y<.0)&(zz<.55))
if 'muslo' in CU: li=[(l,.0,r.uniform(.10,.30),r.uniform(.0012,.0032)) for l in np.linspace(.085,.15,6)]; mj(chorros(x,.72-zz,li,42),.45,(x>0)&(y<.0)&(zz<.75)); mj(mancha(P,(.112,-.09,.72),.05,178,.9,28,.008)*.7,.5,(x>0)&fre&(L.h>-.0025))
for sg,W,c in ((1,wL,.60),(-1,wR,.50)):
    dm=np.linalg.norm(P-W,axis=1); q=(wm>.4)&(x*sg>0); a=paso(c,c-.16,fbm(P*42,167+sg,5)-.9*(dm-.10)*(1 if sg>0 else 1.4)); sangre(L,a*q*(.6+.4*paso(.4,.6,fbm(P*120,169,3))),.45); neg=paso(.135,.185,dm)*q*(piel>.5); L.C*=(1-.55*neg)[:,None]
mug=paso(.45,.70,fbm(P*50,171,4))*(piel>.5)*(.35 if C_.get('vivo') else 1); L.C=mez(L.C,L.C*np.array([.55,.47,.38]),mug*.55).astype('f4')
sal=paso(.70,.735,fbm(P*190,174,2))*paso(.46,.64,fbm(P*8,175,3)); mj(sal*.85,.5)
if 'final' in C_: C_['final'](L,P,N,dict(piel=piel,mano=mano,zapato=zap,ropa=ropa,cabeza=False,isla=isl))
# --- a la textura
def plano(v): a=np.zeros((S,S)+v.shape[1:],'f4'); a[idx]=v; return a
gx,gy=normal_de(plano(L.h),m,esc,1.0); nn=n0*2-1; q=plano(neutro)[...,None]; nn=nn*(1-q)+np.array([0,0,1.])*q; lim=1.7; NN=sumar_normal(nn*.5+.5,np.clip(gx,-lim,lim),np.clip(gy,-lim,lim)); A=plano(L.C)*(.40+.60*ao)[...,None]; RR=np.full((S,S),.8,'f4'); RR[idx]=np.clip(L.R,.05,1); f=relleno(m)
for n,a in (('color',A),('normal',NN)): Image.fromarray((np.clip(a[f[0],f[1]],0,1)*255+.5).astype('u1')).save(D+'cuerpo_%s.png'%n)
o=np.zeros((S,S,3),'f4'); o[...,0]=1; o[...,1]=RR[f[0],f[1]]; Image.fromarray((o*255).astype('u1')).save(D+'cuerpo_rug.png'); db=plano(np.stack([piel,zap*1.,wm],1)); Image.fromarray((np.clip(db,0,1)*255).astype('u1')).resize((512,512)).save(D+'dbg_cuerpo.png'); print('cuerpo',t_,round(time.time()-t0,1),'s')
