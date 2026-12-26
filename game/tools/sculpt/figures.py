"""Everybody but Nova and the King: sculpted as distance fields and baked on to light meshes.
  figures.py keeper|socket|locksmith|builder|villager|follower [preview]"""
import bpy,sys,numpy as np,math,time
sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from noise import *
from skimage.measure import marching_cubes
from mathutils import Vector,Matrix
OUT='out/';NAME=sys.argv[1];PREVIEW='preview' in sys.argv;t=time.time()
clip=np.clip
def smin(a,b,k):
    h=clip(.5+.5*(b-a)/k,0,1);return b*(1-h)+a*h-k*h*(1-h)
def smax(a,b,k):return -smin(-a,-b,k)
def ell(p,c,r):
    r=np.array(r,float);q=p-np.array(c);a=np.linalg.norm(q/r,axis=-1);b=np.linalg.norm(q/(r*r),axis=-1);return a*(a-1)/np.maximum(b,1e-6)
def cap(p,a,b,ra,rb):
    a=np.array(a,float);b=np.array(b,float);ab=b-a;k=clip(((p-a)@ab)/(ab@ab),0,1);return np.linalg.norm(p-a-k[...,None]*ab,axis=-1)-(ra+(rb-ra)*k)
def chain(p,pts,k):
    d=None
    for (a,ra),(b,rb) in zip(pts[:-1],pts[1:]):
        c=cap(p,a,b,ra,rb);d=c if d is None else smin(d,c,k)
    return d
def both(p):return np.concatenate([np.abs(p[...,0:1]),p[...,1:]],-1)
def step(x,a,b):
    k=clip((x-a)/(b-a),0,1);return k*k*(3-2*k)
def robe(p,top,bottom,rt,rb,folds,seed,deep=.10,spine=None):
    """A gown hanging from the shoulders: the folds grow deeper on the way down."""
    x,y,z=p[...,0],p[...,1],p[...,2]
    if spine is not None:z=z-spine(y)
    k=clip((top-y)/(top-bottom),0,1);a=np.arctan2(x,z);r=np.hypot(x,z*1.08)
    w=a*folds+np.sin(a*3+seed)*.8+k*np.sin(a*2+seed*2)*.7
    out=rt+(rb-rt)*k**.85+deep*k**.9*(np.sin(w)*.6+np.sin(w*2.1+seed)*.22)
    d=(r-out)*.62
    d=smax(d,y-top,.18);return smax(d,bottom-y+.03*np.sin(a*5+seed),.05)
# ---- the figures: bounds, cells across the longest side, points on the light mesh, field, colours
def weave(s,n):
    """Rough cloth: threads, wear and dust."""
    f=value(s*np.array([70,12,70.]),71)*.5+value(s*np.array([14,80,14.]),72)*.5
    return f
