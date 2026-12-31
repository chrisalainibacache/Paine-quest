import numpy as np
from azar import fbm
def fin_manga(th): return .34+.10*np.sin(th*2+.7)+.12*(fbm(np.stack([np.cos(th)*2.2,np.sin(th)*2.2,th*0+4],1),5)-.5)*2
def mechones(P,o=3):
    """pelo apelmazado: 0 en los surcos, 1 en la punta de cada mechón. Los mechones caen hacia atrás y hacia abajo."""
    W=np.array(P,'f4'); W=W+(np.stack([fbm(W*40,201,2),fbm(W*40,202,2),fbm(W*40,203,2)],1)-.5)*.02
    a=1-abs(2*fbm(W*np.array([95,42,55]),204,o)-1); return np.clip((a-.45)/.5,0,1)
