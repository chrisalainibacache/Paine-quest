# malla.py: del cuerpo sano al infectado. Quita el casco, pone la mueca, hunde cara y cuello, muerde el cuello, desnuda y roe el antebrazo izquierdo.
# Deja base.npz (triángulos con UV y posición, para pintar) y base.blend (para exportar). Mira a -Y, izquierda = +X, z arriba.
import sys; sys.path.insert(0,'/home/claude/paine-quest/tools/cinematics'); sys.path.insert(0,'/home/user/work/obrero')
from blender_lib import *
import bmesh, numpy as np
reset(); T=R+'m107_'
a,m=avatar('Construction_Male_07_facial',{'body':mat('obrero_cuerpo',T+'body_color.tga',normal=T+'body_normal.tga'),'head':mat('obrero_cabeza',T+'head_color.tga',normal=T+'head_normal.tga',rough=.6)})
o=m[0]; kb=o.data.shape_keys.key_blocks
MUECA={'SR_21_Jaw_Open':.30,'AK_24_JawLeft':.35,'AU_10_UpperLipRaiser':.55,'AK_48_MouthUpperUpLeft':.6,'AK_50_NoseSneerLeft':.7,'AK_51_NoseSneerRight':.25,'AK_34_MouthLowerDownLeft':.7,'AK_35_MouthLowerDownRight':.4,
 'AK_46_MouthStretchLeft':.4,'SR_03_Cheek_Suck':.9,'AU_04_BrowLowerer':.45,'AU_41_LidDroop':.12,'AK_10_EyeBlinkRight':.18,'AK_17_EyeLookUpLeft':.25,'AK_16_EyeLookOutRight':.25,'HB_05_MouthDeflated':.3}
B=np.array([v.co[:] for v in kb['Basis'].data]); D=B.copy()
for k,w in MUECA.items(): D+=w*(np.array([v.co[:] for v in kb[k].data])-B)
o.shape_key_clear()
for v,p in zip(o.data.vertices,D): v.co=p
bm=bmesh.new(); bm.from_mesh(o.data); idx=[i for i,s in enumerate(o.material_slots) if 'helmet' in s.material.name]
bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.material_index in idx],context='FACES'); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS'); bm.to_mesh(o.data); bm.free()
bpy.context.view_layer.objects.active=o; o.active_material_index=idx[0]; bpy.ops.object.material_slot_remove()
# a metros, sin giros ni escalas
bpy.context.view_layer.update(); mw=o.matrix_world.copy(); o.parent=None; o.matrix_world=mw
for x in list(bpy.data.objects):
    if x not in (a,o): bpy.data.objects.remove(x,do_unlink=True)
bpy.ops.object.select_all(action='DESELECT'); a.select_set(True); o.select_set(True); bpy.context.view_layer.objects.active=a; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
H={b.name:np.array(b.head_local[:]) for b in a.data.bones}
E,W=H['Bip01 L Forearm'],H['Bip01 L Hand']; ax=(W-E)/np.linalg.norm(W-E); LEN=np.linalg.norm(W-E)
CUELLO=np.array([.062,-.020,1.545])   # centro de la mordida
# más malla donde hay carne a la vista
bm=bmesh.new(); bm.from_mesh(o.data)
def cerca(f):
    c=np.array(f.calc_center_median()[:]); d=c-E; t=d@ax/LEN; r=np.linalg.norm(d-(d@ax)*ax)
    return (.12<t<1.0 and r<.085 and c[0]>.3) or np.linalg.norm((c-CUELLO)*np.array([1,1,.8]))<.075
ed={e for f in bm.faces if cerca(f) for e in f.edges}
bmesh.ops.subdivide_edges(bm,edges=list(ed),cuts=1,use_grid_fill=True); bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>3])
# más malla en el pelo, para darle bulto
from PIL import Image, ImageFilter
hx=np.asarray(Image.open(T+'head_color.tga').convert('L').resize((512,512)).filter(ImageFilter.GaussianBlur(3))).astype(float)/255; uvl=bm.loops.layers.uv[0]
def es_pelo(co,uv): return np.clip((.36-hx[int(np.clip((1-uv[1])*512,0,511)),int(np.clip(uv[0]*512,0,511))])/.07,0,1)*np.clip((co[2]-1.665)/.02,0,1)*(1 if co[1]>-.055 else np.clip((co[2]-1.745)/.012,0,1))
ed={e for f in bm.faces if f.material_index==1 and f.loops[0][uvl].uv[1]>.42 and np.mean([es_pelo(l.vert.co,l[uvl].uv) for l in f.loops])>.45 for e in f.edges}
bmesh.ops.subdivide_edges(bm,edges=list(ed),cuts=1,use_grid_fill=True); bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>3])
bm.to_mesh(o.data); bm.free()
import azar, corte
V=np.array([v.co[:] for v in o.data.vertices]); N=np.array([v.normal[:] for v in o.data.vertices]); V0=V.copy(); NL=np.array([c.vector[:] for c in o.data.corner_normals])
body=np.zeros(len(V),bool)
for p in o.data.polygons:
    if p.material_index==0: body[list(p.vertices)]=True
