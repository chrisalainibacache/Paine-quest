"""Pantallas del teléfono de Isabella (app Recado, inventada)."""
from PIL import Image,ImageDraw,ImageFont
I='/usr/share/fonts/opentype/inter/Inter-'; F=lambda w,s: ImageFont.truetype(I+w+'.otf',s)
OC=(226,166,74); GR=(140,134,124); CL=(238,232,220); RO=(224,72,60)
def marco(im):
    """pone la pantalla dentro del marco negro, con esquinas redondas y cámara"""
    W,H=im.width+44,im.height+60; o=Image.new('RGB',(W,H),(5,5,6)); m=Image.new('L',im.size,0); ImageDraw.Draw(m).rounded_rectangle((0,0,im.width-1,im.height-1),70,fill=255); o.paste(im,(22,30),m); ImageDraw.Draw(o).ellipse((W/2-15,56,W/2+15,86),fill=(2,2,3),outline=(24,24,30),width=3); return o
def base(hora,bat,senal):
    im=Image.new('RGB',(720,1480),(15,13,11)); d=ImageDraw.Draw(im); d.text((52,40),hora,font=F('SemiBold',42),fill=CL); s=senal or 'Sin señal'; d.text((668,40),f'{bat}%',font=F('SemiBold',34),fill=RO if bat<10 else CL,anchor='ra'); d.text((575,40),s,font=F('SemiBold',34),fill=RO if not senal else GR,anchor='ra'); d.line((0,108,720,108),fill=(52,46,38),width=2); return im,d
def cab(d,quien,sub):
    d.ellipse((48,134,142,228),fill=(110,60,42)); d.text((95,181),quien[0],font=F('Bold',50),fill=CL,anchor='mm'); d.text((168,132),quien,font=F('Bold',48),fill=CL); d.text((168,192),sub,font=F('Regular',34),fill=GR); d.text((672,170),'RECADO',font=F('Bold',26),fill=OC,anchor='ra'); d.line((0,254,720,254),fill=(40,35,30),width=2)
def globo(d,y,t,mio=False,tam=45):
    f=F('Regular',tam); L=t.split('\n'); w=max(d.textlength(x,font=f) for x in L); h=len(L)*(tam+13)+34; x0=720-40-w-56 if mio else 40; d.rounded_rectangle((x0,y,x0+w+56,y+h),30,fill=(92,62,24) if mio else (44,40,36))
    for i,x in enumerate(L): d.text((x0+28,y+17+i*(tam+13)),x,font=f,fill=CL)
    return y+h+12
def boton(d,y,t,act=True): c=OC if act else (90,76,52); d.rounded_rectangle((50,y,670,y+112),34,outline=c,width=4); d.text((360,y+56),t,font=F('Bold',48),fill=c,anchor='mm')
def mensajes(hora,bat,senal,sub,msgs,pie=None,btn=None,quien='Paz'):
    im,d=base(hora,bat,senal); cab(d,quien,sub); y=272
    for m in msgs:
        k=m[0]
        if k=='>' : y=globo(d,y,m[1],True)
        elif k=='<': y=globo(d,y,m[1])
        elif k=='x': d.text((672,y-4),m[1],font=F('SemiBold',38),fill=RO,anchor='ra'); y+=60
        elif k=='h': d.text((44,y-2),m[1],font=F('Regular',33),fill=GR); y+=50
        elif k=='-': d.text((360,y+30),m[1],font=F('Italic',48),fill=(206,198,182),anchor='mm'); y+=70
    if btn: boton(d,1215,btn)
    if pie: d.text((360,1378),pie,font=F('Regular',36),fill=GR,anchor='mm')
    return marco(im)
def entrante(quien,hora,bat,senal='1 raya'):
    """llamada entrante: rechazar y contestar"""
    im,d=base(hora,bat,senal); d.ellipse((230,300,490,560),fill=(110,60,42)); d.text((360,430),quien[0],font=F('Bold',150),fill=CL,anchor='mm'); d.text((360,650),quien,font=F('Bold',84),fill=CL,anchor='mm'); d.text((360,735),'Llamada entrante',font=F('Regular',44),fill=GR,anchor='mm')
    for x,c,s in((190,(170,40,34),'Rechazar'),(530,(46,128,62),'Contestar')):
        d.ellipse((x-80,1080,x+80,1240),fill=c); d.rounded_rectangle((x-40,1145,x+40,1175),10,fill=CL); d.text((x,1290),s,font=F('Regular',34),fill=GR,anchor='mm')
    return marco(im)
def llamada(quien,estado,hora,bat,senal='1 raya'):
    im,d=base(hora,bat,senal); d.ellipse((230,300,490,560),fill=(110,60,42)); d.text((360,430),quien[0],font=F('Bold',150),fill=CL,anchor='mm'); d.text((360,650),quien,font=F('Bold',84),fill=CL,anchor='mm'); d.text((360,730),estado,font=F('Regular',40),fill=GR,anchor='mm'); d.ellipse((285,1130,435,1280),fill=(170,40,34)); d.rounded_rectangle((322,1190,398,1220),10,fill=CL); return marco(im)