class Keeper:
    lo,hi=(-.5,-2.1,-1.7),(8.6,2.1,2.35);cells=420;tris=4200;size=1024;ao=.5
    EYE=np.array([.72,0,1.376]);ER=1.05
    def field(self,p):
        x=p[...,0];q=p.copy();q[...,1]*=1/(1+.16*step(x,.3,2.6));q[...,2]*=1
        d=cap(q,(1.5,0,0),(9.5,0,0),1.6,1.62)
        d=smin(d,ell(q,(1.05,-.12,0),(1.45,1.18,1.22)),.35)       # a blunt old snout
        for i in range(5):                                          # heavy plates, each over the next
            c=2.35+i*1.32+.12*np.sin(np.arctan2(p[...,1],p[...,2])*2+i);r=np.hypot(q[...,1],q[...,2])
            d=np.minimum(d,smax(r-(1.62+.17*(1-clip((x-c)/1.25,0,1))**.8),np.abs(x-c-.62)-.66,.09))
        jag=.06*np.sin(p[...,2]*7)+.04*np.sin(p[...,2]*17)
        m=np.maximum(np.abs(p[...,1]+.52+jag*.5-.10*(x-.2))-.045,np.maximum(x-1.55,-(d+.38)));d=smax(d,-m,.07)   # the mouth
        for i in range(9):                                          # and its teeth
            a=-1.25+i*.3125;at=(.55-1.05*math.cos(a)+.30,-.52,1.05*math.sin(a));d=np.minimum(d,cap(p,(at[0],-.42,at[2]),(at[0]+.02,-.66-.05*(i%3),at[2]),.075,.02))
        e=np.linalg.norm(p-self.EYE,axis=-1)
        ring=np.hypot(np.hypot(p[...,0]-self.EYE[0],(p[...,1]-self.EYE[1])*1.04)-1.10,(p[...,2]-self.EYE[2]+.18)*.8)-.27
        d=smin(d,ring,.24);d=smin(d,chain(p,[((-.35,.95,1.35),.12),((.7,1.30,1.62),.24),((1.95,1.0,1.3),.12)],.1),.2)
        return smax(d,1.09-e,.05)
    def detail(self,p,n):
        s=p*1.
        a,b,c=worley(s*np.array([1.5,2.3,2.3])+fbm(s*1.5,3,3)[:,None]*.35,5);pl=clip((b-a)/.10,0,1)
        e1,e2,_=worley(s*6.5+fbm(s*3,3,6)[:,None]*.5,7);sc=clip((e2-e1)/.2,0,1)
        b1,_,bc=worley(s*3.1,9);barn=clip(1-b1/.32,0,1)*(bc>.80)*(p[:,0]>1.6);rim=np.exp(-((b1-.20)/.05)**2)*(bc>.80)*(p[:,0]>1.6)
        fine=fbm(s*18,4,11);near=clip(1-(np.linalg.norm(p-self.EYE,axis=1)-1.15)/.9,0,1)
        fold=np.sin(np.arctan2(p[:,1]-0,p[:,0]-.72)*2+np.linalg.norm(p-self.EYE,axis=1)*34+fbm(s*4,3,12)*3)*near
        h=(pl-1)*.05*(1-near)+(sc-1)*.014+barn*.10-(b1<.11)*(bc>.80)*(p[:,0]>1.6)*.09+fine*.010+fold*.012
        return h,dict(pl=pl,sc=sc,barn=np.maximum(rim,barn),fine=fine,near=near,c=c)
    def colour(self,p,n,i):
        base=np.array([.115,.075,.082]);dark=np.array([.035,.022,.028]);pale=np.array([.30,.215,.20]);t_=clip(fbm(p*.9,4,21)*1.4+.5,0,1)[:,None]
        c=base*t_+dark*(1-t_);belly=step(-p[:,1],.3,1.5)[:,None];c=c*(1-belly*.55)+pale*belly*.55
        c=c*(.55+.45*i['pl'][:,None])*(.7+.3*i['sc'][:,None]);c=c*(1-i['near'][:,None]*.45)+np.array([.22,.085,.085])*i['near'][:,None]*.45
        k=clip(i['barn'],0,1)[:,None];c=c*(1-k*.85)+np.array([.46,.43,.37])*k*.85
        tooth=((np.abs(p[:,1]+.55)<.22)&(p[:,0]<.75)&(n[:,0]<.2)&(np.abs(n[:,1])<.55)&(p[:,1]<-.44)&(p[:,1]>-.72))
        c=c*(1+i['fine'][:,None]*.4);g=(1-i['pl'])**2*(1-i['near'])*.8*clip(fbm(p*.7,3,23)*2+.5,0,1)
        return c,g
