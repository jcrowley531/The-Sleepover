# Sculpts the people, the alien and the soft furniture from blended shapes, and writes them as .glb files.
# Run: python3 tools/sculpt.py OUT_FOLDER   then: godot --headless --script tools/import_models.gd -- OUT_FOLDER
import numpy as np, sys, os, json, struct
from skimage.measure import marching_cubes
from scipy.ndimage import map_coordinates, gaussian_filter
import fast_simplification as fs
OUT=sys.argv[1]; os.makedirs(OUT,exist_ok=True); rng=np.random.default_rng(3)
# ---- shapes: every function gives the distance to a surface at the points P ----
V=lambda *a:np.array(a,'f4')
def sph(P,c,r):return np.linalg.norm(P-V(*c),axis=-1)-r
def ell(P,c,r,rot=None):
    q=P-V(*c);q=q if rot is None else q@rot;r=V(*r);k0=np.linalg.norm(q/r,axis=-1);k1=np.linalg.norm(q/(r*r),axis=-1);return k0*(k0-1)/np.maximum(k1,1e-6)
def cap(P,a,b,r0,r1=None):
    r1=r0 if r1 is None else r1;a=V(*a);d=V(*b)-a;t=np.clip(((P-a)@d)/(d@d),0,1);return np.linalg.norm(P-a-t[...,None]*d,axis=-1)-(r0+(r1-r0)*t)
def box(P,c,h,r=.02,rot=None):
    q=P-V(*c);q=q if rot is None else q@rot;q=np.abs(q)-V(*h)+r;return np.linalg.norm(np.maximum(q,0),axis=-1)+np.minimum(q.max(-1),0)-r
def su(a,b,k):h=np.maximum(k-np.abs(a-b),0)/k;return np.minimum(a,b)-h*h*k*.25
def ss(a,b,k):h=np.maximum(k-np.abs(-a-b)*0-np.abs(a+b),0)/k;return np.maximum(a,-b)+h*h*k*.25   # a without b
def join(k,*d):
    o=d[0]
    for x in d[1:]:o=su(o,x,k)
    return o
def Rx(a):c,s=np.cos(a),np.sin(a);return np.array([[1,0,0],[0,c,-s],[0,s,c]],'f4').T.T
def Rz(a):c,s=np.cos(a),np.sin(a);return np.array([[c,-s,0],[s,c,0],[0,0,1]],'f4')
def Ry(a):c,s=np.cos(a),np.sin(a);return np.array([[c,0,s],[0,1,0],[-s,0,c]],'f4')
_n=[gaussian_filter(rng.normal(size=(64,64,64)),s,mode='wrap') for s in(1.2,2.2)];_n=[x/x.std() for x in _n]
def nz(P,f,i=0):return map_coordinates(_n[i],np.moveaxis(P*f*8,-1,0),order=1,mode='grid-wrap')
def folds(P,f,stretch=(1,1,1)):  # sharp cloth creases
    return 1-np.abs(nz(P*V(*stretch),f,1))
# ---- meshing ----
files={}
def mesh(file,mat,lo,hi,step,fn,tris,color=None):
    lo,hi=np.array(lo,float),np.array(hi,float);n=np.ceil((hi-lo)/step).astype(int)+1
    g=np.stack(np.meshgrid(*[lo[i]+np.arange(n[i])*step for i in range(3)],indexing='ij'),-1).astype('f4')
    d=np.concatenate([fn(c) for c in np.array_split(g,max(1,n[0]//24),axis=0)],0);d=np.pad(d[1:-1,1:-1,1:-1],1,constant_values=step*2)
    v,f,_,_=marching_cubes(d,0);v=v.astype('f4');f=f[:,::-1].astype('i4')
    if len(f)>tris:v,f=fs.simplify(v,f,target_count=tris);v=v.astype('f4')
    G=np.stack([map_coordinates(x,v.T,order=1) for x in np.gradient(d)],1);G/=np.maximum(np.linalg.norm(G,axis=1,keepdims=True),1e-6)
    p=(lo+v*step).astype('f4');t=p[f];nf=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]);flip=(nf*G[f].mean(1)).sum(1)<0;f[flip]=f[flip][:,::-1]
    c=np.ones((len(p),3),'f4') if color is None else np.clip(color(p,G),0,1).astype('f4')
    files.setdefault(file,[]).append((mat,p,G.astype('f4'),c,f.astype('u4')));print(file,mat,len(f))
def hexc(h):return ((np.array([int(h[i:i+2],16) for i in(1,3,5)])/255.)**2.2)
def write():
    for fn,ms in files.items():
        buf=[];views=[];acc=[];meshes=[];nodes=[];mats=[]
        def add(a,tg,ty,ct,mm=False):
            views.append({'buffer':0,'byteOffset':sum(map(len,buf)),'byteLength':a.nbytes,'target':tg});buf.append(a.tobytes());x={'bufferView':len(views)-1,'componentType':ct,'count':len(a) if a.ndim>1 else a.size,'type':ty}
            if mm:x['min']=a.min(0).tolist();x['max']=a.max(0).tolist()
            acc.append(x);return len(acc)-1
        for i,(m,p,n,c,f) in enumerate(ms):
            prim={'attributes':{'POSITION':add(p,34962,'VEC3',5126,True),'NORMAL':add(n,34962,'VEC3',5126),'COLOR_0':add(c,34962,'VEC3',5126)},'indices':add(f.reshape(-1),34963,'SCALAR',5125),'material':i}
            mats.append({'name':m});meshes.append({'name':m,'primitives':[prim]});nodes.append({'name':m+('_%d'%i),'mesh':i})
        b=b''.join(buf);js=json.dumps({'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':list(range(len(nodes)))}],'nodes':nodes,'meshes':meshes,'materials':mats,'accessors':acc,'bufferViews':views,'buffers':[{'byteLength':len(b)}]}).encode();js+=b' '*(-len(js)%4)
        open(f'{OUT}/{fn}.glb','wb').write(struct.pack('<III',0x46546c67,2,28+len(js)+len(b))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(b),0x4e4942)+b)
