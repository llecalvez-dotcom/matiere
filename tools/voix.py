#!/usr/bin/env python3
"""La voix de l'univers : une boucle douce par famille d'astres, la cloche d'arrivée,
le ronron de la Fonderie et l'éclat des supernovas. Tout est synthétisé ici, sans
aucun échantillon tiers. Les notes sont celles de ré majeur, comme la musique de fin.
Usage : python3 tools/voix.py dossier
puis   godot --headless --path game --script res://../tools/import_sons.gd -- dossier
L'ordre des notes est repris dans game/choir.gd."""
import os, sys, wave
import numpy as np
SR=16000
rng=np.random.default_rng(1618)
NOTES=[293.66,440.,369.99,587.33,220.,329.63,146.83,493.88,739.99,880.,110.,1174.66,987.77,73.42,659.26,246.94,185.,554.37]
# Durées toutes différentes et sans rapport simple : l'accord ne se répète jamais.
LENGTHS=[23.3,31.1,27.7,34.9,29.3,37.3,41.9,33.7,39.1,42.7,38.3,36.1,40.7,43.,32.3,35.3,41.1,30.1]
def store(name,mix,peak):
    mix=mix/np.abs(mix).max()*peak
    with wave.open(os.path.join(sys.argv[1],name+'.wav'),'wb') as out:
        out.setnchannels(1); out.setsampwidth(2); out.setframerate(SR); out.writeframes((mix*32767).astype('<i2').tobytes())
    print("%-10s %5.1f s   niveau %6.1f dB"%(name,len(mix)/SR,20*np.log10(np.sqrt((mix**2).mean()))))
def hall(dry,length,decay,level):
    m=int(length*SR); x=np.arange(m)/SR; tail=rng.standard_normal(m)*np.exp(-x*decay)*np.minimum(1,x*30)
    tail=np.convolve(tail,np.ones(9)/9)[:m]; size=1<<int(np.ceil(np.log2(len(dry)+m)))
    wet=np.fft.irfft(np.fft.rfft(dry,size)*np.fft.rfft(tail,size),size)[:len(dry)]
    return dry+level*wet/np.abs(wet).max()*np.abs(dry).max()
def bump(t,a,b,rise,fall): return np.sin(np.pi*.5*np.clip((t-a)/rise,0,1))**2*np.sin(np.pi*.5*np.clip((b-t)/fall,0,1))**2
for i,(f,length) in enumerate(zip(NOTES,LENGTHS)):
    t=np.arange(int(SR*length))/SR; s=np.zeros(len(t))
    if f<500:
        # Une nappe qui monte, tient et s'éteint avant la fin de la boucle.
        body=bump(t,.2,length*.80,length*.34,length*.40)
        # Un second fil très discret suffit à la faire vivre : deux fils égaux s'annuleraient.
        for d,a in((0.,.85),(.0007,.15)):
            for k,h in((1,1.),(2,.30),(3,.12),(4,.05)): s+=a*h*np.sin(2*np.pi*f*k*(1+d)*t+k*i+.35*np.sin(2*np.pi*(.11+.013*i)*t))
        s*=body*(.86+.14*np.sin(2*np.pi*(.17+.01*i)*t+i))
        s+=rng.standard_normal(len(t))*0
    else:
        # Au-dessus, quelques gouttes de verre très espacées : une note tenue y fatiguerait.
        for at in length*np.array([.04,.31,.47]) if i%2 else length*np.array([.08,.40]):
            y=np.maximum(0,t-at); on=np.minimum(1,y*14)
            for h,a,d in((1,1.,.55),(2.003,.24,1.1),(3.01,.08,2.2)): s+=a*np.sin(2*np.pi*f*h*y)*np.exp(-y*d)*on
        s*=np.minimum(1,(length-t)/6.)
    store("voix%02d"%i,hall(s,2.6,1.7,.55)*np.minimum(1,(length-t)/2.),.6)
# Cloche d'arrivée, accordée sur 440 Hz : le jeu la transpose sur la note de la famille.
t=np.arange(int(SR*2.6))/SR; s=np.zeros(len(t))
for h,a,d in((1,1.,2.1),(2.0,.34,3.2),(2.76,.16,5.),(4.07,.08,8.)): s+=a*np.sin(2*np.pi*440*h*t)*np.exp(-t*d)
store('cloche',hall(s*np.minimum(1,t*220),1.8,2.6,.30)*np.minimum(1,(2.6-t)/.5),.6)
# Ronron de l'assemblage : bouclable, un nombre entier de périodes.
t=np.arange(int(SR*4))/SR; s=sum(a*np.sin(2*np.pi*round(73.42*4*k)/4*t+k) for k,a in((1,1.),(2,.42),(3,.2),(5,.06)))*(.88+.12*np.sin(2*np.pi*.5*t))
store('ronron',s,.6)
# Supernova : le souffle après l'effondrement, puis une résonance de ré.
t=np.arange(int(SR*7))/SR; soft=np.convolve(rng.standard_normal(len(t)+240),np.exp(-np.arange(240)/40.))[240:240+len(t)]; soft/=np.abs(soft).max()
s=np.sin(2*np.pi*np.cumsum(29+88*np.exp(-t*4.))/SR)*np.exp(-t*.75)*1.2+soft*np.exp(-t*1.1)*.9
for k,f in enumerate((73.42,110.,146.83,220.)): s+=np.sin(2*np.pi*f*t+k)*bump(t,.3,7.,1.6,4.5)*.16
store('eclat',np.tanh(hall(s*np.minimum(1,t*300),2.4,1.6,.35)*1.1)*np.minimum(1,(7-t)/2.),.8)