class Socket:
    lo,hi=(-1.62,-1.56,-.62),(1.62,1.62,.95);cells=210;tris=1100;size=512;ao=.4
    def field(self,p):
        x,y,z=p[...,0],p[...,1],p[...,2]
        r=np.hypot(x*.94,y);a=np.arctan2(y,x)
        d=np.hypot(r-1.12,(z-.10)*.72)-(.27+.05*np.sin(a*3+1))
        q=both(p);d=smin(d,chain(q,[((0,1.10,.44),.25),((.62,1.02,.40),.22),((1.22,.55,.12),.12)],.1),.16)
        d=smin(d,chain(q,[((0,-1.06,.30),.20),((.7,-.92,.26),.17),((1.15,-.45,.1),.1)],.1),.16)
        d=smin(d,smax(np.hypot(r-1.18,(z+.35)*.6)-.24,-.6-z,.05),.2)
        return smax(d,1.045-np.linalg.norm(p,axis=-1),.045)
    def detail(self,p,n):
        s=p;a=np.arctan2(p[:,1],p[:,0]);r=np.linalg.norm(p,axis=1);wr=np.abs(np.sin(r*26+fbm(s*3,3,3)*3.2+np.sin(a*2)*1.2))
        e1,e2,_=worley(s*np.array([5,5,5.])+fbm(s*3,3,5)[:,None]*.5,7);sc=clip((e2-e1)/.2,0,1);fine=fbm(s*16,3,9)
        return (wr**.5-1)*.045+(sc-1)*.016+fine*.008,dict(wr=wr,sc=sc,fine=fine)
    def colour(self,p,n,i):
        t_=clip(fbm(p*1.8,4,21)*1.4+.5,0,1)[:,None];c=np.array([.40,.34,.32])*t_+np.array([.20,.155,.15])*(1-t_)
        c=c*(.45+.55*i['wr'][:,None]**.6)*(.75+.25*i['sc'][:,None])*(1+i['fine'][:,None]*.4)
        near=clip(1-(np.linalg.norm(p,axis=1)-1.045)/.16,0,1)[:,None];c=c*(1-near*.6)+np.array([.26,.09,.08])*near*.6
        return c,near[:,0]*0
class Locksmith:
    lo,hi=(-1.0,-1.9,-1.0),(1.0,1.55,1.0);cells=330;tris=4200;size=1024;ao=.5
    def face(self,p):return ell(p,(0,.50,.17),(.33,.44,.22))
    def hole(self,p):
        r=np.hypot(p[...,0],p[...,1]-.62)-.085;x,y=np.abs(p[...,0]),p[...,1];w=.040+.05*clip((.58-y)/.34,0,1);s=np.maximum(x-w,np.maximum(y-.60,.26-y));return np.minimum(r,s)
    def field(self,p):
        d=robe(p,.10,-1.82,.40,.74,9,1.,.12);q=both(p)
        d=smin(d,ell(p,(0,-.02,0),(.56,.26,.40)),.16)                         # shoulders
        hood=smin(ell(p,(0,.50,-.05),(.47,.58,.47)),chain(p,[((0,.92,-.12),.26),((0,1.16,-.36),.15),((0,1.22,-.66),.05)],.08),.14)
        hood=smax(hood,-ell(p,(0,.50,.44),(.345,.50,.44)),.05);d=smin(d,hood,.12)
        d=smin(d,np.hypot(np.hypot(p[...,0],(p[...,1]-.50)*.72)-.35,p[...,2]-.33+.25*(p[...,1]-.5)**2+p[...,0]**2*.6)-.05,.05)   # the hem of the hood
        arm=chain(q,[((.46,-.10,.02),.20),((.56,-.52,.26),.21),((.24,-.56,.60),.23)],.08);d=smin(d,arm,.10)
        d=smax(d,-ell(q,(.10,-.56,.72),(.16,.15,.16)),.04)
        hand=ell(q,(.10,-.56,.64),(.12,.10,.14))
        d=np.minimum(d,hand)
        f=smax(self.face(p),-np.maximum(self.hole(p),-(self.face(p)+.10)),.015)
        return np.minimum(d,f)
    def mark(self,p):
        f=self.face(p);plate=(f<.02)&(p[:,2]>.16)&(p[:,1]>.02)&(p[:,1]<.98);return plate
    def detail(self,p,n):
        plate=self.mark(p);w=weave(p,n);cr=fbm(p*np.array([3,1.2,3]),4,31);ham1,_,_=worley(p*9,33);ham=ham1**2
        hem=step(-p[:,1],1.45,1.8);tear=clip(fbm(p*np.array([6,2,6]),3,35)*3-.8,0,1)*hem
        rv=np.zeros(len(p))
        for a in np.linspace(0,2*np.pi,9)[:-1]:rv=np.maximum(rv,clip(1-np.hypot(p[:,0]-.245*np.sin(a),p[:,1]-.50-.335*np.cos(a))/.026,0,1)**.5)
        h=np.where(plate,-ham*.018+rv*.02+fbm(p*20,3,36)*.003,w*.004+cr*.03-tear*.03);return h,dict(w=w,cr=cr,plate=plate,ham=ham,rv=rv,hem=hem)
    def colour(self,p,n,i):
        t_=clip(i['cr']*1.3+.5,0,1)[:,None];c=np.array([.205,.17,.135])*t_+np.array([.075,.066,.062])*(1-t_);c=c*(1+i['w'][:,None]*.35)
        moss=clip(fbm(p*2.2,4,41)*2.6-.35+n[:,1]*.5,0,1)[:,None];c=c*(1-moss*.5)+np.array([.145,.175,.085])*moss*.5
        mud=i['hem'][:,None];c=c*(1-mud*.6)+np.array([.10,.08,.06])*mud*.6
        br=np.array([.52,.34,.13])*(1-i['ham'][:,None]*.5);gr=clip(fbm(p*5,4,43)*2.5-.3,0,1)[:,None];br=br*(1-gr*.7)+np.array([.14,.27,.22])*gr*.7+i['rv'][:,None]*.12
        pl=i['plate'][:,None];c=np.where(pl,br,c);ho=self.hole(p);g=np.where(i['plate']|(self.face(p)<.03),clip(1-ho/.05,0,1)*(p[:,2]>.12),0)
        hand=((np.abs(p[:,0])<.24)&(np.abs(p[:,1]+.56)<.12)&(p[:,2]>.55))[:,None];c=np.where(hand,np.array([.36,.25,.13]),c)
        return c,g
