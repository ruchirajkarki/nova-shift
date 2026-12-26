"""Surfaces that repeat: sawn stone for the faces where a room is cut through, raw rock for
what hangs under a floor, and riveted iron for gates. Worked out here, straight to the game."""
import numpy as np,sys
from PIL import Image
R=__import__('os').path.dirname(__import__('os').path.abspath(__file__))+'/../../art/real/';N=int(sys.argv[1]) if len(sys.argv)>1 else 512
u,v=np.meshgrid((np.arange(N)+.5)/N,(np.arange(N)+.5)/N)
def h(ix,iy,s):
    k=(ix*374761393+iy*668265263+s*144665)&0xffffffff;k=((k^(k>>13))*1274126177)&0xffffffff;return ((k^(k>>16))&0xffff)/65535.
def value(f,s,x=None,y=None,g=None):
    g=g or f;x=(u if x is None else x)*f;y=(v if y is None else y)*g;i,j=np.floor(x).astype(np.int64),np.floor(y).astype(np.int64);a,b=x-i,y-j;a=a*a*(3-2*a);b=b*b*(3-2*b)
    q=lambda di,dj:h((i+di)%f,(j+dj)%g,s);return ((q(0,0)*(1-a)+q(1,0)*a)*(1-b)+(q(0,1)*(1-a)+q(1,1)*a)*b)*2-1
def fbm(f,o,s,x=None,y=None,g=None):
    a=1.;t=0;z=0
    for k in range(o):z=z+a*value(f*2**k,s+k,x,y,(g or f)*2**k);t+=a;a*=.55
    return z/t
def worley(f,s,x=None,y=None):
    x=(u if x is None else x)*f;y=(v if y is None else y)*f;i,j=np.floor(x).astype(np.int64),np.floor(y).astype(np.int64);d1=np.full(x.shape,9.);d2=d1.copy();c=np.zeros(x.shape)
    for di in(-1,0,1):
        for dj in(-1,0,1):
            a,b=(i+di)%f,(j+dj)%f;d=np.hypot(i+di+h(a,b,s)-x,j+dj+h(a,b,s+1)-y);n=d<d1;d2=np.where(n,d1,np.minimum(d2,d));c=np.where(n,h(a,b,s+2),c);d1=np.minimum(d1,d)
    return d1,d2,c
def save(name,col,hgt,ao,depth):
    """hgt in cells, over a square of `depth` cells."""
    px=depth/N;gx=(np.roll(hgt,-1,1)-np.roll(hgt,1,1))/(2*px);gy=(np.roll(hgt,-1,0)-np.roll(hgt,1,0))/(2*px)
    k=1/np.sqrt(gx*gx+gy*gy+1);nx,ny=-gx*k,gy*k   # the picture's v runs down, the wall's up
    lines=np.stack([nx*.5+.5,ny*.5+.5,ao],-1);out=lambda a:Image.fromarray((np.clip(a,0,1)*255+.5).astype('uint8'))
    out(col).save(R+name+'-skin.webp',quality=86,method=6,exact=True);out(lines).save(R+name+'-lines.webp',quality=92,method=6)
    return out(col),out(lines)
sr=lambda c:np.array(c,float)
def soft(a,k):
    f=np.fft.fftfreq(N);g=np.exp(-2*(np.pi*k)**2*(f[:,None]**2+f[None]**2));return np.fft.ifft2(np.fft.fft2(a)*g).real
shown=[]
# Sawn stone: arcs left by the blade, a few seams, a chipped hollow here and there.
wx,wy=u+fbm(4,4,1)*.05,v+fbm(4,4,9)*.05
arc=np.sin((v*46+fbm(3,3,20)*1.6)*2*np.pi)*.5;d1,d2,c=worley(5,30,wx,wy);crack=np.clip(1-(d2-d1)/.03,0,1)*np.clip(value(3,33)*2+.2,0,1)
p1,_,pc=worley(26,36);pit=np.clip(.30-p1,0,1)*3*(pc>.72)
hg=fbm(4,5,40)*.05+arc*.006*(.5+.5*value(3,45))+fbm(32,3,46)*.008-crack*.035-pit*.03
t=np.clip(fbm(4,5,50)*1.3+.5,0,1)[...,None];col=sr([.62,.565,.47])*(1-t)+sr([.74,.70,.61])*t
bed=np.clip(fbm(2,5,55,None,wy,10)*2.2+.2,0,1)[...,None];col=col*(1-bed*.32)+sr([.45,.36,.27])*bed*.32
col=col*(1-crack*.6)[...,None]*(1-pit*.5)[...,None]*(1+fbm(64,2,60)*.10)[...,None]
shown+=save('cut',col,hg,np.clip(1-(soft(hg,6)-hg)*9-crack*.3,0,1),2.)
# Raw rock: broken plates over a rough body.
wx,wy=u+fbm(5,4,101)*.07,v+fbm(5,4,109)*.07;d1,d2,c=worley(4,130,wx,wy);e1,e2,c2=worley(11,135,wx,wy)
pl=np.clip((d2-d1)/.10,0,1);pl2=np.clip((e2-e1)/.12,0,1)
hg=(c-.5)*.16*pl+(pl-1)*.10+(c2-.5)*.05*pl2+(pl2-1)*.03+fbm(8,6,140)*.09
t=np.clip(fbm(4,5,150)*1.2+.5,0,1)[...,None];col=sr([.30,.275,.24])*(1-t)+sr([.50,.46,.39])*t;col=col*(.62+.5*c[...,None])*(1-.5*(1-pl))[...,None]*(1-.35*(1-pl2))[...,None]*(1+fbm(48,3,160)*.22)[...,None]
shown+=save('rock',col,hg,np.clip(1-(soft(hg,10)-hg)*7-(1-pl)*.35,0,1),3.)
# Iron: hammered plates two to a square, a rivet at each corner, worn bright, rusted in the seams.
px,py=np.abs(((u*2)%1)-.5),np.abs(((v*2)%1)-.5);seam=np.clip((np.maximum(px,py)-.468)/.02,0,1);rv=np.hypot(px-.40,py-.40);riv=np.sqrt(np.clip(1-(rv/.042)**2,0,1))
d1,_,_=worley(22,230);hg=-(d1*d1)*.02+fbm(6,4,240)*.018-seam*.05+riv*.04+fbm(40,3,241)*.004
rust=np.clip(fbm(6,5,250)*2.4-.25+seam*.9+np.clip(1-rv/.075,0,1)*(1-riv)*.7,0,1)[...,None]
col=sr([.115,.11,.115])*(1+fbm(20,4,255)*.45)[...,None];bright=np.clip(riv*1.3+np.clip((np.maximum(px,py)-.44)/.02,0,1)*(1-seam)*.6,0,1)[...,None]
col=col*(1-bright*.55)+sr([.42,.40,.37])*bright*.55;col=col*(1-rust*.75)+(sr([.26,.105,.045])*(1+fbm(24,4,260)*.5)[...,None])*rust*.75
shown+=save('iron',col,hg,np.clip(1-(soft(hg,5)-hg)*16-seam*.4,0,1),2.)
g=Image.new('RGB',(N*3,N*2));[g.paste(im.convert('RGB'),((i//2)*N,(i%2)*N)) for i,im in enumerate(shown)];g.resize((1200,800)).save('out/surfaces.png')
