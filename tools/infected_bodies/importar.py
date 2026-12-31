# importar.py <tipo...>: huesos con nombres de siempre (mapa Biped) y texturas comprimidas para el teléfono, igual que Isabella
import re,sys,glob
A='/home/claude/paine-quest/assets/characters/infected/'
for t in sys.argv[1:]:
    f=A+t+'/'+t+'.glb.import'; s=open(f).read(); s=re.sub(r'_subresources=\{.*?\}\ngltf','_subresources={\n"nodes": {\n"PATH:%s/Skeleton3D": {\n"retarget/bone_map": Resource("res://assets/characters/bone_maps/biped_bone_map.tres")\n}\n}\n}\ngltf'%t.capitalize(),s,flags=re.S); open(f,'w').write(s)
    for g in glob.glob(A+t+'/*.jpg.import')+glob.glob(A+t+'/*.png.import'): s=open(g).read(); open(g,'w').write(s.replace('compress/mode=0','compress/mode=2'))