class Builder:
    lo,hi=(-1.45,-3.65,-1.05),(1.45,1.85,1.6);cells=400;tris=5600;size=1024;ao=.6
    SP=staticmethod(lambda y:.42*clip((y+1.4)/2.4,0,1)**2)
    def field(self,p):
        q=both(p);d=robe(p,.55,-3.55,.50,1.02,11,2.,.15,self.SP)
        d=smin(d,ell(p,(0,.42,.22),(.86,.42,.50)),.22)
        cowl=np.hypot(np.hypot(p[...,0],(p[...,2]-.30)*1.1)-.44,(p[...,1]-.60-.22*(p[...,2]-.3))*.8)-.17;d=smin(d,cowl,.08)
        head=smin(ell(p,(0,1.10,.24),(.38,.47,.40)),ell(p,(0,.92,.42),(.27,.30,.24)),.12)
        head=smin(head,chain(q,[((0,1.27,.56),.09),((.17,1.27,.54),.10),((.32,1.18,.40),.05)],.05),.07)       # brow
        head=smin(head,chain(p,[((0,1.20,.58),.055),((0,1.00,.70),.085)],.04),.05)                                # nose
        head=smin(head,ell(q,(.40,1.08,.20),(.06,.14,.10)),.05);head=smax(head,-ell(q,(.17,1.12,.60),(.12,.095,.14)),.04)
        d=smin(d,head,.07)
        beard=chain(p,[((0,.86,.55),.20),((0,.45,.72),.22),((.03,.05,.76),.15),((.0,-.30,.72),.05)],.1);a=np.arctan2(p[...,0],.2+0*p[...,0]);d=smin(d,beard+.03*np.sin(p[...,0]*38+np.sin(p[...,1]*5)*1.5),.06)
        arm=chain(q,[((.70,.36,.16),.25),((1.05,-.42,.36),.23),((.62,-.62,.92),.27)],.1);d=smin(d,arm,.12)
        d=smax(d,-cap(q,(.60,-.62,1.0),(.40,-.60,1.35),.17,.2),.04)
        hand=smin(cap(q,(.66,-.62,.86),(.36,-.60,1.08),.10,.12),ell(q,(.30,-.58,1.10),(.13,.10,.15)),.05)
        for k in range(4):hand=smin(hand,chain(q,[((.27,-.62+k*.075,1.17),.045),((.13,-.60+k*.08,1.28),.040),((.05,-.52+k*.085,1.24),.032)],.02),.02)
        return np.minimum(d,hand)
    def skin(self,p):
        h=((p[:,1]>.80)&(np.hypot(p[:,0],p[:,2]-.3)<.60)&((p[:,1]>.84)));hn=(np.abs(p[:,0])<.56)&(np.abs(p[:,1]+.48)<.24)&(p[:,2]>.95);return h|hn
    def detail(self,p,n):
        sk=self.skin(p);w=weave(p,n);cr=fbm(p*np.array([2.4,.9,2.4]),4,31);e1,e2,_=worley(p*np.array([5,8,5.])+fbm(p*3,3,32)[:,None]*.6,33);wr=clip((e2-e1)/.22,0,1)
        beard=((np.abs(p[:,0])<.24)&(p[:,2]>.62)&(p[:,1]<.90)&(p[:,1]>-.36));hair=np.sin(p[:,0]*95+np.sin(p[:,1]*9)*2.4+fbm(p*4,2,34)*3)
        h=np.where(beard,hair*.012,np.where(sk,(wr-1)*.028+fbm(p*14,3,35)*.012,w*.005+cr*.045));return h,dict(sk=sk,w=w,cr=cr,wr=wr,beard=beard,hair=hair)
    def colour(self,p,n,i):
        t_=clip(i['cr']*1.3+.5,0,1)[:,None];c=np.array([.40,.37,.32])*t_+np.array([.17,.155,.145])*(1-t_);c=c*(1+i['w'][:,None]*.30)
        band=clip(1-np.abs(p[:,1]+3.18)/.07,0,1)[:,None]+clip(1-np.abs(p[:,1]+2.98)/.025,0,1)[:,None];c=c*(1-clip(band,0,1)*.7)+np.array([.34,.21,.08])*clip(band,0,1)*.7
        dust=clip(n[:,1]*1.3-.1,0,1)[:,None];c=c*(1-dust*.45)+np.array([.62,.58,.50])*dust*.45
        dirt=step(-p[:,1],2.9,3.55)[:,None];c=c*(1-dirt*.55)+np.array([.13,.11,.09])*dirt*.55
        sk=np.array([.42,.335,.27])*(.5+.5*i['wr'][:,None])*(1+fbm(p*5,4,41)[:,None]*.6);c=np.where(i['sk'][:,None],sk,c)
        b=np.array([.60,.575,.52])*(.62+.38*(i['hair'][:,None]*.5+.5));c=np.where(i['beard'][:,None],b,c);return c,np.zeros(len(p))
