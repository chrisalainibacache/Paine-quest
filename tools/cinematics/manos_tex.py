"""Textura propia para las manos: el doble de detalle que el cuerpo (original de Rocketbox) y uñas pintadas según la forma de cada dedo."""
import numpy as np,json; from PIL import Image,ImageFilter
from herir import ruido3,fr
import bpy
R='/home/user/work/rb/'; W=1024; UM,VM=.18,.262
cuerpo=Image.open('/home/claude/paine-quest/assets/characters/isabella/isabella_i1c_torso.jpg').convert('RGB'); orig=Image.open(R+'f012_body_color.tga').convert('RGB'); nor=Image.open(R+'f012_body_normal.tga').convert('RGB')
def corte(im,izq):
    w,h=im.size; x=(1-UM)*w if izq else 0; return im.transform((W,W),Image.EXTENT,(x,0,x+UM*w,VM*h),Image.BICUBIC)
G=lambda a,r:np.asarray(Image.fromarray((np.clip(a,0,1)*255).astype('u1')).filter(ImageFilter.GaussianBlur(r))).astype(float)/255
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath='/home/claude/paine-quest/assets/characters/isabella/isabella.glb')
ro=bpy.data.objects['Ropa']; arm=ro.find_armature(); uv=ro.data.uv_layers[0].data; B={b.name:np.array((arm.matrix_world@b.head_local)[:]) for b in arm.data.bones}
def mapa(izq):
    M=np.full((W,W,3),np.nan); N=M.copy(); P=np.array([v.co[:] for v in ro.data.vertices]); s=1 if izq else -1
    for f in ro.data.polygons:
        if f.center.x*s<.62: continue
        q=np.array([uv[l].uv[:] for l in f.loop_indices]); q[:,1]=1-q[:,1]
        if q[:,1].max()>VM: continue
        if izq: q[:,0]=q[:,0]-(1-UM)
        q=q/np.array([UM,VM])*W; T=P[list(f.vertices)]; a,b,c=q; x0,y0=np.maximum(np.floor(q.min(0)).astype(int)-3,0); x1,y1=np.minimum(np.ceil(q.max(0)).astype(int)+3,W-1); X,Y=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5); D=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(D)<1e-9: continue
        v=((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/D; w=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/D; u=1-v-w; e=.02+2.0/np.sqrt(abs(D)); k=(u>-e)&(v>-e)&(w>-e); ya=~np.isnan(M[y0:y1+1,x0:x1+1,0]); dentro=(u>=0)&(v>=0)&(w>=0); k=k&(dentro|~ya)
        M[y0:y1+1,x0:x1+1][k]=(u[...,None]*T[0]+v[...,None]*T[1]+w[...,None]*T[2])[k]; N[y0:y1+1,x0:x1+1][k]=np.array(f.normal[:])
    return M,N
nombres=[b for b in B if 'Hand' in b or 'inger' in b or 'humb' in b]; print(nombres[:40])
sal=Image.new('RGB',(W*2,W)); saln=Image.new('RGB',(W*2,W)); U=[]
for izq in(False,True):
    a=np.asarray(corte(orig,izq)).astype(float)/255; b=np.asarray(corte(cuerpo,izq)).astype(float)/255; piel=np.clip((b[...,0]-b[...,2]-.10)/.08,0,1)[...,None]; det=a-G(a,14); base=G(b,14); a=base+det*.95; a=a*piel+b*(1-piel)
    M,N=mapa(izq); m=~np.isnan(M[...,0]); g='L' if izq else 'R'; s=1 if izq else -1
    n=ruido3(M,.0016,3+izq); n2=fr(M,.012,8+izq); a=a*(1+(n-.5)[...,None]*.055+(n2-.5)[...,None]*np.array([.03,.07,.07]))
    P=np.nan_to_num(M,nan=9.); dors=(np.arange(W)[:,None]/W*VM>.1035)*np.ones((1,W),bool)   # isla de abajo: dorso
    for ded in('Thumb','Index','Middle','Ring','Pinky'):
        nf='01234'['Thumb Index Middle Ring Pinky'.split().index(ded)]; c=[f'Bip01 {g} Finger{nf}1',f'Bip01 {g} Finger{nf}2']; d3=B[c[-1]]; d2=B[c[-2]]
        ax=d3-d2; ax/=np.linalg.norm(ax); r=np.linalg.norm(np.cross(P-d3,ax),axis=-1); t=(P-d3)@ax; cerca=m&(r<(.0095 if ded=='Pinky' else .013))&(t>-.004)&(t<.030); L=t[cerca].max(); dd=cerca&dors&(t>L-.013); no=N[dd].mean(0); no-=ax*(no@ax); no/=np.linalg.norm(no); la=np.cross(ax,no)
        w=(P-d3)@la; w0=np.median(w[dd]); an=np.percentile(np.abs(w[dd]-w0),96); alto=(P-d3)@no; ln=.0125 if ded!='Thumb' else .0145; hw=an*.80; C=L-ln*.50+.0006
        x=(w-w0)/hw; y=(t-C)/(ln/2); q=np.abs(x)**2.6+np.where(y>0,np.abs(y)**3.2,np.abs(y)**2.2); arriba=cerca&((N@no)>.18)&dors
        una=np.clip((1-q)*7,0,1)*arriba; bor=np.clip(1-np.abs(q-1.08)/.30,0,1)*arriba; luna=np.clip(1-((x/.62)**2+((y+1.0)/.55)**2),0,1)*una; filo=np.clip((y-.72)/.12,0,1)*una
        col=np.array([.775,.590,.475])*(1+.10*np.clip(1-np.abs(x+.25)*2.2,0,1))[...,None]; col=col*(1-luna[...,None]*.45)+np.array([.87,.745,.64])*luna[...,None]*.45; col=col*(1-filo[...,None]*.6)+np.array([.90,.82,.74])*filo[...,None]*.6
        a=a*(1-bor[...,None]*.30)+bor[...,None]*.30*np.array([.50,.27,.21]); a=a*(1-una[...,None])+una[...,None]*col; print(g,ded,'largo',round(L*1000,1),'ancho',round(hw*2000,1),int(una.sum()))
    # sin costuras oscuras: rellena fuera de la malla con el borde
    f=np.nan_to_num(a); k=m.astype(float)
    for r in(2,4,8,16): 
        kk=G(k,r); f2=G(f*k[...,None],r)/np.maximum(kk,1e-3)[...,None]; z=(k<.5)&(kk>.02); f[z]=f2[z]; k=np.where(z,1.,k)
    sal.paste(Image.fromarray((np.clip(f,0,1)*255).astype('u1')),(W*izq,0)); saln.paste(corte(nor,izq),(W*izq,0))
sal.save('man/isabella_manos.jpg',quality=92); saln.save('man/isabella_manos_n.jpg',quality=92)
