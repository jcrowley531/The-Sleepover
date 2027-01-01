# Paints the surface textures (seamless). Run: python3 tools/make_textures.py
# Albedo maps are near grey, because each object tints them. _n = bumps, _r = roughness.
import numpy as np, os
from PIL import Image
N=1024; O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','textures'); rng=np.random.default_rng(11)
fy,fx=np.meshgrid(np.fft.fftfreq(N)*N,np.fft.fftfreq(N)*N,indexing='ij')
def noise(beta=2.,ax=1.,ay=1.,lo=0,hi=1e9):
    r=np.sqrt((fx*ax)**2+(fy*ay)**2);r[0,0]=1
    f=np.fft.fft2(rng.normal(size=(N,N)))*r**(-beta/2)*(r>=lo)*(r<=hi);f[0,0]=0
    x=np.real(np.fft.ifft2(f));return (x-x.mean())/x.std()
def norm01(x,a=1,b=99):
    l,h=np.percentile(x,[a,b]);return np.clip((x-l)/(h-l),0,1)
def save(n,rgb,height,rough,strength):
    rgb=np.clip(rgb,0,1);rgb=rgb if rgb.ndim==3 else np.dstack([rgb]*3)
    Image.fromarray((rgb*255).astype('u1')).save(f'{O}/{n}.png')
    gx=(np.roll(height,-1,1)-np.roll(height,1,1))*strength;gy=(np.roll(height,-1,0)-np.roll(height,1,0))*strength
    v=np.dstack([-gx,gy,np.ones_like(height)]);v/=np.linalg.norm(v,axis=2,keepdims=True)
    Image.fromarray(((v*.5+.5)*255).astype('u1')).save(f'{O}/{n}_n.png')
    Image.fromarray((np.clip(rough,0,1)*255).astype('u1')).save(f'{O}/{n}_r.png')
Y,X=np.mgrid[0:N,0:N]/N
warm=lambda v,k=.06:np.dstack([v*(1+k),v,v*(1-k*1.6)])
def grain(ay):  # long wood fibres running along x
    a=noise(1.5,ay,1,0,420);ring=np.sin((noise(3.2,ay*.9,1)*2.4+Y*16*np.pi)*1.0);pores=noise(.4,ay*2.5,1,60)
    return norm01(a*.6+ring*.5),norm01(pores)
# floorboards: worn oak, 12 boards across 2.4 m
g,p=grain(14);rows=12;v=np.zeros((N,N));h=np.zeros((N,N));ro=np.zeros((N,N))
for i in range(rows):
    y0,y1=round(i*N/rows),round((i+1)*N/rows);cuts=sorted(rng.integers(0,N,2)+np.array([0,0]));tone=rng.uniform(.62,1.,3);sh=rng.integers(0,N);sv=rng.integers(0,N)
    seg=np.zeros(N,int);seg[cuts[0]:cuts[1]]=1;t=tone[seg][None,:];G=np.roll(np.roll(g,sh,1),sv,0)[y0:y1];P=np.roll(np.roll(p,sh,1),sv,0)[y0:y1]
    v[y0:y1]=t*(.62+.38*G)*(1-.34*(P>.82)*P);h[y0:y1]=.25*G-.3*(P>.8)+rng.uniform(-.1,.1);ro[y0:y1]=.38+.2*(1-G)+.1*rng.uniform()
    e=np.minimum(np.arange(y1-y0),np.arange(y1-y0)[::-1])[:,None];gap=np.clip(1-e/2.6,0,1);v[y0:y1]*=1-.86*gap;h[y0:y1]-=1.8*gap;ro[y0:y1]+=.4*gap
    for c in cuts:
        d=np.abs(np.arange(N)-c);d=np.minimum(d,N-d);q=np.clip(1-d/2.2,0,1)[None,:];v[y0:y1]*=1-.8*q;h[y0:y1]-=1.5*q