both=lambda f:(f(-1),f(1))

# ======== Dad ======== (faces -z; the head's own origin is its middle)
def dad_skull(P):
    d=ell(P,(0,.045,.012),(.083,.108,.1))
    d=su(d,ell(P,(0,-.035,-.022),(.064,.09,.074)),.05)                                  # face
    d=su(d,ell(P,(0,-.098,-.05),(.04,.03,.036)),.035)                                    # chin
    for s in(-1,1):
        d=su(d,cap(P,(s*.05,-.075,-.005),(s*.062,-.01,.02),.022),.04)                    # jaw
        d=su(d,ell(P,(s*.046,-.012,-.064),(.021,.014,.02)),.026)                         # cheekbones
        d=su(d,cap(P,(s*.014,.034,-.086),(s*.054,.032,-.066),.0125,.012),.02)            # heavy brow
        d=ss(d,ell(P,(s*.031,.011,-.094),(.0235,.019,.0245)),.016)                        # deep eye sockets
        d=ss(d,ell(P,(s*.05,-.05,-.07),(.015,.03,.02)),.03);d=ss(d,ell(P,(s*.083,.04,-.045),(.012,.03,.028)),.03)                         # sunken cheeks
    d=su(d,cap(P,(0,.018,-.09),(0,-.026,-.109),.0085,.0125),.014)                        # nose
    d=su(d,join(.01,ell(P,(-.0115,-.031,-.098),(.008,.0075,.01)),ell(P,(.0115,-.031,-.098),(.008,.0075,.01))),.008)
    for s in(-1,1):d=ss(d,ell(P,(s*.0068,-.0385,-.104),(.0034,.004,.006)),.003)
    m=np.minimum(1,np.abs(P[...,0])/.032);y=P[...,1]+.0645-.011*m*m                       # open, turned-down mouth
    d=su(d,ell(P,(0,-.0535,-.0835),(.027,.007,.012)),.008);d=su(d,ell(P,(0,-.078,-.08),(.024,.0075,.012)),.008)
    q=P.copy();q[...,1]=P[...,1]+.013*m*m;d=ss(d,ell(q,(0,-.0655,-.09),(.0245,.0085,.03)),.004)
    for s in(-1,1):
        d=ss(d,cap(P,(s*.019,-.032,-.101),(s*.036,-.062,-.083),.0022),.008)               # deep folds beside the nose
        for k in range(3):d=ss(d,cap(P,(s*(.004+.012*k),.062+k*.001,-.0915+.004*k),(s*(.016+.012*k),.064-k*.001,-.0885+.006*k),.0011),.005)
        d=ss(d,cap(P,(s*.0045,.03,-.1),(s*.0065,.045,-.097),.0012),.006)                  # frown lines
        d=ss(d,cap(P,(s*.02,-.004,-.085),(s*.04,-.002,-.077),.0013),.008)                 # bags under the eyes
        e=ell(P,(s*.086,-.002,.018),(.011,.031,.019),Ry(s*-.35));e=ss(e,ell(P,(s*.0935,.0,.012),(.006,.021,.011)),.006);d=su(d,e,.008)
    d=su(d,cap(P,(0,-.07,.02),(0,-.19,.035),.056,.064),.03)                               # neck
    for s in(-1,1):d=su(d,cap(P,(s*.045,-.075,.02),(s*.018,-.17,-.018),.01),.022)
    return d+.0005*nz(P,9.)
def dad_lids(P):
    o=np.full(P.shape[:-1],9.,'f4')
    for s in(-1,1):
        e=sph(P,(s*.031,.011,-.0735),.0162);tilt=P[...,1]-.0165-s*(P[...,0]-s*.031)*.38;lo=.0035-P[...,1]
        o=np.minimum(o,np.maximum(e,-np.maximum(-lo,-(-tilt))*0-np.minimum(tilt,1)*0-np.maximum(tilt,lo)*1))
    return o
def skin_color(P,G):
    c=np.ones((len(P),3))*hexc('#a8988a');beard=np.exp(-(((P[:,1]+.085)/.04)**2+((P[:,0])/.075)**2))*(P[:,2]<.02);lip=np.exp(-((np.abs(P[:,1]+.066)-.0125)/.006)**2-(P[:,0]/.026)**4)*(P[:,2]<-.07)
    sock=sum(np.exp(-(((P[:,0]-s*.031)/.022)**2+((P[:,1]-.006)/.017)**2)) for s in(-1,1))*(P[:,2]<-.05);nose=np.exp(-((P[:,0]/.018)**2+((P[:,1]+.026)/.014)**2))*(P[:,2]<-.09);inside=np.exp(-((P[:,0]/.024)**4+((P[:,1]+.066)/.007)**4))*(P[:,2]>-.083)*(P[:,2]<-.04)
    mix=lambda a,t,k:a*(1-(t*k)[:,None])+hexc(a_)*(t*k)[:,None]
    v=1-np.clip(np.abs(nz(P,2.6))*7,0,1);vein=v*(P[:,1]>.03)*.5;blot=np.clip(nz(P,1.1,1)*.6,0,1);stub=np.clip(nz(P,30.)*1.5+.35,0,1)
    for t,k,a_ in((blot,.15,'#7a5f58'),(vein,.55,'#6a6878'),(beard*stub,.75,'#26221f'),(np.clip(sock*1.5,0,1),.93,'#2a1418'),(lip,.75,'#4a2a2c'),(nose,.35,'#8a5450')):c=mix(c,t,k)
    c=c*(1-.95*np.clip(inside,0,1))[:,None];return c