class Villager:
    lo,hi=(-.75,-1.45,-.62),(.75,1.05,.66);cells=260;tris=2000;size=512;ao=.4;EYE=(.135,.50,.335)
    def field(self,p):
        q=both(p);d=robe(p,.08,-1.40,.26,.54,8,.6,.09);d=smin(d,ell(p,(0,.02,0),(.36,.20,.27)),.12)
        head=ell(p,(0,.46,.03),(.37,.36,.34));head=smin(head,ell(p,(0,.33,.24),(.19,.13,.16)),.08);d=smin(d,head,.09)
        d=smin(d,np.hypot(np.hypot(p[...,0],p[...,2])-.29,(p[...,1]-.13)*.8)-.095,.05)                            # a scarf
        d=smin(d,chain(q,[((.24,.78,-.03),.07),((.30,.93,-.08),.035)],.03),.05)
        d=smin(d,chain(q,[((.30,-.02,.04),.11),((.40,-.42,.14),.12),((.22,-.55,.33),.11)],.05),.06)
        return smax(d,-ell(q,self.EYE,(.10,.10,.09)),.025)
    def detail(self,p,n):
        sk=(p[:,1]>.22);w=weave(p*1.4,n);cr=fbm(p*np.array([4,1.5,4]),4,31);e1,e2,_=worley(p*np.array([9,9,9.]),33);wr=clip((e2-e1)/.25,0,1)
        return np.where(sk,(wr-1)*.010+fbm(p*16,3,35)*.006,w*.004+cr*.025),dict(sk=sk,w=w,cr=cr,wr=wr)
    def colour(self,p,n,i):
        t_=clip(i['cr']*1.3+.5,0,1)[:,None];c=np.array([.62,.58,.52])*t_+np.array([.30,.27,.25])*(1-t_);c=c*(1+i['w'][:,None]*.3)
        band=clip(1-np.abs(p[:,1]+1.16)/.05,0,1)[:,None];c=c*(1-band*.65)+np.array([.14,.10,.09])*band*.65
        scarf=((np.abs(p[:,1]-.13)<.12)&(np.hypot(p[:,0],p[:,2])>.20))[:,None];c=np.where(scarf,np.array([.36,.24,.18])*(1+i['w'][:,None]*.4),c)
        sk=np.array([.60,.52,.45])*(.72+.28*i['wr'][:,None])*(1+fbm(p*6,4,41)[:,None]*.4);return np.where((i['sk'])[:,None],sk,c),np.zeros(len(p))
