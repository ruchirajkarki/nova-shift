"""Packs what was baked for the game: colour with glow, and normal with shade, two pictures each."""
from PIL import Image,ImageFilter
import sys
O='out/';R=__import__('os').path.dirname(__import__('os').path.abspath(__file__))+'/../../art/real/'
def save(im,name,q=86):
    # Where the fourth channel is nought, the game's own packing would throw the colour away.
    # It is packed without loss, so without its grain and in sixteen steps it is half as big.
    if im.mode=='RGBA':im.putalpha(im.getchannel('A').filter(ImageFilter.MedianFilter(3)).point(lambda v:max(round(round(v/255*16)/16*255),2)))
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
    if w in('keeper','socket','locksmith','builder','villager','follower'):
        c=Image.open(O+w+'_albedo.png').convert('RGB');n=c.size[0]
        if w not in('socket','builder','villager'):c.putalpha(Image.open(O+w+'_glow.png').convert('L'))
        save(c,w+'-skin');lines(w,n);import shutil;shutil.copy(O+w+'.glb',R+w+'.glb')