mesh('dad_head','skin',(-.12,-.2,-.14),(.12,.17,.13),.0018,dad_skull,26000,skin_color)
mesh('dad_head','skin',(-.06,-.02,-.1),(.06,.045,-.04),.0009,dad_lids,3000,lambda P,G:np.ones((len(P),3))*hexc('#3c2226'))
def eye_col(P,G):
    c=np.ones((len(P),3))*hexc('#d8cfc0')
    for s in(-1,1):
        q=P-V(s*.031,.011,-.0735);u=np.hypot(q[:,0]+s*.0008,q[:,1]-.0004);front=q[:,2]<-.006;m=(np.abs(q[:,0])<.02)&front
        c[m&(u<.0066)]=hexc('#a9b0a8');c[m&(u<.0068)&(u>.0057)]=hexc('#20282a');c[m&(u<.0014)]=0.002;r=m&(u>=.0068);c[r]=c[r]*(1-.75*np.clip((u[r]-.0068)/.006,0,1)[:,None]*V(0.25,1,1))
    return c
mesh('dad_head','wet',(-.05,-.01,-.095),(.05,.03,-.055),.0007,lambda P:np.minimum(*both(lambda s:sph(P,(s*.031,.011,-.0735),.0148))),9000,eye_col)
def teeth(P):
    o=np.full(P.shape[:-1],9.,'f4')
    for k in range(-4,4):
        x=(k+.5)*.0062;z=-.0795+.75*x*x*9
        o=np.minimum(o,box(P,(x,-.0592-.2*x*x*30,z),(.00285,.0042,.0025),.0015))
        if abs(k+.5)<4:o=np.minimum(o,box(P,(x*.85,-.0722-.2*x*x*30,z+.002),(.0024,.0036,.0022),.0013))
    return o
mesh('dad_head','wet',(-.032,-.085,-.09),(.032,-.045,-.06),.0008,teeth,6000,lambda P,G:np.ones((len(P),3))*hexc('#a89a78')*(.6+.4*np.clip((P[:,2:3]+.07)*-60,0,1)))
def strands(P,f,sx=1,sy=.15,sz=1):return np.abs(nz(P*V(sx,sy,sz),f))
def dad_hair(P):  # thinning, unwashed, hanging down past his ears
    d=ell(P,(0,.02,.035),(.0885,.09,.085));d=np.maximum(d,P[...,1]-.066+np.maximum(0,-P[...,2]+.03)*.5);d=np.maximum(d,-(P[...,2]+.005));d=np.maximum(d,-P[...,1]-.055)
    rg=np.random.default_rng(5)
    for s in(-1,1):
        for k in range(15):
            a=.25+k*.155;x=s*np.sin(a)*.088;z=.035-np.cos(a)*-.084*(1 if k>0 else 1);z=.035-np.cos(np.pi-a)*.084;b=rg.uniform(-.012,.012);L=rg.uniform(-.15,-.07)
            p0=(x*.8,.075+.01*b,z*.85+.005);p1=(x*1.08,.0,z*1.05+b);p2=(x*1.12+b,L,z*1.08+b*1.5)
            d=su(d,cap(P,p0,p1,.0085,.0075),.008);d=su(d,cap(P,p1,p2,.0075,.0012),.005)
    return d-.0028*strands(P,30.)
mesh('dad_head','hair',(-.125,-.17,-.11),(.125,.15,.14),.0017,dad_hair,22000,lambda P,G:np.ones((len(P),3))*hexc('#1f1a18')*(.7+.5*np.clip((P[:,1:2])*6,0,1)))
def dad_brows(P):
    o=np.full(P.shape[:-1],9.,'f4')
    for s in(-1,1):
        for k in range(9):
            x=.013+k*.0045;y=.0325+.0018*k-.00014*k*k;z=-.1005+.00065*k+.00022*k*k;o=np.minimum(o,cap(P,(s*x,y-.002,z),(s*(x+.0065),y+.0035,z+.001),.0011,.0004))
    return o
mesh('dad_head','hair',(-.065,.02,-.12),(.065,.06,-.06),.0006,dad_brows,5000,lambda P,G:np.ones((len(P),3))*hexc('#1a1513'))
# He stoops: everything above the waist leans forward, and the skirt hangs straight.
def stoop():
    for k,(m,p,n,c,f) in enumerate(files['dad_body']):
        q=p.copy();h=np.maximum(0,p[:,1]-.9);q[:,2]-=.24*h*h/(h+.12);files['dad_body'][k]=(m,q,n,c,f)
# body: a heavy robe hanging open at the collar, with real creases
def torso(P,g=0):
    d=ell(P,(0,1.3,.02),(.215+g,.3+g,.15+g));d=su(d,ell(P,(0,1.02,-.035),(.19+g,.22+g,.175+g)),.12)     # chest, belly
    for s in(-1,1):d=su(d,ell(P,(s*.17,1.47,.01),(.1+g,.085+g,.095+g)),.1)
    return d
def robe(P):
    y=P[...,1];sk=np.sqrt((P[...,0]/1.05)**2+((P[...,2]-.01)/.9)**2);a=np.arctan2(P[...,0],P[...,2])
    low=np.clip((.95-y)/.55,0,1);r=.2+.12*low+low*(.016*np.sin(a*9+y*3)+.011*np.sin(a*17+1.))
    skirt=np.maximum(sk-r,np.maximum(y-1.04,.385+.014*np.sin(a*5)-y));d=su(torso(P,.018),skirt*.9,.07)
    d=ss(d,cap(P,(0,1.56,-.03),(0,1.16,-.2),.055,.012),.02);d=ss(d,cap(P,(0,1.6,.03),(0,1.5,.03),.075),.02)
    d=ss(d,cap(P,(.02,.94,-.3),(.05,.36,-.34),.02,.055),.025)                                                  # slit at the front
    d-=.0065*folds(P,1.5,(1,.35,1))*np.clip((1.5-y)*2,.3,1)+.003*folds(P,3.2,(1,.6,1));return d
