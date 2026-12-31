# malla.py <tipo>: del cuerpo sano al infectado (sirve para cualquier Rocketbox). Deja <tipo>/base.npz para pintar y <tipo>/base.blend para exportar.
import sys,os,glob; sys.path[:0]=['/home/claude/paine-quest/tools/cinematics','/home/user/work/inf']
from blender_lib import *
import bmesh, numpy as np
from tipos import T as TT, RB
import azar
t_=sys.argv[1]; C=TT[t_]; azar.OFF=C['sem']; D='/home/user/work/inf/'+t_+'/'; os.makedirs(D,exist_ok=True); S_=C['esp']; F=RB+C['src']; TX=F+'/Textures/'+C['pre']+'_'
reset(); ob,_=imp(glob.glob(F+'/Export/*_facial.fbx')[0]); a=[x for x in ob if x.type=='ARMATURE'][0]; o=[x for x in ob if x.type=='MESH'][0]
for x in ob: x.animation_data_clear()
kb=o.data.shape_keys.key_blocks; L,R_=('Left','Right') if S_>0 else ('Right','Left')
MUECA={'SR_21_Jaw_Open':.30,('AK_24_JawLeft' if S_>0 else 'AK_26_JawRight'):.35,'AU_10_UpperLipRaiser':.55,('AK_48_MouthUpperUpLeft' if S_>0 else 'AK_49_MouthUpperUpRight'):.6,'AK_50_NoseSneerLeft':.7 if S_>0 else .25,'AK_51_NoseSneerRight':.25 if S_>0 else .7,'AK_34_MouthLowerDownLeft':.7,'AK_35_MouthLowerDownRight':.4,
 'AK_46_MouthStretchLeft':.4,'SR_03_Cheek_Suck':.9,'AU_04_BrowLowerer':.45,'AU_41_LidDroop':.12,'AK_10_EyeBlinkRight':.18,'AK_17_EyeLookUpLeft':.25,'AK_16_EyeLookOutRight':.25,'HB_05_MouthDeflated':.3}
MUECA.update(C.get('mueca',{}))
B=np.array([v.co[:] for v in kb['Basis'].data]); Dv=B.copy()
for k,w in MUECA.items():
    if k in kb: Dv+=w*(np.array([v.co[:] for v in kb[k].data])-B)
    else: print('FALTA',k)
o.shape_key_clear()
for v,p in zip(o.data.vertices,Dv): v.co=p
# materiales: 0 cuerpo, 1 cabeza, 2 pelo suelto o casco
orden=['_body','_head','_opacity','_helmet']; viejo=[s.material.name for s in o.material_slots]; quita=C.get('quitar',[])
bm=bmesh.new(); bm.from_mesh(o.data); q=[f for f in bm.faces if any(k in viejo[f.material_index] for k in quita)]
if q: bmesh.ops.delete(bm,geom=q,context='FACES'); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
nue={i:[j for j,k in enumerate(orden) if k in n][0] for i,n in enumerate(viejo)}; pres=sorted({nue[f.material_index] for f in bm.faces})
for f in bm.faces: f.material_index=pres.index(nue[f.material_index]); f.smooth=True
bm.to_mesh(o.data); bm.free(); mi_=np.zeros(len(o.data.polygons),int); o.data.polygons.foreach_get('material_index',mi_); o.data.materials.clear()
for j in pres: o.data.materials.append(mat('zz'+orden[j],glob.glob(TX+orden[j][1:]+'_color*.tga')[0],alpha=j==2))
o.data.polygons.foreach_set('material_index',mi_)
bpy.context.view_layer.update(); mw=o.matrix_world.copy(); o.parent=None; o.matrix_world=mw
for x in list(bpy.data.objects):
    if x not in (a,o): bpy.data.objects.remove(x,do_unlink=True)
bpy.ops.object.select_all(action='DESELECT'); a.select_set(True); o.select_set(True); bpy.context.view_layer.objects.active=a; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
# --- espacio del obrero: cada hueso de este cuerpo calza con el mismo hueso de aquel, así las heridas caen en el mismo lugar del cuerpo
ref=np.load('/home/user/work/inf/ref.npz'); bn=[g.name for g in o.vertex_groups]
def pesos(me):
    W=np.zeros((len(me.vertices),len(bn)))
    for v in me.vertices:
        for g in v.groups: W[v.index,g.group]=g.weight
    return W/np.maximum(W.sum(1,keepdims=True),1e-6)