# --- cara y cuello consumidos
cab=~body
def hundir(c,r,k,sel=cab,ejes=(1,1,1)):
    d=np.linalg.norm((V-np.array(c))/np.array(ejes),axis=1); w=np.clip(1-d/r,0,1); w=w*w*(3-2*w)*sel; V[:]-=N*(w*k)[:,None]
for s in (1,-1):
    hundir((s*.067,-.055,1.742),.045,.006); hundir((s*.050,-.075,1.665),.038,.0055)   # sienes y mejillas
    hundir((s*.045,-.045,1.575),.05,.004)
# --- pelo con bulto, en mechones pegoteados (vértices repetidos en la costura se mueven igual: el ruido va por posición)
uvc=np.zeros((len(V),2))
for lp in o.data.loops: uvc[lp.vertex_index]=o.data.uv_layers[0].data[lp.index].uv[:]
pe=np.array([es_pelo(V[i],uvc[i]) if cab[i] and uvc[i,1]>.42 else 0 for i in range(len(V))]); pe*=1-.9*np.clip(1-np.linalg.norm((V-np.array([.050,-.005,1.790]))/np.array([.8,1.6,1]),axis=1)/.040,0,1)**.5
AR=np.array([e.vertices[:] for e in o.data.edges]); ps=pe.copy()
for _ in range(4):
    s_=np.zeros(len(V)); c_=np.zeros(len(V)); np.add.at(s_,AR[:,0],ps[AR[:,1]]); np.add.at(s_,AR[:,1],ps[AR[:,0]]); np.add.at(c_,AR[:,0],1); np.add.at(c_,AR[:,1],1); ps=np.minimum(pe,.35*ps+.65*s_/np.maximum(c_,1))
ps=np.clip((ps-.25)/.7,0,1)**1.4*(.22+.78*np.clip((V[:,1]+.075)/.055,0,1)); V+=N*(ps*(.0025+.0085*corte.mechones(V)))[:,None]; np.savez('pelo.npz',V=V,N=N,ps=ps); print('pelo',(pe>.5).sum())
# --- mordida del cuello
az=azar.fbm(V*38,3); d=np.linalg.norm((V-CUELLO)*np.array([1,1,.85]),axis=1)*(1+.35*(az-.5)*2); w=np.clip(1-d/.050,0,1); w=np.minimum(1,w*2.2); V-=N*(w*(.013+.009*az))[:,None]
# --- antebrazo izquierdo: la manga termina rota y sale el brazo, roído
d=V-E; t=d@ax/LEN; rad=d-(d@ax)[:,None]*ax; r=np.linalg.norm(rad,axis=1); u=rad/np.maximum(r,1e-6)[:,None]
e1=np.cross(ax,[0,0,1.]); e1/=np.linalg.norm(e1); e2=np.cross(ax,e1); th=np.arctan2(u@e2,u@e1)
fin=corte.fin_manga(th)   # dónde se corta la manga
uvm=np.zeros((len(V),2)); 
for lp in o.data.loops: uvm[lp.vertex_index]=o.data.uv_layers[0].data[lp.index].uv[:]
manga=body&(t>.05)&(t<1.25)&(V[:,0]>.3)&(r<.10)&((1-uvm[:,1])*2048<1690)
piel=np.clip((t-fin)/.035,0,1)*manga
brazo=np.interp(t,[.2,.35,.55,.8,.95,1.02,1.12],[.047,.046,.041,.031,.0275,.0265,.0225])*(1+.10*np.cos(th*2))
c0=E+(t*LEN)[:,None]*ax
# centro real de la manga por tramos (el hueso no va justo al medio)
for k in range(12):
    q=manga&(abs(t-(k+.5)/12)<.07)
    if q.sum()>5:
        q2=manga&(abs(t-(k+.5)/12)<=.0417); cen=(V[q].max(0)+V[q].min(0))/2; off=cen-E; off-=(off@ax)*ax; c0[q2]=E+(t[q2]*LEN)[:,None]*ax+off*(1-.75*np.clip((t[q2]-.75)/.25,0,1))[:,None]