def robe_col(P,G):
    a=np.arctan2(P[:,0],P[:,2]-.01);y=P[:,1];u=a*.2
    lx=(np.abs(((u/.085)%1)-.5)>.38);ly=(np.abs(((y/.095)%1)-.5)>.4);fx_=(np.abs(((u/.085)%1)-.5)<.03);fy_=(np.abs(((y/.095)%1)-.5)<.03)
    c=np.ones((len(P),3))*hexc('#5a1f24');c[lx|ly]=hexc('#2b1216');c[lx&ly]=hexc('#170a0d');c[fx_|fy_]=hexc('#8f7a4c');return c*(.82+.25*np.clip(nz(P,.8,1)*.3+.5,0,1))[:,None]
mesh('dad_body','flannel',(-.4,.34,-.4),(.4,1.62,.4),.0052,robe,42000,robe_col)
def lapel(P):
    o=np.full(P.shape[:-1],9.,'f4')
    for s in(-1,1):
        a=[(s*.085,1.57,.055),(s*.1,1.5,-.085),(s*.06,1.33,-.17),(s*.012,1.12,-.212)]
        for p,q,r0,r1 in zip(a,a[1:],(.03,.034,.032),(.034,.032,.026)):o=su(o,cap(P,p,q,r0,r1),.02)
    o=su(o,cap(P,(-.085,1.57,.055),(.085,1.57,.055),.03),.02);return o-.003*folds(P,3.)
mesh('dad_body','flannel',(-.16,1.06,-.27),(.16,1.63,.12),.0042,lapel,11000,lambda P,G:np.ones((len(P),3))*hexc('#3d1519'))
def belt(P):
    y=P[...,1]-.98;d0=torso(P,.03);d=np.maximum(np.abs(d0)-.011,np.abs(y+.02*np.sin(P[...,0]*9))-.024)
    d=su(d,sph(P,(.015,.985,-.245),.028),.02)
    for s,l in((-1,.3),(1,.38)):d=su(d,cap(P,(s*.02+.015,.97,-.25),(s*.055+.015,.97-l,-.285),.013,.016),.012)
    return d-.0025*strands(P,16.,.3,1,.3)
mesh('dad_body','flannel',(-.29,.56,-.32),(.29,1.06,.25),.0045,belt,11000,lambda P,G:np.ones((len(P),3))*hexc('#2f1216'))
def vest(P):
    d=torso(P,-.004);d=np.maximum(d,1.12-P[...,1]);d=np.maximum(d,np.abs(P[...,0])-.14);d=np.maximum(d,P[...,2]-.02);d=ss(d,cap(P,(0,1.62,-.08),(0,1.53,-.2),.07),.01);return d-.003*folds(P,2.6,(1,.5,1))
def vest_col(P,G):
    st=np.clip(nz(P,1.2,1)*.5-.1,0,1)[:,None];return hexc('#a79f8c')*(1-st)+hexc('#6e5f42')*st
mesh('dad_body','flannel',(-.15,1.1,-.24),(.15,1.58,.03),.0045,vest,7000,vest_col)
mesh('dad_body','skin',(-.14,1.3,-.2),(.14,1.64,.1),.0045,lambda P:torso(P,-.011),7000,lambda P,G:np.ones((len(P),3))*hexc('#9a8678'))
def hand(P,s,y,z,curl=1.):  # a big hand, half closed
    d=ell(P,(s*.0,y-.05,z),(.021,.05,.042))
    for k in range(4):
        zz=z-.032+k*.021;L=.9 if k in(0,3) else 1.
        a=(s*.004,y-.09,zz);b=(s*-.006*curl,y-.09-.04*L,zz);c=(s*-.03*curl,y-.09-.062*L,zz);d=su(d,cap(P,a,b,.0105,.0095),.008);d=su(d,cap(P,b,c,.0095,.0075),.006)
    d=su(d,cap(P,(s*-.008,y-.03,z-.035),(s*-.02,y-.07,z-.062),.0125,.011),.012);d=su(d,cap(P,(s*-.02,y-.07,z-.062),(s*-.028,y-.1,z-.056),.011,.0085),.006);return d-.0007*nz(P,12.)
for s,n in((-1,'l'),(1,'r')):
    def sleeve(P,s=s):
        d=join(.05,cap(P,(0,.01,0),(s*.03,-.3,.01),.088,.078),cap(P,(s*.03,-.3,.01),(s*.035,-.57,-.015),.076,.083));d=ss(d,cap(P,(s*.035,-.52,-.012),(s*.037,-.66,-.02),.062,.075),.012)
        return d-.0075*folds(P,2.0,(1,1.7,1))-.003*folds(P,4.)
    mesh('dad_arm_'+n,'flannel',(-.15,-.62,-.14),(.15,.13,.14),.0046,sleeve,15000,lambda P,G:robe_col(P+V(0,.4,0),G))
    mesh('dad_arm_'+n,'skin',(-.11,-.84,-.12),(.11,-.42,.1),.0026,lambda P,s=s:su(cap(P,(s*.033,-.42,0),(s*.036,-.62,-.015),.042,.03),hand(P-V(s*.036,0,0),s,-.62,-.015),.03),11000,lambda P,G:np.ones((len(P),3))*hexc('#9a8678')*(1-.3*np.clip((-.74-P[:,1:2])*12,0,1)*V(.3,1,1)))
mesh('dad_thigh','skin',(-.13,-.45,-.13),(.13,.1,.13),.005,lambda P:cap(P,(0,0,0),(0,-.4,0),.088,.058),3000,lambda P,G:np.ones((len(P),3))*hexc('#8f7d70'))
def shin(P):
    d=cap(P,(0,0,0),(0,-.36,.012),.056,.037);d=su(d,ell(P,(0,-.12,.028),(.046,.1,.045)),.04);return su(d,ell(P,(0,-.005,-.02),(.046,.05,.045)),.03)
