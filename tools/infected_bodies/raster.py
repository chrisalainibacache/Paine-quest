import numpy as np
from scipy.ndimage import distance_transform_edt
def raster(z,mat,S,extra=None):
    """por texel: posición, normal y metros por texel (u,v). El eje v va hacia abajo en la imagen."""
    k=z['M']==mat; P=z['P'][k]; N=z['N'][k]; UV=z['UV'][k].astype(float)
    X=UV[...,0]*S-.5; Y=(1-UV[...,1])*S-.5
    E=None if extra is None else extra[k]; ext=None if extra is None else np.zeros((S,S,E.shape[-1]),'f4'); pos=np.zeros((S,S,3),'f4'); nor=np.zeros((S,S,3),'f4'); esc=np.ones((S,S,2),'f4'); m=np.zeros((S,S),bool)
    for t in range(len(P)):
        x,y=X[t],Y[t]; x0,x1=int(np.floor(x.min()))-1,int(np.ceil(x.max()))+1; y0,y1=int(np.floor(y.min()))-1,int(np.ceil(y.max()))+1
        x0=max(x0,0);y0=max(y0,0);x1=min(x1,S-1);y1=min(y1,S-1)
        if x1<x0 or y1<y0: continue
        D=(y[1]-y[2])*(x[0]-x[2])+(x[2]-x[1])*(y[0]-y[2])
        if abs(D)<1e-9: continue
        gx,gy=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1))
        a=((y[1]-y[2])*(gx-x[2])+(x[2]-x[1])*(gy-y[2]))/D; b=((y[2]-y[0])*(gx-x[2])+(x[0]-x[2])*(gy-y[2]))/D; c=1-a-b
        q=(a>=-.02)&(b>=-.02)&(c>=-.02)
        if not q.any(): continue
        w=np.stack([a[q],b[q],c[q]],1); iy,ix=gy[q],gx[q]
        pos[iy,ix]=w@P[t]; nor[iy,ix]=w@N[t]; m[iy,ix]=True
        if E is not None: ext[iy,ix]=w@E[t]
        e1,e2=P[t][1]-P[t][0],P[t][2]-P[t][0]; du1,du2=x[1]-x[0],x[2]-x[0]; dv1,dv2=y[1]-y[0],y[2]-y[0]; r=1/(du1*dv2-du2*dv1)
        Tu=(e1*dv2-e2*dv1)*r; Tv=(e2*du1-e1*du2)*r; esc[iy,ix]=(max(np.linalg.norm(Tu),1e-5),max(np.linalg.norm(Tv),1e-5))
    nor/=np.maximum(np.linalg.norm(nor,axis=-1,keepdims=True),1e-6); return (m,pos,nor,esc) if extra is None else (m,pos,nor,esc,ext)
def relleno(m): return distance_transform_edt(~m,return_distances=False,return_indices=True)
def normal_de(h,m,esc,fuerza=1.0):
    """relieve h (metros) -> pendiente por texel, sin cruzar bordes de isla. Devuelve (gx,gy) en convención Y+ (verde hacia arriba)."""
    def d(ax):
        a=np.roll(h,-1,ax); b=np.roll(h,1,ax); ma=np.roll(m,-1,ax)&m; mb=np.roll(m,1,ax)&m
        return np.where(ma&mb,(a-b)/2,np.where(ma,a-h,np.where(mb,h-b,0)))
    return -d(1)/esc[...,0]*fuerza, d(0)/esc[...,1]*fuerza
def sumar_normal(n0,gx,gy):
    """mezcla (whiteout) la normal original (0..1) con el relieve nuevo"""
    n=n0*2-1; n[...,2]=np.maximum(n[...,2],.05); x=n[...,0]/n[...,2]+gx; y=n[...,1]/n[...,2]+gy; l=1/np.sqrt(x*x+y*y+1); return np.stack([x*l,y*l,l],-1)*.5+.5
