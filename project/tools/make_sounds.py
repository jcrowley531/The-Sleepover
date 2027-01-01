# Makes the game's sound effects from scratch. Run: python3 tools/make_sounds.py
import numpy as np, wave, os
R=44100; rng=np.random.default_rng(7); out=os.path.join(os.path.dirname(__file__),'..','assets','sounds')
t=lambda s:np.arange(int(R*s))/R
def lp(x,k):
    y=np.zeros_like(x);a=0.
    for i,v in enumerate(x):a+=k*(v-a);y[i]=a
    return y
def save(n,x,g=.8,fade=True):
    x=x/np.max(np.abs(x))*g
    if fade:x[-300:]*=np.linspace(1,0,300)
    with wave.open(f'{out}/{n}.wav','wb') as w:w.setnchannels(1);w.setsampwidth(2);w.setframerate(R);w.writeframes((x*32767).astype('<i2').tobytes())
noise=lambda q:rng.normal(size=len(q))
q=t(.3);n=noise(q);save('splat',lp(n,.3)*np.exp(-q*38)+.8*np.sin(2*np.pi*np.cumsum(420*np.exp(-q*16)+90)/R)*np.exp(-q*20),.8)
q=t(.5);save('thump',np.sin(2*np.pi*np.cumsum(70*np.exp(-q*8)+38)/R)*np.exp(-q*11)+.25*lp(noise(q),.05)*np.exp(-q*20),.9)
q=t(.22);save('throw',lp(noise(q),.2)*np.sin(np.pi*q/.22)**2,.35)
q=t(.18);save('pickup',np.sin(2*np.pi*np.cumsum(500+2600*q)/R)*np.exp(-q*14)*np.minimum(1,q*200),.4)
q=t(.16);save('peel',np.sin(2*np.pi*np.cumsum(900-3600*q)/R)*np.exp(-q*16)*np.minimum(1,q*200),.4)
q=t(.08);save('step',lp(noise(q),.06)*np.exp(-q*60)*np.minimum(1,q*400),.5)
q=t(.34);save('stomp',np.sin(2*np.pi*np.cumsum(85*np.exp(-q*12)+42)/R)*np.exp(-q*14)+.5*lp(noise(q),.08)*np.exp(-q*30),.95)
q=t(.45);save('rustle',lp(noise(q),.35)*(np.abs(np.sin(q*22))**2)*np.exp(-q*6),.4)
def wah(notes,name):  # a muted trombone "voice" for Dad
    x=[]
    for f,d,op in notes:
        q=t(d);ph=np.cumsum(f*(1+.05*np.sin(2*np.pi*5.5*q))*(1-.12*q/d))/R
        saw=sum(np.sin(2*np.pi*k*ph)/k for k in range(1,22)); form=.03+.2*op*np.sin(np.pi*np.minimum(1,q/d*1.1))**1.5
        y=np.zeros_like(saw);a=b=0.
        for i in range(len(saw)):
            a+=form[i]*(saw[i]-a);b+=form[i]*(a-b);y[i]=b
        x.append(y*np.sin(np.pi*np.minimum(1,q/d))**.4);x.append(np.zeros(int(R*.035)))
    x=np.concatenate(x);x=np.tanh(x*2.2);save(name,x,.8)
wah([(118,.3,1),(150,.16,.8),(140,.17,.7),(165,.46,1)],'dad1')
wah([(130,.2,.9),(125,.18,.8),(172,.34,1),(120,.2,.7),(100,.44,.9)],'dad2')
wah([(105,.26,.6),(98,.5,.5)],'dad_hmm')
wah([(185,.17,1),(238,.62,1)],'dad_gotcha')
def notes(fs,gap,d,dec,h=(.35,.15)):
    x=np.zeros(int(R*(gap*len(fs)+d)))
    for i,f in enumerate(fs):
        q=t(d);y=(np.sin(2*np.pi*f*q)+h[0]*np.sin(4*np.pi*f*q)+h[1]*np.sin(6*np.pi*f*q))*np.exp(-q*dec)*np.minimum(1,q*250);s=int(R*gap*i);x[s:s+len(y)]+=y
    return x
