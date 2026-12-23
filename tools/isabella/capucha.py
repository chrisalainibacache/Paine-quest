"""Lo que atravesaba la capucha de Isabella vista de espalda: las correas de la mochila y la plancha de pelo que quedaba entre la capucha y la
mochila. Quita solo los triángulos tapados por la capucha; nada más del modelo cambia. Uso: python3 tools/isabella/capucha.py entrada.glb salida.glb"""
import sys
import json,struct,numpy as np
def rd(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; return json.loads(b[20:20+n]),bytearray(b[28+n:]),n
T={5126:('f4',4),5123:('u2',2),5125:('u4',4),5121:('u1',1)}; C={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def acc(j,bn,i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; d,s=T[a['componentType']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); k=C[a['type']]; assert v.get('byteStride',s*k)==s*k
    return np.frombuffer(bn,d,a['count']*k,o).reshape(-1,k).copy(),o
f,o_=sys.argv[1:3]; j,b,_=rd(f); full=bytearray(open(f,'rb').read()); base=len(full)-len(b)
p=[m for m in j['meshes'] if m['name']=='Correas'][0]['primitives'][0]; P=acc(j,b,p['attributes']['POSITION'])[0]; I,o=acc(j,b,p['indices']); I=I.reshape(-1,3); c=P[I].mean(1)
q=(c[:,1]>1.33)&(c[:,2]<-.055); n=I[~q]; a=j['accessors'][p['indices']]; print('fuera',q.sum(),'quedan',len(n))
new=np.concatenate([n,np.repeat(n[-1:,:1],q.sum(),0).repeat(3,1)]).astype(I.dtype)   # los que sobran quedan sin área: el archivo no cambia de tamaño
full[base+o:base+o+new.nbytes]=new.tobytes(); open(o_,'wb').write(full)
# y la plancha de pelo que queda debajo de la capucha, entre ella y la mochila
j,b,_=rd(o_); full=bytearray(open(o_,'rb').read())
for p in [m for m in j['meshes'] if m['name']=='Mesh.004'][0]['primitives']:
    if j['materials'][p['material']]['name']!='isa_pelo': continue
    P=acc(j,b,p['attributes']['POSITION'])[0]; I,o=acc(j,b,p['indices']); I=I.reshape(-1,3); T_=P[I]; c=T_.mean(1)
    q=(T_[:,:,1].max(1)<1.433)&(np.abs(c[:,0])>.011)&(np.abs(c[:,0])<.14)&(c[:,2]<-.13); n=I[~q]; print('pelo fuera',q.sum(),'quedan',len(n))
    new=np.concatenate([n,np.repeat(n[-1:,:1],q.sum(),0).repeat(3,1)]).astype(I.dtype); full[base+o:base+o+new.nbytes]=new.tobytes(); open(o_,'wb').write(full)
