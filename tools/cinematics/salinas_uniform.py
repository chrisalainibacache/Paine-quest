from PIL import Image,ImageFilter,ImageDraw,ImageFont
import numpy as np
R='/home/user/work/rb/'; S=2.048
def olive(im,mask,seed=1):
    a=np.asarray(im).astype(float)/255; L=a.mean(2)
    low=np.asarray(Image.fromarray((L*255).astype('uint8')).filter(ImageFilter.MedianFilter(9)).filter(ImageFilter.GaussianBlur(11))).astype(float)/255
    dark=np.asarray(Image.fromarray((L*255).astype('uint8')).filter(ImageFilter.MinFilter(3))).astype(float)/255
    crease=np.clip((dark-0.12)/0.18,0,1)*0.35+0.65
    rng=np.random.default_rng(seed); n=Image.fromarray((rng.random((26,26))*255).astype('uint8')).resize(im.size,Image.BICUBIC); n=np.asarray(n)/255.
    n2=np.asarray(Image.fromarray((rng.random((40,40))*255).astype('uint8')).resize(im.size,Image.BICUBIC))/255.
    base=np.ones_like(a)*np.array([.27,.29,.17]); base[n>.62]=[.17,.18,.11]; base[(n2>.70)]=[.25,.20,.13]
    out=base*(0.55+1.25*low)[...,None]*crease[...,None]*(0.93+0.14*rng.random(L.shape))[...,None]
    m=np.asarray(mask.filter(ImageFilter.GaussianBlur(3))).astype(float)[...,None]/255
    return Image.fromarray((np.clip(a*(1-m)+out*m,0,1)*255).astype('uint8'))
im=Image.open(R+'sm022_body_color_acu.tga').convert('RGB')
b=lambda *q:tuple(int(v*S) for v in q)
for dst,src in [((125,500,212,615),(60,520)),((790,505,875,612),(705,560)),((398,540,462,570),(400,660)),((535,538,610,570),(560,700)),((485,582,522,622),(420,640))]:
    w=dst[2]-dst[0];h=dst[3]-dst[1]; im.paste(im.crop(b(src[0],src[1],src[0]+w,src[1]+h)).resize((b(dst[2],0)[0]-b(dst[0],0)[0],b(0,dst[3])[1]-b(0,dst[1])[1])),b(dst[0],dst[1]))
mask=Image.new('L',im.size,255); d=ImageDraw.Draw(mask)
for r in [(0,845,235,1000),(205,850,420,1000),(238,690,322,1000),(580,850,760,1000),(678,690,762,1000),(760,845,1000,1000)]: d.rectangle(b(*r),fill=0)
out=olive(im,mask)
a=np.asarray(out).astype(float); bm=Image.new('L',im.size,0); d=ImageDraw.Draw(bm)
for r in [(238,690,322,1000),(205,865,420,1000),(580,865,760,1000),(678,690,762,1000)]: d.rectangle(b(*r),fill=255)
bm=np.asarray(bm)[...,None]/255.; a=a*(1-bm)+a*bm*np.array([.33,.29,.26]); out=Image.fromarray(a.astype('uint8'))
f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',22); d=ImageDraw.Draw(out)
for x,y in [(137,566),(799,566)]:
    p=b(x,y,x+66,y+26); d.rectangle(p,fill=(74,22,18),outline=(150,130,80),width=3); d.text(((p[0]+p[2])//2,(p[1]+p[3])//2),'MILICIA',font=f,fill=(205,185,130),anchor='mm')
out.save('/home/user/work/uni_body.png')
h=Image.open(R+'sm022_head_color_acu.tga').convert('RGB'); m=Image.new('L',h.size,0); d=ImageDraw.Draw(m)
d.polygon([b(*p) for p in [(0,455),(60,455),(150,500),(190,600),(240,620),(360,650),(560,676),(740,625),(790,570),(780,535),(1000,535),(1000,1000),(355,1000),(310,850),(335,795),(190,795),(115,745),(100,600),(0,575)]],fill=255)
d.rectangle(b(0,600,115,1000),fill=0); d.rectangle(b(0,790,335,1000),fill=0)
h=h.copy(); w=(850,575,930,612); h.paste(h.crop(b(850,650,930,687)),b(850,575)); olive(h,m,3).save('/home/user/work/uni_head.png')
x=Image.new('RGB',(1600,800)); x.paste(Image.open('/home/user/work/uni_body.png').resize((800,800)),(0,0)); x.paste(Image.open('/home/user/work/uni_head.png').resize((800,800)),(800,0)); x.save('/home/user/work/tex2.jpg')