save('alarm',notes([233,220,233,220,196],.11,.4,7,(.6,.4)),.7);save('busted',notes([311,294,277,262],.2,.6,4,(.6,.4)),.7)
save('clear',notes([392,494,587],.1,.5,6),.5);save('win',notes([523,659,784,1047,1319],.13,.9,4),.6);save('lose',notes([330,294,262,196],.24,.9,3.5,(.5,.3)),.6)
q=t(.7);f=np.interp(q,[0,.08,.2,.3,.36,.7],[620,880,700,640,1150,760]);am=(np.sin(np.pi*np.minimum(1,q/.16))**2)*(q<.16)+(np.sin(np.pi*np.clip((q-.2)/.45,0,1))**.8)*(q>.2)
save('chicken',np.tanh(3*np.sin(2*np.pi*np.cumsum(f)/R)+1.4*np.sin(4*np.pi*np.cumsum(f)/R))*am,.5)
q=t(.9);hb=lambda a:np.sin(2*np.pi*np.cumsum(48+30*np.exp(-np.maximum(0,q-a)*30))/R)*np.exp(-np.maximum(0,q-a)*16)*(q>a);save('heart',hb(.02)+.75*hb(.26),.8)
q=t(8.);x=.05*lp(noise(q),.02)*4
for k in range(13):
    s=.3+k*.6;m=(q>s)&(q<s+.36);x+=m*np.sin(2*np.pi*4300*q)*np.maximum(0,np.sin(2*np.pi*28*(q-s)))*np.sin(np.pi*np.clip((q-s)/.36,0,1))*.16
save('night',x,.16,False)
q=t(.05);save('click',lp(noise(q),.5)*np.exp(-q*140),.3)

# ---- the frightening ones ----
from scipy.signal import butter, sosfilt, sosfiltfilt, fftconvolve
bp=lambda x,a,b,o=2:sosfilt(butter(o,[a,b],'band',fs=R,output='sos'),x)
low=lambda x,a,o=2:sosfilt(butter(o,a,'low',fs=R,output='sos'),x)
high=lambda x,a,o=2:sosfilt(butter(o,a,'high',fs=R,output='sos'),x)
slow=lambda n,f:(lambda y:y/np.max(np.abs(y)))(sosfiltfilt(butter(2,f,'low',fs=R,output='sos'),rng.normal(size=n+2*R))[R:-R])
def hall(x,d=1.4,wet=.35,tone=3000):
    k=t(d);ir=low(rng.normal(size=len(k)),tone)*np.exp(-k*5/d);ir/=np.sqrt(np.sum(ir**2));y=fftconvolve(x,ir);z=np.zeros(len(y));z[:len(x)]=x;return z+wet*y*np.sqrt(np.mean(x**2)+1e-9)/np.sqrt(np.mean(y**2)+1e-9)
def seamless(x,f=1.):  # fades the end into the start
    n=int(R*f);a=np.sqrt(np.linspace(0,1,n));y=x[:-n].copy();y[:n]=y[:n]*a+x[-n:]*a[::-1];return y
VOW={'a':(720,1150,2500),'o':(460,820,2400),'u':(320,760,2250),'e':(500,1700,2450),'i':(300,2050,2800),'m':(240,900,2100)}
def growl(sylls,name,g=.85,rough=1.):  # a low, ruined voice; the words are in the captions
    out=[]
    for v,f0,d,br in sylls:
        q=t(d);n=len(q);f=f0*(1.06-.2*q/d)*(1+.035*slow(n,14)*rough);ph=np.cumsum(f)/R
        src=(2*(ph%1)-1)*(1+.55*rough*np.sign(np.sin(np.pi*ph)))+.5*slow(n,90)*rough          # every other pulse is weaker: vocal fry
        src=src*(1-br)+br*rng.normal(size=n)*.9;y=.5*low(src,260)
        for fr,amp,w in zip(VOW[v],(1,.62,.3),(90,130,190)):y+=amp*bp(src,fr*.9-w/2,fr*.9+w/2)*3
        y+=.05*br*high(src,3200);out+=[y*np.minimum(1,q/.035)*np.minimum(1,(d-q)/.08),np.zeros(int(R*.045))]
    x=np.concatenate(out);x=np.tanh(x/np.max(np.abs(x))*2.6);oct_=np.interp(np.arange(len(x))*.84,np.arange(len(x)),x);x=x+.55*oct_;save(name,hall(x,1.,.28,2200),g)