class Follower:
    lo,hi=(-.72,-1.05,-.62),(.72,1.12,.72);cells=230;tris=1600;size=512;ao=.4;EYE=np.array([0,.16,.40]);ER=.33
    def field(self,p):
        q=both(p);d=smin(ell(p,(0,-.05,0),(.47,.66,.43)),ell(p,(0,-.48,.0),(.50,.42,.44)),.16)
        d=smin(d,chain(q,[((.22,.50,-.02),.11),((.33,.76,-.06),.06),((.46,.92,-.14),.02)],.04),.08)
        d=smin(d,ell(q,(.22,-.90,.10),(.17,.10,.25)),.07);d=smin(d,chain(q,[((.42,-.18,.10),.09),((.50,-.44,.20),.07),((.40,-.56,.32),.05)],.04),.05)
        d=smin(d,chain(p,[((0,-.72,-.36),.12),((0,-.62,-.56),.06)],.05),.08)
        ring=np.hypot(np.hypot(p[...,0],p[...,1]-self.EYE[1])-.345,(p[...,2]-self.EYE[2]+.06)*.8)-.085;d=smin(d,ring,.07)
        return smax(d,.345-np.linalg.norm(p-self.EYE,axis=-1),.02)
    def detail(self,p,n):
        fur=fbm(np.stack([p[:,0]*26,p[:,1]*6,p[:,2]*26],-1)+fbm(p*5,3,3)[:,None]*1.6,4,5);e1,e2,_=worley(p*7,7);sc=clip((e2-e1)/.2,0,1)
        return fur*.030+(sc-1)*.008,dict(fur=fur,sc=sc)
    def colour(self,p,n,i):
        t_=clip(i['fur']*1.8+.5,0,1)[:,None];c=np.array([.20,.10,.125])*t_+np.array([.045,.025,.036])*(1-t_)
        belly=clip(n[:,2]*1.2-.3,0,1)[:,None]*step(-p[:,1],-.05,.4)[:,None];c=c*(1-belly*.5)+np.array([.36,.20,.19])*belly*.5
        tip=step(p[:,1],.62,.9)+step(-p[:,1],.78,.95)*.6;return c*(1-tip[:,None]*.4),step(p[:,1],.66,.92)*.9