q=V-c0; q-=(q@ax)[:,None]*ax; rr=np.linalg.norm(q,axis=1); q/=np.maximum(rr,1e-6)[:,None]
roe=np.exp(-((t-.62)/.13)**2)*np.clip(np.cos(th-1.9)*1.6,0,1)   # bocado
nr=np.minimum(rr,brazo)-roe*(.010+.006*azar.fbm(V*60,9))
V=np.where((piel>0)[:,None],V*(1-piel[:,None])+(c0+((V-c0)@ax)[:,None]*ax+q*nr[:,None])*piel[:,None],V)
from mathutils.bvhtree import BVHTree
mano=body&(V0[:,0]>.45)&((1-uvm[:,1])*2048>=1690)&(uvm[:,0]*2048>1560); tm=[p.vertices[:] for p in o.data.polygons if all(mano[i] for i in p.vertices)]
bv=BVHTree.FromPolygons([Vector(v) for v in V],tm); fin_=np.nonzero(manga&(t>.80))[0]; print('mano',mano.sum(),len(tm),'borde',len(fin_),'t max',t[fin_].max().round(2))
tq=t[mano].min(); print('la mano empieza en t',tq.round(2))
for i in fin_:
    co,no,_,d_=bv.find_nearest(Vector(V[i])); w_=np.clip((t[i]-.86)/.08,0,1)
    if co is not None and w_>0: V[i]=V[i]*(1-w_)+(np.array(co[:])-np.array(no[:])*.0004)*w_
lab=manga&(piel==0)&(t>fin-.05); V+=u*(lab*.004)[:,None]   # el borde de la manga queda despegado
for v,p in zip(o.data.vertices,V): v.co=p
o.data.update()
# normales: suaves (soldando costuras) donde se movió la malla; las de fábrica en el resto
me=o.data; me.calc_loop_triangles(); TR=np.array([l.vertices[:] for l in me.loop_triangles]); fn=np.cross(V[TR[:,1]]-V[TR[:,0]],V[TR[:,2]]-V[TR[:,0]]); key=np.unique(np.round(V*4000).astype(int),axis=0,return_inverse=True)[1].reshape(-1); ac=np.zeros((key.max()+1,3))
for q_ in range(3): np.add.at(ac,key[TR[:,q_]],fn)
sv=ac[key]; sv/=np.maximum(np.linalg.norm(sv,axis=1,keepdims=True),1e-12); mov=np.linalg.norm(V-V0,axis=1)>.0003; AR=np.array([e.vertices[:] for e in me.edges]); mv2=mov.copy(); mv2[AR[:,0]]|=mov[AR[:,1]]; mv2[AR[:,1]]|=mov[AR[:,0]]
# en la muñeca, antebrazo y mano comparten sombra: cada uno toma el promedio de lo que tiene al lado
from scipy.spatial import cKDTree
mu=np.nonzero((manga&(t>.86))|(mano&(t<1.12)))[0]; kd=cKDTree(V[mu]); 
for i in mu: j=mu[kd.query_ball_point(V[i],.011)]; w_=np.exp(-(np.linalg.norm(V[j]-V[i],axis=1)/.006)**2); n_=(sv[j]*w_[:,None]).sum(0); N[i]=n_/np.linalg.norm(n_); mv2[i]=True
sv[mu]=N[mu]; LV=np.array([l.vertex_index for l in me.loops]); NL=np.where(mv2[LV][:,None],sv[LV],NL); me.normals_split_custom_set([tuple(n_) for n_ in NL])
np.savez('manga.npz',E=E,ax=ax,LEN=LEN,e1=e1,e2=e2,CUELLO=CUELLO)
me=o.data; me.calc_loop_triangles(); uv=me.uv_layers[0].data
tri=np.array([lt.vertices[:] for lt in me.loop_triangles]); lo=np.array([lt.loops[:] for lt in me.loop_triangles]); mi=np.array([lt.material_index for lt in me.loop_triangles])
np.savez('base.npz',P=V[tri],N=NL[lo],UV=np.array([l.uv[:] for l in uv])[lo],M=mi)
print('TRIS',len(tri),(mi==0).sum(),(mi==1).sum(),'vert',len(V))
o.name='Cuerpo'
import pelo
sel=np.nonzero(cab&(uvc[:,1]>.42)&(pe>.30)&(V[:,2]>1.70))[0]; w_=pe[sel]*(1+.9*np.exp(-((V[sel,1]+.060)/.022)**2)+.8*np.clip((V[sel,2]-1.77)/.03,0,1)); P_,Q_,F_,U_=pelo.tarjetas(V[sel],sv[sel],w_,96)
hm=bpy.data.meshes.new('Pelo'); hm.from_pydata([tuple(p) for p in P_],[],F_); ul=hm.uv_layers.new(name=me.uv_layers[0].name)
for l in hm.loops: ul.data[l.index].uv=U_[l.vertex_index]
Q_/=np.linalg.norm(Q_,axis=1,keepdims=True); hm.normals_split_custom_set_from_vertices([tuple(q) for q in Q_]); hm.materials.append(bpy.data.materials.new('pelo')); ho=bpy.data.objects.new('Pelo',hm); bpy.context.collection.objects.link(ho)
g=ho.vertex_groups.new(name='Bip01 Head'); g.add(list(range(len(P_))),1.0,'REPLACE'); ho.modifiers.new('a','ARMATURE').object=a; ho.parent=a; print('mechones',len(F_)//2)
pelo.textura('/home/user/work/obrero/pelo.png')
bpy.ops.wm.save_as_mainfile(filepath='/home/user/work/obrero/base.blend')