growl([('a',82,.22,.2),('e',78,.16,.2),('i',86,.2,.25),('u',74,.42,.25)],'dad1')
growl([('u',80,.24,.2),('o',86,.24,.2),('m',74,.14,.1),('i',78,.2,.3),('a',66,.5,.25)],'dad2')
growl([('m',70,.5,.3),('o',62,.34,.55),('a',56,.62,.7)],'dad_hmm',.7)
growl([('o',105,.2,.1),('a',132,.75,.15)],'dad_gotcha',.9,1.3)
# breathing: in through the nose, a rattling breath out
q=t(4.2);n=len(q);inn=np.sin(np.pi*np.clip((q-.2)/1.3,0,1))**1.3;ou=np.sin(np.pi*np.clip((q-1.8)/1.9,0,1))**.8;ns=rng.normal(size=n)
rat=np.maximum(0,np.sin(2*np.pi*np.cumsum(27+7*slow(n,5))/R))**6;save('breath',bp(ns,900,2400)*inn*.5+bp(ns,300,1100)*ou*(.55+.9*rat)+low(ns,200)*ou*.3,.7)
# rain on the windows, with wind behind it
n=int(R*11);x=bp(rng.normal(size=n),500,7000,1)*.16*(1+.35*slow(n,.4))+low(rng.normal(size=n),240)*1.1*(.6+.5*slow(n,.25))
w=rng.normal(size=n);x+=sum(bp(w,c*.97,c*1.03)*a*np.clip(slow(n,.35)*1.2+.15,0,1) for c,a in((310,1.1),(415,.8),(620,.4)))
for k in range(900):
    s=rng.integers(0,n-900);m=rng.integers(150,500);e=np.exp(-np.arange(m)/rng.uniform(12,45));x[s:s+m]+=rng.normal(size=m)*e*rng.uniform(.05,.4)
save('rain',seamless(x),.5,False)
# the drone under everything
n=int(R*17);q=np.arange(n)/R;x=np.zeros(n)
for f,a in((36.7,1.),(38.9,.8),(55.,.5),(58.3,.42),(77.8,.22),(110.,.1),(116.5,.1)):x+=a*np.sin(2*np.pi*f*q+1.5*slow(n,.3))*(.6+.4*slow(n,.3))
x+=bp(rng.normal(size=n),180,420)*.16*(1+slow(n,.3))+.05*np.sin(2*np.pi*np.cumsum(930+28*slow(n,.5))/R)*np.clip(slow(n,.25),0,1);save('drone',seamless(np.tanh(x*.8),2.),.6,False)
# thunder
for i in(1,2):
    q=t(5.5);n=len(q);c=rng.normal(size=n);x=low(c,130)*6*np.exp(-q*.75)*np.clip(.7+.9*slow(n,3),.1,2)
    if i==1:x+=bp(c,150,2500)*np.exp(-q*7)*(1+1.5*(slow(n,40)>0))*1.3
    x=np.tanh(x*1.5)*np.minimum(1,q/.02)*np.minimum(1,(5.5-q)/1.2);save('thunder%d'%i,x,.95)
# old floorboards
for i,(f,d) in enumerate(((62,1.1),(88,.8),(48,1.5))):
    q=t(d);n=len(q);rate=f*(1+.5*np.sin(np.pi*q/d)+.25*slow(n,6));ph=np.cumsum(rate)/R;tick=np.diff(np.floor(ph),prepend=0)*rng.uniform(.4,1,n);x=np.zeros(n)
    for c,a in((410,1.),(780,.7),(1330,.35),(2100,.15)):x+=a*bp(tick,c*.96,c*1.04)*30
    save('creak%d'%(i+1),hall(x*np.sin(np.pi*q/d)**.7,1.3,.5,2600),.6)
