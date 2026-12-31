# tela.py: lo propio de cada ropa. Reciben color ya apagado y devuelven otro.
import numpy as np
from azar import fbm, ruido
from pintura import paso, mez, venas, Capa
GR=np.array([.3,.5,.2])
def camuflaje(P):
    """el mismo de la milicia del juego: verde, verde oscuro y café en manchas"""
    n=fbm(P*np.array([11,11,14])+3.1,201,2); n2=fbm(P*np.array([12,12,16])+9.7,202,2); c=np.array([.27,.29,.17])*np.ones((len(P),1))
    c=mez(c,np.array([.165,.175,.105]),paso(.555,.575,n)); return mez(c,np.array([.25,.195,.125]),paso(.575,.595,n2))
def milicia(c,C0,B,isl,P,N,det):
    lb=(B@GR)[:,None]; k=paso(.16,.05,B.max(1)-B.min(1)); q=camuflaje(P)*(.55+1.1*lb); bota=(P[:,2]<.36)&(abs(P[:,0])<.35)&(B[:,0]-B[:,2]>.06); q=np.where(bota[:,None],np.array([.115,.092,.072])*(.6+.9*lb),q); return q*.95
def gorra(L,k,lum,suave,P):
    d=np.clip(lum/np.maximum(suave,.05),.5,1.6)[:,None]; c=camuflaje(P)*(.75+.5*suave)[:,None]*d*(.75+.5*fbm(P*34,205,4))[:,None]; L.C=np.where(k[:,None],c,L.C).astype('f4'); L.R=np.where(k,.9,L.R); 
def color(rgb,k0=.45,k1=.95):
    """toda la ropa clara u oscura de un solo color (overol, polerón)"""
    def f(c,C0,B,isl,P,N,det): lb=(B@GR); lb=lb/np.percentile(lb,70); return np.array(rgb)*(k0+(1-k0)*np.clip(lb,.2,1.5)*k1)[:,None]
    return f
def overol(c,C0,B,isl,P,N,det):
    az=paso(.10,.25,B[:,2]-B[:,0]); lb=(B@GR); q=np.array([.80,.45,.13])*(.35+1.9*lb)[:,None]; return mez(c,q,az)
def poleron(c,C0,B,isl,P,N,det):
    arr=paso(.955,.985,P[:,2]); lb=(B@GR); return mez(c,np.array([.235,.265,.235])*(.55+2.2*lb)[:,None],arr)
def quemar(L,P,N,q):
    """carne viva entre costras de carbón; la ropa queda chamuscada, con hoyos de bordes negros"""
    cu=q.get('piel'); cu=cu.astype('f4') if cu.dtype==bool else cu; ojo=q.get('ojo'); boca=q.get('boca'); fijo=(ojo|boca) if ojo is not None else np.zeros(len(P),bool)
    f1=fbm(P*26,211,5); f2=fbm(P*85,212,4); gri=venas(P,95,213,.055); gr2=venas(P,210,214,.06); cos=paso(.33,.52,f1+.25*(f2-.5)); viva=np.array([.285,.066,.046])*(.55+.8*f2)[:,None]; viva=mez(viva,np.array([.47,.25,.17]),paso(.56,.72,fbm(P*60,215,3))*.6)
    car=np.array([.050,.043,.040])*(.55+1.1*f2)[:,None]; car=mez(car,np.array([.30,.045,.025]),np.clip(gri*.9+gr2*.35,0,1)*.75); c=mez(viva,car,cos); k=cu*(~fijo); L.C=mez(L.C,c,k*.94).astype('f4'); L.h+=k*(cos*(.0012+.0016*f2)-gri*cos*.0016+(1-cos)*(fbm(P*240,216,3)-.5)*.0008); L.R=L.R*(1-k)+k*(.56+.32*cos)
    ro=q.get('ropa')
    if ro is not None:
        z=paso(.36,.62,f1+.18*(P[:,2]-.9)); hol=paso(.60,.625,fbm(P*24,217,5)+.05*(P[:,2]-1.0)); bor=paso(.52,.60,fbm(P*24,217,5)+.05*(P[:,2]-1.0)); k=ro.astype('f4'); cn=L.C*(1-.80*z)[:,None]; cn=mez(cn,np.array([.30,.28,.26])*(.6+.8*f2)[:,None],paso(.60,.72,fbm(P*48,218,4))*z*.45); cn=cn*(1-.82*bor)[:,None]; cn=mez(cn,c*.9,hol); L.C=mez(L.C,cn,k).astype('f4'); L.h+=k*(-.0022*hol+.0012*np.exp(-((bor-.8)/.2)**2)); L.R=np.where((hol>.5)&ro,.5,L.R)