mesh('dad_shin','skin',(-.1,-.42,-.12),(.1,.08,.12),.0042,shin,6000,lambda P,G:np.ones((len(P),3))*hexc('#8f7d70'))
def slipper(P):
    d=join(.05,ell(P,(0,-.425,-.1),(.056,.04,.1)),ell(P,(0,-.43,.02),(.046,.036,.07)));d=ss(d,cap(P,(0,-.36,.02),(0,-.42,.06),.042),.012);d=np.maximum(d,-.462-P[...,1]);return d-.003*folds(P,4.)
mesh('dad_shin','flannel',(-.1,-.48,-.24),(.1,-.35,.13),.0032,slipper,7000,lambda P,G:np.where(P[:,1:2]<-.446,hexc('#1a1614'),hexc('#3c3a36')))

# ======== kids ======== (pajamas are left near white and tinted for each kid)
def kid_head(P):
    d=ell(P,(0,.03,.012),(.103,.115,.112));d=su(d,ell(P,(0,-.045,-.025),(.082,.075,.083)),.06);d=su(d,ell(P,(0,-.1,-.05),(.032,.022,.026)),.05)
    for s in(-1,1):
        d=su(d,ell(P,(s*.05,-.052,-.066),(.032,.03,.028)),.04);d=ss(d,ell(P,(s*.039,-.004,-.108),(.027,.02,.02)),.022);e=ell(P,(s*.105,-.02,.018),(.012,.03,.02),Ry(s*-.4));e=ss(e,ell(P,(s*.114,-.018,.012),(.007,.02,.012)),.006);d=su(d,e,.01)
    d=su(d,ell(P,(0,-.036,-.112),(.0125,.011,.013)),.02)
    d=su(d,ell(P,(0,-.0665,-.1),(.02,.0055,.01)),.008);d=su(d,ell(P,(0,-.0785,-.098),(.018,.006,.01)),.008);d=ss(d,cap(P,(-.021,-.0735,-.103),(.021,-.0735,-.103),.0022),.004)
    d=su(d,cap(P,(0,-.05,.02),(0,-.095,.022),.042,.04),.03);return d
def kid_skin(P,G):
    c=np.ones((len(P),3))*.86;ch=sum(np.exp(-(((P[:,0]-s*.056)/.026)**2+((P[:,1]+.045)/.022)**2)) for s in(-1,1))*(P[:,2]<-.03);lip=np.exp(-((P[:,1]+.0735)/.011)**4-(P[:,0]/.022)**4)*(P[:,2]<-.08)
    sock=sum(np.exp(-(((P[:,0]-s*.039)/.026)**2+((P[:,1]+.004)/.016)**2)) for s in(-1,1))*(P[:,2]<-.06)
    return c*(1-ch[:,None]*V(0,.2,.18))*(1-lip[:,None]*V(.12,.42,.38))*(1-.28*sock[:,None])
mesh('kid_head','skin',(-.14,-.22,-.15),(.14,.16,.14),.0024,kid_head,15000,kid_skin)
def kid_lids(P):
    o=np.full(P.shape[:-1],9.,'f4')
    for s in(-1,1):o=np.minimum(o,np.maximum(sph(P,(s*.039,-.004,-.0855),.0192),np.minimum(.0065-P[...,1]-.004*0,P[...,1]+.0145)))
    return o
mesh('kid_head','skin',(-.07,-.03,-.115),(.07,.02,-.055),.0011,kid_lids,2500,lambda P,G:np.ones((len(P),3))*.66)
def kid_eye(P,G):
    c=np.ones((len(P),3))*hexc('#e6e2da')
    for s in(-1,1):
        q=P-V(s*.039,-.004,-.0855);u=np.hypot(q[:,0],q[:,1]);m=(np.abs(q[:,0])<.025)&(q[:,2]<-.006);c[m&(u<.0095)]=hexc('#4a3322');c[m&(u<.0097)&(u>.0083)]=hexc('#1a120d');c[m&(u<.0046)]=.002
    return c
mesh('kid_head','wet',(-.062,-.026,-.11),(.062,.018,-.064),.0009,lambda P:np.minimum(*both(lambda s:sph(P,(s*.039,-.004,-.0855),.0177))),8000,kid_eye)
def scalp(P,g=.01):
    d=ell(P,(0,.034,.018),(.106+g,.116+g,.114+g));line=.058-np.clip(P[...,2]+.07,0,1)*.95;return np.maximum(d,line-P[...,1])
W=lambda P,G:np.ones((len(P),3))*(.62+.38*np.clip(P[:,1:2]*5+.5,0,1))
def brows(P):return np.minimum(*both(lambda s:cap(P,(s*.02,.0355,-.1035),(s*.056,.0235,-.089),.0032,.002)))-.001*strands(P,40.,.2,1,1)
def h_short(P):
    d=scalp(P)
    for k in range(16):
        a=k*2.4;r=.075*np.sqrt((k+.5)/16);b=(np.cos(a)*r,.15-r*r*5,np.sin(a)*r+.01);d=su(d,cap(P,b,(b[0]*1.5-.012,b[1]+.022,b[2]*1.4-.02),.018,.005),.016)
    return np.minimum(d-.004*strands(P,24.),brows(P))
def h_pony(P):
    d=scalp(P,.009)
    for s in(-1,1):d=su(d,cap(P,(s*.1,.03,.04),(s*.152,.02,.055),.026,.03),.02);d=su(d,cap(P,(s*.152,.02,.055),(s*.168,-.1,.05),.03,.012),.02)
    return np.minimum(d-.0045*strands(P,24.,1,.25,1),brows(P))
def h_curl(P):return np.minimum(scalp(P,.022)-.012*np.abs(nz(P,7.))-.006*np.abs(nz(P,14.)),brows(P))
def h_long(P):
    d=scalp(P);b=np.maximum(ell(P,(0,-.05,.05),(.115,.17,.09)),-(P[...,2]+.005));b=np.maximum(b,-ell(P,(0,-.05,-.03),(.085,.16,.085)));return np.minimum(su(d,b,.02)-.004*strands(P,24.,1,.12,1),brows(P))
