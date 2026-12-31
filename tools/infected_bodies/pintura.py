# pintura.py: lo que se repite en cualquier infectado (carne, sangre, chorros, venas, mugre, roturas). Todo se evalúa en la posición del cuerpo.
import numpy as np
from azar import fbm, ruido
from scipy.ndimage import gaussian_filter
def paso(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mez(a,b,w): return a*(1-w[...,None])+b*w[...,None]
class Capa:
    """color, relieve (m), rugosidad de los texeles pintados (listas planas)"""
    def __init__(s,C,P,N): s.C=C.astype('f4'); s.P=P.astype('f4'); s.N=N.astype('f4'); s.h=np.zeros(len(P),'f4'); s.R=np.full(len(P),.85,'f4')
def carne(P,eje,sem=0,claro=1.0):
    """músculo a la vista: fibras a lo largo de `eje`, grasa en hilachas y pozos oscuros"""
    eje=np.asarray(eje,float)/np.linalg.norm(eje); al=(P@eje)[:,None]*eje; Q=(P-al)*620+al*70
    f=fbm(Q,sem+20,3); f2=ruido((P-al)*1500+al*160,sem+31); g=fbm(P*120,sem+40,3); pz=paso(.58,.78,fbm(P*130,sem+50,3)); gm_=fbm(P*62,sem+45,2)
    fib=np.clip(.65*f+.35*f2,0,1); fib=np.clip((fib-.5)*2.0+.5,0,1)
    c=np.array([.125,.012,.011])*(1-fib)[:,None]+np.array([.43,.060,.046])*fib[:,None]
    gr=paso(.60,.70,g)*.55; c=mez(c,np.array([.50,.34,.21]),gr*fib); c=mez(c,np.array([.05,.006,.006]),pz*.85)
    return c*claro, (fib-.5)*.00018+gm_*.0020-pz*.0005, .52+.12*g
def herida(L,s,prof,eje,sem=0,claro=1.0,labio=1.0,halo=.016,mano=None):
    """abre una herida donde s<0 (s: distancia firmada al borde en metros). Labio de piel levantado, borde quemado de sangre y moretón alrededor."""
    k=s<halo*2.2
    if mano is not None: k&=mano
    if not k.any(): return
    P=L.P[k]; q=s[k]; c,h,r=carne(P,eje,sem,claro); d=paso(0,.0035,-q); hondo=paso(0,prof*2.2,-q)
    mor=np.exp(-np.clip(q,0,None)/halo); C=L.C[k]
    C=C*(1-mor[:,None]*np.array([.45,.72,.60])*.8)
    rim=np.exp(-(np.clip(q-.0004,0,None)/.0013)**2); C=mez(C,np.array([.13,.016,.015]),rim*.85*(.55+.45*fbm(P*160,sem+60,2)))
    c=c*(.45+.55*paso(0,.010,-q))[:,None]*(1-.35*hondo)[:,None]     # sombra bajo el labio
    L.C[k]=mez(C,c,d); L.h[k]+=-prof*hondo+d*h+np.exp(-((q-.0022)/.0018)**2)*.0014*labio; L.R[k]=L.R[k]*(1-d)+r*d; L.R[k]=np.where(rim>.3,.6,L.R[k])
def sangre(L,a,vieja=0.0,tela=False,grosor=.0004):
    """a: cuánta sangre (0..1). vieja: 0 fresca y brillante, 1 seca y café."""
    a=np.clip(a,0,1); k=a>.004
    if not k.any(): return
    v=np.broadcast_to(vieja,a.shape)[k]; q=a[k]; n=fbm(L.P[k]*260,77,3)
    c=np.array([.215,.012,.012])*(1-v)[:,None]+np.array([.115,.036,.024])*v[:,None]; c=c*(.65+.7*n)[:,None]
    borde=np.clip(4*q*(1-q),0,1); c=c*(1-.35*borde)[:,None]
    op=q*(.93 if not tela else .86); C=L.C[k]; C=C*(1-q[:,None]*np.array([.35,.75,.75])); L.C[k]=mez(C,c,op*(.75+.25*paso(.35,.6,n)))
    rr=(.52 if not tela else .78)*(1-v)+(.72 if not tela else .88)*v; L.R[k]=L.R[k]*(1-q)+rr*q; L.h[k]+=q*grosor*(.6+.8*n)
def mancha(P,c,r,sem=0,amp=.8,f=30,borde=.006,ejes=(1,1,1)):
    d=np.linalg.norm((P-np.asarray(c))/np.asarray(ejes),axis=1); k=d<r*(1+amp)*1.05+borde; o=np.zeros(len(P),'f4')
    if k.any(): q=r*(1+amp*(fbm(P[k]*f,sem,5)-.5)*2)-d[k]; o[k]=paso(-borde,borde,q)
    return o
def dist(P,c,r,sem=0,amp=.4,f=40,ejes=(1,1,1)):
    """distancia firmada a una mancha irregular de radio r (negativa adentro)"""
    d=np.linalg.norm((P-np.asarray(c))/np.asarray(ejes),axis=1); s=d-r; k=d<r*3+.03; s[k]-=r*amp*(fbm(P[k]*f,sem,4)-.5)*2; return s
def chorros(lat,baja,lista,sem=0):
    """lat: metros hacia el lado, baja: metros hacia abajo. lista: (lat0, desde, largo, ancho). Hilos que serpentean, se angostan y terminan en gota."""
    o=np.zeros(len(lat),'f4')
    for i,(l0,b0,lg,an) in enumerate(lista):
        t=(baja-b0)/lg; k=(t>-.04)&(t<1.06)&(abs(lat-l0)<an*5+.012)
        if not k.any(): continue
        q=np.stack([baja[k]*28,np.full(k.sum(),i*3.1+sem),np.zeros(k.sum())],1); x=lat[k]-l0-(ruido(q,5)-.5)*.010-(ruido(q*3.1,6)-.5)*.004
        w=an*(1-.55*np.clip(t[k],0,1))*(.75+.5*ruido(q*2.2,8)); gota=np.exp(-((t[k]-.985)*lg/(an*1.3))**2)*an*.55
        c=paso(-.0006,.0006,w+gota-abs(x))*paso(-.04,.0,t[k])*(1-paso(1.0,1.012,t[k])); c*=(.50+.50*paso(.2,.9,abs(x)/np.maximum(w+gota,1e-5)))*(.55+.45*paso(.35,.60,ruido(q*4.3,9)))+.25*gota/an; o[k]=np.maximum(o[k],np.clip(c,0,1))
    return o
def venas(P,f,sem=0,ancho=.035):
    """red de venas: los ceros de un ruido deformado"""
    W=P+(np.stack([fbm(P*45,sem+1,2),fbm(P*45,sem+2,2),fbm(P*45,sem+3,2)],1)-.5)*.022
    a=1-paso(0,ancho,abs(fbm(W*f,sem+4,2)-.5)); b=1-paso(0,ancho*.8,abs(fbm(W*f*2.1,sem+9,2)-.5)); return np.maximum(a,b*.55)
def rotura(L,s,abajo,sem=0,grosor=.0022,h_abajo=0.0,R_abajo=.9):
    """tela rota donde s<0: se ve `abajo` (color), con la orilla deshilachada, clara, y su sombra por dentro"""
    k=s<.012
    if not k.any(): return
    P=L.P[k]; hil=(ruido(P*np.array([900,900,140]),sem+3)-.5)*.004+(ruido(P*np.array([140,140,900]),sem+4)-.5)*.003; q=s[k]+hil
    d=paso(0,.0012,-q); som=1-.72*np.exp(-np.clip(-q,0,None)/.0055); ab=np.broadcast_to(abajo,(len(s),3))[k] if np.ndim(abajo)<2 else abajo[k]
    rim=np.exp(-((q-.0010)/.0014)**2); C=L.C[k]*(1-.30*np.exp(-np.clip(q,0,None)/.004))[:,None]; C=mez(C,C*.5+np.array([.27,.26,.24]),rim*.55)
    L.C[k]=mez(C,ab*som[:,None],d); L.h[k]+=-grosor*d+rim*.0007+d*h_abajo; L.R[k]=L.R[k]*(1-d)+R_abajo*d

def piel_muerta(P,sem=0):
    """tono de piel de muerto: ceroso y gris, con livideces moradas y verdosas suaves"""
    n1=fbm(P*17,sem+1,4); n2=fbm(P*21,sem+2,4); n3=fbm(P*70,sem+3,4); T=np.array([.600,.570,.500])*np.ones((len(P),1))
    T=mez(T,np.array([.520,.525,.425]),paso(.47,.68,n1)*.65); T=mez(T,np.array([.49,.385,.400]),paso(.47,.68,n2)*.62); return T*(.84+.32*n3)[:,None], n3
def tajo(P,A,B,w,sem=0,amp=.5,f=60,hondo=1.0):
    """distancia firmada a un tajo de A a B, ancho w al medio y en punta en los extremos"""
    q_=np.array([1,hondo,1]); P0=P; P=P*q_; A,B=np.array(A,float)*q_,np.array(B,float)*q_; D=B-A; lg=np.linalg.norm(D); t=(P-A)@D/lg**2; d=np.linalg.norm(P-(A+np.clip(t,0,1)[:,None]*D),axis=1); s=d-w*np.sqrt(np.clip(1-(2*np.clip(t,0,1)-1)**2,0,1)); k=d<w*3+.03
    s[k]-=w*amp*(fbm(P0[k]*f,sem,4)-.5)*2; return s
