"""Packs what was baked for the game: colour with glow, and normal with shade, two pictures each."""
from PIL import Image
import sys
O='out/';R=__import__('os').path.dirname(__import__('os').path.abspath(__file__))+'/../../art/real/'
def save(im,name,q=86):
    # Where the fourth channel is nought, the game's own packing would throw the colour away.
    if im.mode=='RGBA':im.putalpha(im.getchannel('A').point(lambda v:max(v,2)))
    im.save(R+name+'.webp',quality=q,method=6,exact=True)
def shade(im):
    """Some faces come out of the oven pitch black, where a ray started inside the sculpture.
    They take their shade from what is round them."""
    import numpy as np
    f=np.fft.rfftfreq(im.width),np.fft.fftfreq(im.height)[:,None]
    soft=lambda a,k:np.fft.irfft2(np.fft.rfft2(a)*np.exp(-2*(np.pi*k)**2*(f[0]**2+f[1]**2)),a.shape)
    a=np.asarray(im).astype(float)/255;ok=(a>.035).astype(float);out=a*ok;need=1-ok
    for k in(2,5,12,30,70):
        w=soft(ok,k);v=soft(a*ok,k)/np.maximum(w,1e-4);hit=(need>0)&(w>.02);out=np.where(hit,v,out);need=np.where(hit,0,need)
    return Image.fromarray((np.clip(out,0,1)*255+.5).astype('uint8'))
def lines(name,size):
    n=Image.open(O+name+'_normal.png').convert('RGB').resize((size,size),Image.LANCZOS);a=shade(Image.open(O+name+'_ao.png').convert('L')).resize((size,size),Image.LANCZOS)
    r,g,_=n.split();save(Image.merge('RGB',(r,g,a)),name+'-lines',92)
for w in sys.argv[1:]:
    if w=='nova':
        c=Image.open(O+'nova_albedo.png').convert('RGB');c.putalpha(Image.open(O+'nova_glow.png').convert('L'));save(c,'nova-skin');lines('nova',1024)
    if w=='stone':
        save(Image.open(O+'stone_albedo.png').convert('RGB').resize((1024,1024),Image.LANCZOS),'stone-skin');lines('stone',1024)
    if w=='king':
        c=Image.open(O+'king_albedo.png').convert('RGB');c.putalpha(Image.open(O+'king_metal.png').convert('L'));save(c,'king-skin');lines('king',1024)
    if w in('canyon','gorge'):
        import numpy as np
        a=np.asarray(Image.open(O+w+'.png').convert('RGB')).astype(float)/255
        # Graded for the game here, so the phone has nothing left to work out.
        k={'canyon':(1.25,[.33,.37,.41]),'gorge':(1.2,[.32,.31,.35])}[w]
        lin=np.where(a<=.04045,a/12.92,((a+.055)/1.055)**2.4)**k[0]*np.array(k[1])
        g=np.where(lin<=.0031308,lin*12.92,1.055*lin**(1/2.4)-.055)
        g=g+(np.random.default_rng(1).random(g.shape)-.5)/255
        save(Image.fromarray((np.clip(g,0,1)*255+.5).astype('uint8')),w,{'canyon':98,'gorge':95}[w])
    if w in('deep','open'):
        from PIL import ImageFilter;im=Image.open(O+w+'_place.png').convert('RGB')
        # A touch out of focus, or the edges would show their steps when it is drawn large.
        im=im.filter(ImageFilter.GaussianBlur(im.width/3400));save(im,w,90)
        # What mirrors see: the same, small, with the sky and the ground carried on.
        t=im.resize((256,68),Image.LANCZOS);a=Image.new('RGB',(256,128))
        a.paste(t.crop((0,0,256,1)).resize((256,47)),(0,0));a.paste(t,(0,47));a.paste(t.crop((0,67,256,68)).resize((256,13)),(0,115));save(a,'around-'+w,88)
    if w in('keeper','socket','locksmith','builder','villager','follower'):
        c=Image.open(O+w+'_albedo.png').convert('RGB');n=c.size[0]
        if w not in('socket','builder','villager'):c.putalpha(Image.open(O+w+'_glow.png').convert('L'))
        save(c,w+'-skin');lines(w,n);import shutil;shutil.copy(O+w+'.glb',R+w+'.glb')
    if w=='around':
        save(Image.open(O+'around.png').convert('RGB'),'around-flat',88)
        save(Image.open(O+'gorge-around.png').convert('RGB').resize((256,128),Image.LANCZOS),'around-line',88)
