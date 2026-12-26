"""Small numpy noise kit: tiling not needed, everything is baked."""
import numpy as np
def _hash(ix,iy,iz,seed):
    h=(ix*374761393+iy*668265263+iz*2147483647+seed*144665)&0xffffffff
    h=((h^(h>>13))*1274126177)&0xffffffff
    return ((h^(h>>16))&0xffff)/65535.0
def value(p,seed=0):
    i=np.floor(p).astype(np.int64);f=p-i;u=f*f*f*(f*(f*6-15)+10)
    out=0
    for dx in(0,1):
        for dy in(0,1):
            for dz in(0,1):
                w=(u[...,0] if dx else 1-u[...,0])*(u[...,1] if dy else 1-u[...,1])*(u[...,2] if dz else 1-u[...,2])
                out=out+w*_hash(i[...,0]+dx,i[...,1]+dy,i[...,2]+dz,seed)
    return out*2-1
def fbm(p,o=5,seed=0,gain=.5,lac=2.03):
    a=1;s=0;t=0
    for k in range(o):
        s=s+a*value(p*lac**k+k*17.3,seed+k);t+=a;a*=gain
    return s/t
def ridge(p,o=5,seed=0):
    a=1;s=0;t=0
    for k in range(o):
        s=s+a*(1-np.abs(value(p*2.03**k+k*9.1,seed+k))*2);t+=a;a*=.5
    return s/t
def worley(p,seed=0):
    i=np.floor(p).astype(np.int64);f=p-i
    d1=np.full(p.shape[:-1],9.);d2=d1.copy();idc=np.zeros(p.shape[:-1])
    for dx in(-1,0,1):
        for dy in(-1,0,1):
            for dz in(-1,0,1):
                c=i+np.array([dx,dy,dz])
                o=np.stack([_hash(c[...,0],c[...,1],c[...,2],seed+k) for k in range(3)],-1)
                d=np.linalg.norm(np.array([dx,dy,dz])+o-f,axis=-1)
                n=d<d1
                d2=np.where(n,d1,np.minimum(d2,d));idc=np.where(n,o[...,0],idc);d1=np.minimum(d1,d)
    return d1,d2,idc