X_=[ (ref[n]@np.linalg.inv(np.array(a.data.bones[n].matrix_local))) if n in ref and n in a.data.bones else np.eye(4) for n in bn]
eO=(ref['Bip01 LEye'][:3,3]+ref['Bip01 REye'][:3,3])/2; hd=X_[bn.index('Bip01 Head')]; eT=[hd[:3,:3]@np.array(a.data.bones['Bip01 %sEye'%s].head_local)+hd[:3,3] for s in 'LR']; esc=np.linalg.norm(ref['Bip01 LEye'][:3,3]-ref['Bip01 REye'][:3,3])/np.linalg.norm(eT[0]-eT[1]); eT=(eT[0]+eT[1])/2; print('ojos',eT.round(3),eO.round(3),'escala',esc.round(3))
CAB=[i for i,n in enumerate(bn) if n=='Bip01 Head' or (n in a.data.bones and any(p.name=='Bip01 Head' for p in a.data.bones[n].parent_recursive))]
grupo=lambda *c: [i for i,n in enumerate(bn) if any(k in n for k in c)]
def espacio(V,W):
    q=np.zeros_like(V)
    for i,M in enumerate(X_):
        if W[:,i].any(): q+=W[:,i:i+1]*(V@M[:3,:3].T+M[:3,3])
    w=W[:,CAB].sum(1)[:,None]; q=q*(1-w)+w*((q-eT)*esc+eO); return q*np.array([S_,1,1])
# más malla en la mordida del cuello
CUELLO=np.array([.062,-.020,1.545]); W=pesos(o.data); V=np.array([v.co[:] for v in o.data.vertices]); Q=espacio(V,W)
if 'cuello' in C['cara']:
    bm=bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); ed={e for f in bm.faces if f.material_index==1 and np.linalg.norm((Q[[v.index for v in f.verts]].mean(0)-CUELLO)*np.array([1,1,.8]))<.072 for e in f.edges}
    bmesh.ops.subdivide_edges(bm,edges=list(ed),cuts=1,use_grid_fill=True); bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>3]); bm.to_mesh(o.data); bm.free()
me=o.data; W=pesos(me); V=np.array([v.co[:] for v in me.vertices]); N=np.array([v.normal[:] for v in me.vertices]); V0=V.copy(); NL=np.array([c.vector[:] for c in me.corner_normals]); Q=espacio(V,W)
head=np.zeros(len(V),bool); 
for p in me.polygons:
    if p.material_index==1: head[list(p.vertices)]=True
ojo=W[:,grupo('LEye','REye')].sum(1); ojo-=W[:,grupo('Blink')].sum(1); ojo=np.clip(ojo,0,1)
def hundir(c,r,k,sel=head&(ojo<.5)):
    d=np.linalg.norm(Q-np.array(c),axis=1); w=np.clip(1-d/r,0,1); w=w*w*(3-2*w)*sel; V[:]-=N*(w*k)[:,None]
fl=C.get('flaco',1.0)
for s in (1,-1): hundir((s*.067,-.055,1.742),.045,.006*fl); hundir((s*.050,-.075,1.665),.038,.0055*fl); hundir((s*.045,-.045,1.575),.05,.004*fl)
if 'cuello' in C['cara']:
    az=azar.fbm(Q*38,3); d=np.linalg.norm((Q-CUELLO)*np.array([1,1,.85]),axis=1)*(1+.35*(az-.5)*2); w=np.minimum(1,np.clip(1-d/.050,0,1)*2.2)*head; V-=N*(w*(.011+.008*az))[:,None]
g=C.get('gordo',0)   # panza y pecho anchos
if g:
    tor=W[:,grupo('Spine','Pelvis')].sum(1)+.7*W[:,grupo('Clavicle')].sum(1)+.5*W[:,grupo('Thigh')].sum(1); f=np.exp(-((Q[:,2]-1.12)/.17)**2)*(.55+.45*np.clip(-N[:,1],0,1))+.45*np.exp(-((Q[:,2]-1.36)/.12)**2); V+=(N*np.array([.72,1.12,.3]))*(tor*f*g)[:,None]
    bz=W[:,grupo('UpperArm','Forearm')].sum(1)*(1-head); V+=N*(bz*.35*g)[:,None]; ck=head*np.exp(-((Q[:,2]-1.55)/.05)**2); V+=N*(ck*.25*g)[:,None]; pn=W[:,grupo('Thigh','Pelvis')].sum(1)*np.clip((1.05-Q[:,2])/.10,0,1)*np.clip((Q[:,2]-.45)/.25,0,1)+.5*W[:,grupo('Calf')].sum(1)*np.clip((Q[:,2]-.15)/.2,0,1); V+=N*np.array([1,1,.2])*(pn*.38*g)[:,None]; pp=head*np.exp(-(((Q[:,2]-1.615)/.03)**2+((np.abs(Q[:,0])-.035)/.03)**2)); V+=N*(pp*.12*g)[:,None]