# a whisper with no words in it
q=t(1.9);n=len(q);ns=rng.normal(size=n);x=np.zeros(n)
for k,(c1,c2) in enumerate(((1900,3600),(800,1500),(2400,5200),(1100,2100),(600,1200),(2600,6000))):
    e=np.exp(-((q-.22-k*.27)/.1)**2);x+=bp(ns,c1,c2)*e
save('whisper',hall(x,1.8,.8,5000),.4)
# the mains dipping
q=t(.9);x=np.sign(np.sin(2*np.pi*60*q))*.4+np.sign(np.sin(2*np.pi*120.7*q))*.3;save('buzz',bp(x,300,3500)*np.exp(-q*3)*(.5+.5*(slow(len(q),22)>0)),.4)
# an old clock striking
q=t(4.5);x=sum(a*np.sin(2*np.pi*f*q)*np.exp(-q*d) for f,a,d in((196,1,.9),(233.5,.6,1.3),(392,.5,1.6),(468,.5,1.9),(593,.35,2.6),(811,.25,3.6),(1174,.12,6)));save('chime',hall(x*np.minimum(1,q*300),2.,.3),.55)
# other kids being caught: a short gasping shriek, far off in the dark
for i,f0 in((1,720),(2,610)):
    q=t(.85);n=len(q);f=f0*(1+.5*np.sin(np.pi*np.minimum(1,q/.5))**.7-.25*q)*(1+.02*slow(n,30));ph=np.cumsum(f)/R;src=2*(ph%1)-1+.25*rng.normal(size=n);x=bp(src,900,1700)+.6*bp(src,2400,3600)+.3*low(src,900);save('scream%d'%i,hall(np.tanh(x*2.5)*np.minimum(1,q/.03)*np.minimum(1,(.85-q)/.25),1.6,.5),.6)
# the scare: everything at once
q=t(1.9);n=len(q);on=np.clip((q-.1)/.03,0,1);x=np.zeros(n)
for f in(1480,1570,1663,1865,2093,2217,2960):
    ph=np.cumsum(f*(1+.25*np.clip(q-.1,0,1)+.02*slow(n,18)))/R;x+=(2*(ph%1)-1)*.3
x=bp(x,900,7000);f=150*(1+.8*np.sin(np.pi*np.clip((q-.1)/1.2,0,1)))*(1+.08*slow(n,45));ph=np.cumsum(f)/R;roar=(2*(ph%1)-1)*(1+.7*np.sign(np.sin(np.pi*ph)))+rng.normal(size=n)*.7
y=bp(roar,500,1100)*2.2+bp(roar,1300,2600)*1.5+low(roar,400);boom=np.sin(2*np.pi*np.cumsum(95*np.exp(-np.maximum(0,q-.1)*5)+30)/R)*np.exp(-np.maximum(0,q-.1)*3)*1.6
env=on*np.where(q<1.05,1,np.exp(-(q-1.05)*9));save('scare',np.tanh((x*.9+y)*1.4*env+boom*on)+.25*low(rng.normal(size=n),900)*np.clip(q/.1,0,1)*(q<.1),.97)
# losing: no tune, just a low bell
q=t(3.5);x=sum(a*np.sin(2*np.pi*f*q)*np.exp(-q*d) for f,a,d in((65.4,1,.8),(69.3,.8,.9),(130.8,.5,1.2),(155.6,.4,1.5),(311,.15,2.5)));save('lose',hall(x*np.minimum(1,q*80),2.,.4),.7)
q=t(1.3);save('chicken',hall(np.tanh(2*np.sin(2*np.pi*np.cumsum(210*np.exp(-q*.9))/R))*np.exp(-q*2.2)*(1+.4*np.sin(2*np.pi*11*q)),1.5,.5,1200),.5)
q=t(.55);save('stomp',hall(np.sin(2*np.pi*np.cumsum(72*np.exp(-q*10)+34)/R)*np.exp(-q*9)+.5*low(rng.normal(size=len(q)),300)*np.exp(-q*22),.6,.3,700),.95)
