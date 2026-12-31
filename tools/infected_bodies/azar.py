# ruido 3D sin costuras: se evalúa en la posición del cuerpo, no en la textura
import numpy as np
from scipy.ndimage import map_coordinates
_T={}; OFF=0   # OFF: semilla propia de cada infectado
def ruido(P,s=0):
    s=s+OFF
    if s not in _T:
        q=np.random.RandomState(s).rand(48,48,48).astype('f4'); q[47]=q[0]; q[:,47]=q[:,0]; q[:,:,47]=q[:,:,0]; _T[s]=q
    Q=np.asarray(P,dtype='f4'); F=np.floor(Q); f=Q-F; f=f*f*(3-2*f); return map_coordinates(_T[s],np.mod(F+f,47.0).T,order=1,mode='wrap')
def fbm(P,s=0,o=4,g=.5):
    a=0; w=1; t=0; P=np.asarray(P,dtype='f4')
    for i in range(o): a=a+w*ruido(P*(2.03**i)+i*7.3,s+i); t+=w; w*=g
    return a/t