F=dict(keeper=Keeper,socket=Socket,locksmith=Locksmith,builder=Builder,villager=Villager,follower=Follower)[NAME]()
lo,hi=np.array(F.lo),np.array(F.hi);cell=(hi-lo).max()/(F.cells*(.6 if PREVIEW else 1));N=np.ceil((hi-lo)/cell).astype(int)+1
ax=[lo[i]+np.arange(N[i])*cell for i in range(3)];D=np.empty(N,np.float32)
G=np.stack(np.meshgrid(ax[1],ax[2],indexing='ij'),-1)
for i,x in enumerate(ax[0]):D[i]=F.field(np.concatenate([np.full(G.shape[:2]+(1,),x),G],-1))
D[0]=D[-1]=1;D[:,0]=D[:,-1]=1;D[:,:,0]=D[:,:,-1]=1
V,T,_,_=marching_cubes(D,0,spacing=(cell,)*3);V=V+lo;T=T.copy()
print('field',round(time.time()-t,1),len(V))
def normals(p,e=.004):
    g=np.stack([F.field(p+np.eye(3)[i]*e)-F.field(p-np.eye(3)[i]*e) for i in range(3)],-1);return g/np.maximum(np.linalg.norm(g,axis=1,keepdims=True),1e-9)
def tomesh(name,v,f):
    me=bpy.data.meshes.new(name);me.vertices.add(len(v));me.vertices.foreach_set('co',v.astype(np.float32).ravel());me.loops.add(f.size);me.loops.foreach_set('vertex_index',f.ravel().astype(np.int32));me.polygons.add(len(f))
    me.polygons.foreach_set('loop_start',np.arange(0,f.size,3,dtype=np.int32));me.polygons.foreach_set('loop_total',np.full(len(f),3,dtype=np.int32));me.polygons.foreach_set('use_smooth',np.ones(len(f),bool));me.update();me.validate();o=bpy.data.objects.new(name,me);sc.collection.objects.link(o);return o
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene
base=tomesh('base',V,T);hi_=base.copy();hi_.data=base.data.copy();sc.collection.objects.link(hi_);bpy.context.view_layer.objects.active=hi_
if not PREVIEW and len(V)<420000:
    m=hi_.modifiers.new('s','SUBSURF');m.subdivision_type='SIMPLE';m.levels=1;hi_.select_set(True);bpy.ops.object.modifier_apply(modifier='s');hi_.select_set(False)