for i,h in enumerate((h_short,h_pony,h_curl,h_long)):mesh('kid_hair%d'%i,'hair',(-.21,-.24,-.13),(.21,.2,.16),.0028,h,15000,W)
def pj(P):
    d=ell(P,(0,.72,0),(.128,.17,.092));d=su(d,ell(P,(0,.55,0),(.13,.125,.1)),.08)
    for s in(-1,1):d=su(d,ell(P,(s*.1,.825,0),(.058,.045,.05)),.06)
    hem=np.maximum(np.hypot(P[...,0]/1.28,P[...,2])-.112,np.abs(P[...,1]-.5)-.05);d=su(d,hem,.03);d=ss(d,cap(P,(0,.97,-.01),(0,.89,-.02),.058),.012);return d-.0048*folds(P,2.2,(1,.7,1))-.002*folds(P,4.5)
def pj_col(P,G):
    c=np.ones((len(P),3))*.9;a=np.arctan2(P[:,0],P[:,2]);c[(np.abs(((a*.13/.034)%1)-.5)>.41)]=.62;pl=(np.abs(P[:,0])<.0035)&(P[:,2]<-.03);c[pl]=.45;return c
mesh('kid_body','pajama',(-.2,.42,-.15),(.2,.94,.15),.0038,pj,20000,pj_col)
def buttons(P):
    o=np.full(P.shape[:-1],9.,'f4')
    for y,z in((.82,-.084),(.74,-.097),(.66,-.099),(.58,-.107)):o=np.minimum(o,ell(P,(.006,y,z),(.0085,.0085,.005)))
    return o
mesh('kid_body','wet',(-.01,.56,-.12),(.02,.84,-.07),.0016,buttons,900,lambda P,G:np.ones((len(P),3))*.55)
mesh('kid_body','skin',(-.06,.84,-.06),(.06,1.04,.08),.004,lambda P:cap(P,(0,.84,.01),(0,.985,.018),.05,.043),900,lambda P,G:np.ones((len(P),3))*.84)
def khand(P,s,y):
    d=ell(P,(0,y-.03,0),(.0145,.03,.026))
    for k in range(4):
        z=-.019+k*.0125;d=su(d,cap(P,(0,y-.052,z),(s*-.006,y-.078+abs(k-1.5)*.004,z),.0068,.0058),.005);d=su(d,cap(P,(s*-.006,y-.078+abs(k-1.5)*.004,z),(s*-.018,y-.088+abs(k-1.5)*.004,z),.0058,.005),.004)
    return su(d,cap(P,(s*-.004,y-.02,-.02),(s*-.014,y-.05,-.038),.0082,.0062),.008)
for s,n in((-1,'l'),(1,'r')):
    def ks(P,s=s):d=join(.03,cap(P,(0,.005,0),(s*.03,-.14,.004),.048,.041),cap(P,(s*.03,-.14,.004),(s*.045,-.275,-.006),.041,.04));d=ss(d,cap(P,(s*.044,-.265,-.005),(s*.048,-.33,-.01),.032),.008);return d-.004*folds(P,3.,(1,1.6,1))
    mesh('kid_arm_'+n,'pajama',(-.11,-.3,-.07),(.11,.07,.07),.0032,ks,8000,lambda P,G:np.where((np.abs(((P[:,2:3]/.034)%1)-.5)>.41),.62,.9)*np.ones((len(P),3)))
    mesh('kid_arm_'+n,'skin',(-.03+s*.045,-.42,-.06),(.03+s*.045,-.24,.05),.0018,lambda P,s=s:su(cap(P,(s*.044,-.24,-.005),(s*.046,-.305,-.008),.024,.019),khand(P-V(s*.046,0,-.008),s,-.31),.015),7000,lambda P,G:np.ones((len(P),3))*.84)
mesh('kid_thigh','pajama',(-.1,-.24,-.1),(.1,.08,.1),.0036,lambda P:cap(P,(0,0,0),(0,-.2,0),.068,.056)-.004*folds(P,3.),4000,lambda P,G:np.where((np.abs(((P[:,0:1]/.034)%1)-.5)>.41),.62,.9)*np.ones((len(P),3)))
mesh('kid_shin','pajama',(-.09,-.2,-.09),(.09,.07,.09),.0036,lambda P:cap(P,(0,0,0),(0,-.15,0),.056,.053)-.0045*folds(P,3.,(1,2,1)),4000,lambda P,G:np.where((np.abs(((P[:,0:1]/.034)%1)-.5)>.41),.62,.9)*np.ones((len(P),3)))
mesh('kid_shin','flannel',(-.07,-.27,-.15),(.07,-.14,.07),.0026,lambda P:np.maximum(join(.03,cap(P,(0,-.15,0),(0,-.215,.005),.038,.036),ell(P,(0,-.232,-.045),(.037,.026,.072))),-.256-P[...,1])-.0016*folds(P,5.),4500,lambda P,G:np.ones((len(P),3))*hexc('#b9b4a8')*np.where(P[:,1:2]<-.248,.45,1))