for v,p in zip(me.vertices,V): v.co=p
me.update()
me.calc_loop_triangles(); TR=np.array([l.vertices[:] for l in me.loop_triangles]); fn=np.cross(V[TR[:,1]]-V[TR[:,0]],V[TR[:,2]]-V[TR[:,0]]); key=np.unique(np.round(V*4000).astype(int),axis=0,return_inverse=True)[1].reshape(-1); ac=np.zeros((key.max()+1,3))
for q_ in range(3): np.add.at(ac,key[TR[:,q_]],fn)
sv=ac[key]; sv/=np.maximum(np.linalg.norm(sv,axis=1,keepdims=True),1e-12); mov=np.linalg.norm(V-V0,axis=1)>.0003; AR=np.array([e.vertices[:] for e in me.edges]); mv2=mov.copy(); mv2[AR[:,0]]|=mov[AR[:,1]]; mv2[AR[:,1]]|=mov[AR[:,0]]
if g: mv2&=~((W[:,grupo('Spine','Pelvis','Clavicle','Thigh','UpperArm','Forearm')].sum(1)>.5)&~head)   # la ropa inflada guarda las sombras de sus pliegues
LV=np.array([l.vertex_index for l in me.loops]); NL=np.where(mv2[LV][:,None],sv[LV],NL); me.normals_split_custom_set([tuple(n_) for n_ in NL])
# islas de la textura (para distinguir gorra, manga, pantalón...)
lo=np.array([lt.loops[:] for lt in me.loop_triangles]); mi=np.array([lt.material_index for lt in me.loop_triangles]); UV=np.array([l.uv[:] for l in me.uv_layers[0].data])
kk=np.unique(np.concatenate([np.round(UV*8192).astype(int),np.zeros((len(UV),1),int)],1),axis=0,return_inverse=True)[1].reshape(-1); pa=np.arange(kk.max()+1)
def raiz(i):
    while pa[i]!=i: pa[i]=pa[pa[i]]; i=pa[i]
    return i
for a_,b_,c_ in kk[lo]:
    r=raiz(a_); pa[raiz(b_)]=r; pa[raiz(c_)]=r
isl=np.array([raiz(i) for i in kk[lo][:,0]])+100000*mi; isl=np.unique(isl,return_inverse=True)[1]
G=np.stack([W[:,grupo('Hand','Finger')].sum(1),W[:,grupo('Foot','Toe')].sum(1),ojo,W[:,grupo('UpperArm','Forearm')].sum(1)],1)
np.savez(D+'base.npz',P=V[TR],Q=Q[TR],N=NL[lo],UV=UV[lo],M=mi,G=G[TR],I=isl)
for i in range(isl.max()+1):
    k=isl==i
    if k.sum()>30: u=UV[lo][k].reshape(-1,2); q_=Q[TR][k].reshape(-1,3); print('isla',i,'mat',mi[k][0],'tri',k.sum(),'uv x%.2f-%.2f y%.2f-%.2f'%(u[:,0].min(),u[:,0].max(),1-u[:,1].max(),1-u[:,1].min()),'z %.2f-%.2f x %.2f-%.2f'%(q_[:,2].min(),q_[:,2].max(),q_[:,0].min(),q_[:,0].max()))
print('TRIS',len(TR),[int((mi==i).sum()) for i in range(len(pres))]); o.name='Cuerpo'; bpy.ops.wm.save_as_mainfile(filepath=D+'base.blend')
# sombra de contacto horneada
s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=20; s.cycles.use_denoising=False; s.world.light_settings.distance=.35; ims=[]
for i,sl in enumerate(o.material_slots):
    nt=sl.material.node_tree; im=bpy.data.images.new('ao%d'%i,1024,1024); t=nt.nodes.new('ShaderNodeTexImage'); t.image=im; nt.nodes.active=t; t.select=True; ims.append(im)
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.bake(type='AO',margin=8,use_clear=True)
for i,im in enumerate(ims[:2]): im.filepath_raw=D+'ao%d.png'%i; im.file_format='PNG'; im.save()
