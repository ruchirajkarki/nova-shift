"""Mist and the final colours of a place, laid over what places.py worked out."""
import sys,numpy as np
from PIL import Image
sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from noise import *
which,OUT,size=sys.argv[1],sys.argv[2],int(sys.argv[3])
L=np.load(OUT+'_light.npy').astype(float);P=np.load(OUT+'_where.npy').astype(float)
hit=P.sum(-1)>100;P=np.where(hit[...,None],P-8000,0)
h,w=L.shape[:2]
lat=np.radians(np.linspace(24,-72,h))[:,None]*np.ones((1,w));lon=np.linspace(-np.pi,np.pi,w)[None]*np.ones((h,1))
D=np.stack([np.cos(lat)*np.sin(lon),np.sin(lat),-np.cos(lat)*np.cos(lon)],-1)
d=np.where(hit,np.linalg.norm(P,axis=-1),1e5)
def through(d,low,thick,fall):
    """How much mist lies on the way: thick below a height, thinner and thinner above it."""
    y=D[...,1]*d;k=-y/fall;k=np.where(np.abs(k)<1e-4,1e-4,k)
    return thick*np.exp(np.clip(low/fall,-60,60))*d*np.where(k>50,np.exp(50.)/50,(np.exp(np.clip(k,-60,50))-1)/k)
if which=='deep':
    sun=np.array([-.52,.62,.42]);sun/=np.linalg.norm(sun)
    m=1-np.exp(-(d/520.)-through(np.minimum(d,3000),-86,.055,11.))
    glow=np.clip(D@sun,0,1)**6
    air=np.array([.030,.120,.105])+np.array([.20,.26,.17])*glow[...,None]*.6
    # Dark where it lies deep under the room, lighter far out where the light comes down.
    air=air*(.16+.95*np.clip((d-60)/620,0,1)**.8)[...,None]*(1-.35*np.clip((lat-.1)/.35,0,1))[...,None]
    c=np.minimum(L,1.2)*(1-m[...,None])*1.25+air*m[...,None]
    gain=np.array([1.0,.98,.92])
else:
    sun=np.array([-.72,.30,.42]);sun/=np.linalg.norm(sun)
    m=1-np.exp(-(d/2100.)**1.3);glow=np.clip(D@sun,0,1)**5
    air=np.array([.36,.33,.46])*(1-glow[...,None]*.6)+np.array([1.15,.62,.32])*glow[...,None]*.8
    m=np.where(hit,m,0);c=L*(1-m[...,None])+air*m[...,None]
    c=c*.62;gain=np.array([1.,.97,1.03])
c=c*gain
# The room stands in front, so the picture stays quiet and a little dark.
c=c*{'deep':.95,'open':.74}[which]
c=c/(1+c*.55)
c=np.clip(c,0,1);g=np.where(c<=.0031308,c*12.92,1.055*c**(1/2.4)-.055)
im=Image.fromarray((np.clip(g+(np.random.default_rng(1).random(g.shape)-.5)/255,0,1)*255+.5).astype('uint8'))
im=im.resize((size,int(round(size*96/360))),Image.LANCZOS);im.save(OUT+'_place.png');print(im.size)