# ======== the sticky alien ======== (a cheap rubber toy, a bit wrong-looking)
def alien(P):
    d=ell(P,(0,.02,.02),(.045,.02,.055));d=su(d,ell(P,(0,.024,-.085),(.068,.026,.058)),.03)
    for s in(-1,1):
        d=su(d,cap(P,(s*.035,.016,-.01),(s*.09,.013,-.035),.011,.008),.014);d=su(d,cap(P,(s*.09,.013,-.035),(s*.13,.012,-.078),.008,.008),.01);d=su(d,cap(P,(s*.024,.016,.06),(s*.055,.013,.115),.013,.009),.014);d=su(d,cap(P,(s*.055,.013,.115),(s*.07,.012,.165),.009,.008),.01)
        for k in range(3):d=su(d,cap(P,(s*.13,.012,-.078),(s*(.118+.016*k),.011,-.104+.008*k),.0055,.005),.006);d=su(d,sph(P,(s*(.118+.016*k),.011,-.106+.008*k),.0075),.004);d=su(d,cap(P,(s*.07,.011,.165),(s*(.055+.016*k),.01,.188-.005*abs(k-1)),.0055,.005),.006)
        d=su(d,cap(P,(s*.025,.028,-.13),(s*.045,.032,-.175),.005,.0032),.008);d=su(d,sph(P,(s*.045,.032,-.177),.0078),.004);d=ss(d,ell(P,(s*.03,.05,-.09),(.02,.014,.027),Ry(s*.5)),.006)
    d=ss(d,cap(P,(-.018,.046,-.048),(.018,.046,-.048),.003),.005);return d-.0008*nz(P,8.)
mesh('alien','slime',(-.15,-.006,-.19),(.15,.06,.2),.0021,alien,14000,lambda P,G:np.ones((len(P),3))*(.75+.25*np.clip(P[:,1:2]*22,0,1)))
mesh('alien','wet',(-.06,.02,-.13),(.06,.06,-.05),.0016,lambda P:np.minimum(*both(lambda s:ell(P,(s*.03,.04,-.09),(.0185,.0115,.0255),Ry(s*.5)))),2400,lambda P,G:np.ones((len(P),3))*.004)

# ======== soft furniture ========
def sofa(P):
    f=.006*folds(P,1.1)+.002*folds(P,3.);b=box(P,(0,.24,-.02),(1.44,.16,.5),.05);b=np.minimum(b,box(P,(0,.5,.44),(1.44,.36,.13),.1))
    for s in(-1,1):b=np.minimum(b,su(box(P,(s*1.38,.36,-.02),(.12,.26,.56),.06),cap(P,(s*1.38,.6,-.5),(s*1.38,.6,.5),.125),.05))
    for k in(-1,0,1):
        sag=.03*np.exp(-(((P[...,0]-k*.84)/.25)**2+((P[...,2]+.15)/.25)**2));b=np.minimum(b,box(P+sag[...,None]*V(0,1,0),(k*.84,.47,-.13),(.412,.095,.45),.075));b=np.minimum(b,box(P,(k*.84,.72,.26),(.405,.25,.115),.1,Rx(-.16)))
    return b-f
mesh('sofa','upholstery',(-1.56,.06,-.66),(1.56,1.02,.64),.0125,sofa,42000,lambda P,G:np.ones((len(P),3))*hexc('#4a5048')*(.85+.3*np.clip(nz(P,.5,1)*.3+.4,0,1))[:,None])
def chair(P):
    b=box(P,(0,.25,0),(.47,.17,.45),.05);b=np.minimum(b,box(P,(0,.62,.38),(.5,.42,.13),.11,Rx(-.12)))
    for s in(-1,1):b=np.minimum(b,su(box(P,(s*.46,.33,-.02),(.1,.24,.46),.06),cap(P,(s*.46,.57,-.44),(s*.46,.57,.38),.11),.05));b=np.minimum(b,ell(P,(s*.44,.85,.22),(.09,.2,.17)))
    sag=.04*np.exp(-((P[...,0]/.2)**2+((P[...,2]+.05)/.2)**2));b=np.minimum(b,box(P+sag[...,None]*V(0,1,0),(0,.46,-.07),(.36,.1,.41),.08))
    for x in(-.18,0,.18):
        for y in(.62,.8):b=ss(b,sph(P,(x+(.09 if y>.7 else 0),y,.215),.018),.05)
    return b-.005*folds(P,1.3)-.0015*folds(P,4.)
mesh('armchair','leather',(-.64,.06,-.62),(.64,1.12,.62),.0085,chair,26000,lambda P,G:np.ones((len(P),3))*hexc('#4a3424')*(.8+.35*np.clip(nz(P,.7,1)*.3+.4,0,1))[:,None])
def bag(P):
    q=P.copy();d=ell(q,(0,.27,0),(.55,.33,.53));d=su(d,ell(q,(.05,.52,.06),(.28,.2,.27)),.2);d=np.maximum(d,-P[...,1]+.002);a=np.arctan2(P[...,0]-.02,P[...,2]-.02)
    d=ss(d,(np.abs(np.sin(a*3))*np.hypot(P[...,0],P[...,2])-.004),.02)*1.;return d-.016*folds(P,.9)-.005*folds(P,2.2)
mesh('beanbag','upholstery',(-.62,-.01,-.6),(.62,.78,.62),.0105,bag,16000,lambda P,G:np.ones((len(P),3))*.8)
def sbag(P):
    q=(P-V(0,0,.1));t=np.clip((q[...,2]+.62)/1.3,0,1);w=.36-.08*t;h=.075+.03*np.sin(t*7+1);puff=.013*np.abs(np.sin(q[...,2]*np.pi/.145))+.007*np.abs(np.sin(q[...,0]*np.pi/.2))
    d=ell(q,(0,.06,.0),(.37,.105,.72));d=su(d,ell(q,(.04,.11,.28),(.25,.09,.36)),.1);d=su(d,ell(q,(-.12,.11,-.18),(.19,.06,.2)),.1);d=np.maximum(d,-P[...,1]+.003);return d-puff-.01*folds(P,1.1)
def sb_col(P,G):return np.ones((len(P),3))*(.82-.3*(np.abs(np.sin((P[:,2:3]-.1)*np.pi/.145))<.09))
mesh('sleepbag','upholstery',(-.46,-.01,-.72),(.46,.3,.96),.0095,sbag,16000,sb_col)
def pillow(P):
    x,z=np.abs(P[...,0])/.27,np.abs(P[...,2])/.18;e=np.maximum(0,(1-x**3.2)*(1-z**3.2));hh=.075*e**.45+.004;return np.maximum((np.abs(P[...,1]-.075)-hh)*.6,np.maximum(x-1,z-1)*.1)-.004*folds(P,2.2)
