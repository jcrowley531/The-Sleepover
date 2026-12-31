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