v=np.empty(len(hi_.data.vertices)*3);hi_.data.vertices.foreach_get('co',v);v=v.reshape(-1,3)
n_=normals(v);h,info=F.detail(v,n_);col,glow=F.colour(v,n_,info);v2=v+n_*h[:,None]
hi_.data.vertices.foreach_set('co',v2.astype(np.float32).ravel());hi_.data.update();col=clip(col,0,1);glow=clip(glow,0,1)
ca=hi_.data.color_attributes.new('c','FLOAT_COLOR','POINT');ca.data.foreach_set('color',np.concatenate([col,np.ones((len(col),1))],1).astype(np.float32).ravel())
cg=hi_.data.color_attributes.new('g','FLOAT_COLOR','POINT');cg.data.foreach_set('color',np.repeat(glow[:,None],4,1).astype(np.float32).ravel())
print('sculpted',round(time.time()-t,1),len(v))
mat=bpy.data.materials.new('hi');mat.use_nodes=True;n=mat.node_tree.nodes;l=mat.node_tree.links;bs=n['Principled BSDF']
at=n.new('ShaderNodeAttribute');at.attribute_name='c';l.new(at.outputs['Color'],bs.inputs['Base Color']);ag=n.new('ShaderNodeAttribute');ag.attribute_name='g';em=n.new('ShaderNodeEmission');l.new(ag.outputs['Color'],em.inputs['Color']);hi_.data.materials.append(mat)
sc.render.engine='CYCLES'
if PREVIEW:
    base.hide_render=True;bs.inputs['Roughness'].default_value=.6
    mm=n.new('ShaderNodeMix');mm.data_type='RGBA';mm.blend_type='MULTIPLY';mm.inputs[0].default_value=1;mm.inputs[7].default_value=(1,.5,.12,1);l.new(ag.outputs['Color'],mm.inputs[6]);l.new(mm.outputs[2],bs.inputs['Emission Color']);bs.inputs['Emission Strength'].default_value=3
    w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.3,.4,.5,1);w.node_tree.nodes['Background'].inputs[1].default_value=.5
    d=bpy.data.lights.new('s','SUN');d.energy=4;d.angle=.05;o=bpy.data.objects.new('s',d);sc.collection.objects.link(o);o.rotation_euler=(-Vector((-.46,.79,.6))).to_track_quat('-Z','Y').to_euler()
    if hasattr(F,'ER'):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=F.ER,location=F.EYE);bpy.ops.object.shade_smooth()
    cam=bpy.data.cameras.new('c');co=bpy.data.objects.new('c',cam);sc.collection.objects.link(co);cam.lens=70;sc.camera=co;mid=Vector(((lo+hi)/2).tolist());R=float((hi-lo).max())*2.2
    b=Vector((-.28 if NAME!='keeper' else -.45,.22,1)).normalized();r=Vector((0,1,0)).cross(b).normalized();co.location=mid+b*R;co.rotation_euler=Matrix((r,b.cross(r),b)).transposed().to_euler()
    sc.cycles.samples=16;sc.cycles.use_denoising=True;sc.render.resolution_x=sc.render.resolution_y=480;sc.render.filepath=OUT+f'p_{NAME}.png';bpy.ops.render.render(write_still=True);print('shown',round(time.time()-t,1));sys.exit()
bpy.context.view_layer.objects.active=base;base.select_set(True);m=base.modifiers.new('d','DECIMATE');m.ratio=F.tris/len(base.data.polygons);bpy.ops.object.modifier_apply(modifier='d');base.name=NAME
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(72),island_margin=.006,area_weight=.3);bpy.ops.uv.average_islands_scale();bpy.ops.uv.pack_islands(margin=.006);bpy.ops.object.mode_set(mode='OBJECT')
low=bpy.data.materials.new('low');low.use_nodes=True;tn=low.node_tree.nodes.new('ShaderNodeTexImage');base.data.materials.clear();base.data.materials.append(low)
size=float((hi-lo).max());sc.cycles.samples=20;bk=sc.render.bake;bk.use_selected_to_active=True;bk.cage_extrusion=size*.016;bk.max_ray_distance=size*.04;bk.margin=8
for a in('visible_shadow','visible_diffuse','visible_glossy','visible_transmission'):setattr(base,a,False)
def bake(kind,name,**k):
    im=bpy.data.images.new(name,F.size,F.size,alpha=False)
    if name!='albedo':im.colorspace_settings.name='Non-Color'
    tn.image=im;low.node_tree.nodes.active=tn;bpy.ops.object.select_all(action='DESELECT');hi_.select_set(True);base.select_set(True);bpy.context.view_layer.objects.active=base
    bpy.ops.object.bake(type=kind,**k);im.filepath_raw=OUT+f'{NAME}_{name}.png';im.file_format='PNG';im.save()
bake('DIFFUSE','albedo',pass_filter={'COLOR'});bake('NORMAL','normal')
if hasattr(F,'ER'):bpy.ops.mesh.primitive_uv_sphere_add(radius=F.ER,location=F.EYE)
w=bpy.data.worlds.new('w');sc.world=w;w.light_settings.distance=size*F.ao;bake('AO','ao')
l.new(em.outputs[0],n['Material Output'].inputs[0]);bake('EMIT','glow')
bpy.ops.object.select_all(action='DESELECT');base.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT+NAME+'.glb',export_format='GLB',use_selection=True,export_materials='NONE',export_yup=False,export_tangents=True)
print('tris',len(base.data.polygons),'done',round(time.time()-t,1))