mesh('pillow','upholstery',(-.3,-.02,-.21),(.3,.18,.21),.006,pillow,7000,lambda P,G:np.ones((len(P),3))*hexc('#a8a294'))
def tent(P):  # the blanket fort: a heavy blanket over a pole
    x=np.abs(P[...,0]);z=P[...,2];ridge=1.36-.05*np.cos(z*1.4);slope=ridge-x*1.28-.1*np.sin(np.clip(x/1.05,0,1)*np.pi);fo=.05*np.sin(z*11+x*2)*np.clip(x,0,1)**1.3+.025*np.sin(z*23+1)*np.clip(x-.3,0,1)
    d=np.abs(P[...,1]-slope-fo)*.55-.008;return np.maximum(d,np.maximum(np.abs(z-.1)-1.1-.05*np.sin(x*9),np.maximum(x-1.09,.008-P[...,1])))
mesh('tent','upholstery',(-1.14,-.01,-1.1),(1.14,1.46,1.3),.0115,tent,24000,lambda P,G:np.where((np.sin(P[:,2:3]*24)>.72)|(np.sin(P[:,0:1]*24)>.72),hexc('#4a4038'),hexc('#7d7264'))*np.ones((len(P),3)))
def drape(P):  # one curtain panel, 1 m wide
    x=P[...,0];y=P[...,1];g=.35+.65*np.clip((2.5-y)/2.5,0,1);z=.055*np.sin(x*30+.8*np.sin(y*1.7))*g+.02*np.sin(x*61+2)*g;return np.maximum(np.abs(P[...,2]-z)*.42-.006,np.maximum(np.abs(x)-.47-.01*np.sin(y*3),np.maximum(y-2.5,.04-y)))
mesh('drape','velvet',(-.5,0,-.11),(.5,2.53,.11),.0095,drape,20000,lambda P,G:np.ones((len(P),3))*hexc('#4f1a20')*(.55+.45*np.clip(P[:,1:2]/1.2,0,1)))
def heap(P):
    d=ell(P,(0,.05,0),(.4,.1,.4))
    for k in range(6):d=su(d,ell(P,(np.cos(k*1.05)*.2,.1+.02*(k%3),np.sin(k*1.05)*.2),(.2,.07,.13),Ry(k*1.3)),.03)
    return d-.022*folds(P,1.9)-.006*folds(P,4.)
def heap_col(P,G):
    k=(np.floor((np.arctan2(P[:,2],P[:,0])/np.pi+1)*3+nz(P,1.,1)*.25)%6).astype(int);return np.array([hexc(h) for h in('#8f8a7c','#3a4a5e','#5e2a2a','#8f8a7c','#45553f','#6f6a60')])[k]
mesh('laundry','upholstery',(-.52,-.06,-.52),(.52,.3,.52),.0095,heap,12000,heap_col)
def cushion(P):return box(P,(0,.21,0),(.37,.2,.17),.11)-.006*folds(P,1.6)-.002*folds(P,4.)
mesh('cushion','upholstery',(-.42,-.03,-.22),(.42,.45,.22),.0095,cushion,7000,lambda P,G:np.ones((len(P),3))*hexc('#4a5048'))
def dust(P):  # something with a high back, under a dust sheet
    d=join(.22,box(P,(0,.33,0),(.4,.3,.38),.12),box(P,(0,.72,.27),(.36,.42,.1),.12));
    for s in(-1,1):d=su(d,box(P,(s*.36,.45,-.03),(.07,.28,.32),.08),.12)
    low=np.clip((.55-P[...,1])/.55,0,1);a=np.arctan2(P[...,0],P[...,2]);d-=low*(.045+.028*np.sin(a*13+P[...,1]*2)+.014*np.sin(a*29+1));d=np.maximum(d,.008-P[...,1])
    return d-.014*folds(P,1.1,(1,.45,1))-.004*folds(P,3.,(1,.6,1))
mesh('dust','upholstery',(-.62,0,-.62),(.62,1.3,.62),.0085,dust,18000,lambda P,G:np.ones((len(P),3))*hexc('#a9a497')*(.72+.28*np.clip(P[:,1:2]/.9,0,1))*(.9+.2*np.clip(nz(P,.9,1)*.3+.4,0,1))[:,None])
def khold(P):  # your own hand in first person, holding up the toy
    d=ell(P,(0,-.03,.03),(.035,.019,.042))
    for k in range(4):x=-.026+k*.0175;d=su(d,cap(P,(x,-.024,-.003),(x*1.15,-.004,-.035),.0098,.0088),.008);d=su(d,cap(P,(x*1.15,-.004,-.035),(x*1.1,.02,-.036),.0086,.0072),.006)
    d=su(d,cap(P,(-.034,-.03,.03),(-.05,-.002,.006),.0115,.0095),.012);d=su(d,cap(P,(-.05,-.002,.006),(-.038,.02,-.008),.0092,.0076),.006);return su(d,cap(P,(.005,-.045,.07),(.02,-.085,.14),.024,.027),.02)
mesh('hold','skin',(-.075,-.13,-.06),(.07,.045,.18),.0018,khold,9000,lambda P,G:np.ones((len(P),3))*.84)
mesh('hold','pajama',(-.09,-.36,.06),(.17,-.02,.44),.005,lambda P:ss(cap(P,(.016,-.075,.12),(.09,-.28,.4),.042,.052),cap(P,(.01,-.05,.07),(.018,-.08,.125),.03),.008)-.005*folds(P,3.,(1,1.5,1)),6000,lambda P,G:np.ones((len(P),3))*.85)
stoop();write(); print(len(files),'files')