wear=norm01(noise(2.6));scr=norm01(noise(.6,9,1,30)*noise(.5,1,3,8),0,99.7);v*=.78+.3*wear;ro+=.22*wear-.08;v*=1-.12*(scr>.75)
save('floor',warm(v*.95,.05),h,ro,2.2)
# furniture wood
g,p=grain(10);v=(.66+.34*g)*(1-.3*(p>.84))*(.84+.2*norm01(noise(2.8)));save('wood',warm(v,.04),.3*g-.3*(p>.84),.42+.22*norm01(noise(2.)),1.5)
# wallpaper (used for the walls): faded stripes with a small pattern, stains and peeling seams
s=.5+.5*np.cos(X*2*np.pi*6);stripe=1/(1+np.exp(-(s-.5)*16));u=(X*6)%1-.5;w=(Y*6+np.floor(X*6)*.5)%1-.5;r=np.hypot(u,w*1.0);a=np.arctan2(w,u)
mot=np.clip((.24+.09*np.cos(4*a)+.05*np.cos(8*a)-r)*16,0,1)*(1-np.clip((.13+.03*np.cos(4*a)-r)*20,0,1))+np.clip((.05-r)*30,0,1)
stain=norm01(noise(3.4))**2.2;drip=norm01(noise(2.6,1,7))**4;v=.84-.1*stripe-.16*mot;v*=1-.36*stain-.24*drip;v*=.95+.05*norm01(noise(.6));seam=np.clip(1-np.abs(X-.5)*N/1.6,0,1);v*=1-.4*seam
c=np.dstack([v*(1+.03+.08*stain),v,v*(.95-.16*stain)]);save('wallpaper',c,.35*mot+.1*norm01(noise(.5))-.6*seam,.82-.1*mot,1.0)
# ceiling and plain plaster: stipple, hairline cracks, damp rings
st=norm01(noise(.9,1,1,24,300));cr=np.abs(noise(2.9));crack=np.clip(1-cr*60,0,1)*(norm01(noise(3.))>.66);d=noise(3.3);ring=np.exp(-((d-1.25)*7)**2)*.5+(d>1.25)*.18
v=.88*(.9+.1*st)*(1-.55*crack)*(1-.35*ring);save('plaster',np.dstack([v*1.02,v*(1-.03*ring),v*(.96-.22*ring)]),.5*st-1.2*crack,np.full((N,N),.93),1.5)
# painted boards, lightly chipped (wainscot, doors, stairs)
g,p=grain(12);n=8;e=np.abs(((X*n)%1)-.5)*2;gr=np.clip((e-.965)*40,0,1);chip=(norm01(noise(1.7))>.9)*(norm01(noise(2.4))>.55)
v=(.9-.05*g)*(1-.55*gr)*(1-.5*chip)*(.88+.14*norm01(noise(2.9)));save('siding',warm(v,.03),-1.3*gr-.5*chip+.08*g,.5+.3*chip+.14*norm01(noise(2)),1.6)
g,p=grain(12);save('boards',warm((.6+.34*g)*(1-.6*gr),.05),-1.2*gr+.2*g,.7+.1*g,1.6)
# woven cloth: threads, pilling and soft creases. Tiles every 0.35 m
k=64;wx=np.abs(np.sin(X*np.pi*k));wy=np.abs(np.sin(Y*np.pi*k));ov=((np.floor(X*k)+np.floor(Y*k))%2);wv=ov*wx+(1-ov)*wy;thr=norm01(noise(.5,1,6))*.5+norm01(noise(.5,6,1))*.5;fz=norm01(noise(1.,1,1,40))
v=(.56+.26*wv)*(.8+.3*thr)*(.88+.16*fz)*(.86+.2*norm01(noise(2.6)));save('cloth',v,.7*wv+.4*fz,.9+.08*fz,1.1)
# carpet
pile=norm01(noise(.25,1,1,50,460));cl=norm01(noise(1.6,1,1,6,90));v=(.42+.5*pile)*(.78+.3*cl);save('carpet',v,pile*.9+.6*cl,np.full((N,N),.97),2.0)
# skin: pores, blotches and faint veins
po=norm01(noise(.35,1,1,70,330));bl=norm01(noise(2.4));vein=np.clip(1-np.abs(noise(2.9))*26,0,1)*(norm01(noise(2.8))>.6);v=.86*(.93+.07*po)*(.9+.12*bl)
save('skin',np.dstack([v*(1.03-.08*vein),v*(.97-.07*bl),v*(.95-.09*bl+.05*vein)]),.5*po+.2*norm01(noise(1.4,1,1,10,120)),.46+.2*po,.9)
# hair strands along y
q=norm01(noise(.5,1,26));save('hair',.35+.65*q,q,.42+.25*(1-q),2.2)
# cardboard
fl=.5+.5*np.sin(X*2*np.pi*90);sm=norm01(noise(1.,1,2));v=.86*(.95+.05*fl)*(.9+.1*sm)*(.86+.16*norm01(noise(2.8)));save('card',warm(v,.03),.12*fl+.14*sm,np.full((N,N),.9),1.2)
sm=norm01(noise(1.8));save('matte',(.9+.1*sm)*(.95+.05*norm01(noise(.6))),.3*norm01(noise(.8,1,1,20)),.62+.2*sm,.8)
for n in('brick','concrete','tile'):
    f=np.asarray(Image.open(f'{O}/{n}.png').convert('L').resize((N,N)))/255.;Image.fromarray((np.clip(.95-.25*f*(n=='tile')*2,0,1)*255).astype('u1')).save(f'{O}/{n}_r.png')
