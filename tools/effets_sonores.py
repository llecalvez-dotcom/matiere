#!/usr/bin/env python3
"""Sons originaux de la cinématique du Big Bang et des rencontres dangereuses,
entièrement synthétisés (aucun échantillon tiers).
Usage : python3 tools/effets_sonores.py dossier
puis   godot --headless --path game --script res://../tools/import_sons.gd -- dossier
Les repères de « genesis » suivent CUTS dans game/genesis.gd."""
import os, sys, wave
import numpy as np
SR=22050
rng=np.random.default_rng(1927)
def ramp(x,a,b): k=np.clip((x-a)/(b-a),0,1); return k*k*(3-2*k)
def times(length): return np.arange(int(SR*length))/SR
def noise(n,soft):
    """Bruit adouci : plus soft est grand, plus il est grave."""
    m=int(soft*6)+1; k=np.exp(-np.arange(m)/soft); s=np.convolve(rng.standard_normal(n+m),k/k.sum())[m:m+n]
    return s/np.abs(s).max()
def sweep(f): return np.sin(2*np.pi*np.cumsum(f)/SR)
def room(dry,length,decay,level):
    m=int(length*SR); x=np.arange(m)/SR; n=len(dry); size=1<<int(np.ceil(np.log2(n+m))); out=[]
    for ear in range(2):
        tail=rng.standard_normal(m)*np.exp(-x*decay)*np.minimum(1,x*50); tail=np.convolve(tail,np.ones(5)/5)[:m]
        wet=np.fft.irfft(np.fft.rfft(dry,size)*np.fft.rfft(tail,size),size)[:n]; out.append(dry+level*wet/np.abs(wet).max()*np.abs(dry).max())
    return np.stack(out,1)
def store(name,mix,peak=.86):
    if mix.ndim==1: mix=mix[:,None]
    mix=mix/np.abs(mix).max()*peak
    with wave.open(os.path.join(sys.argv[1],name+'.wav'),'wb') as out:
        out.setnchannels(mix.shape[1]); out.setsampwidth(2); out.setframerate(SR); out.writeframes((mix*32767).astype('<i2').tobytes())
    print("%-10s %5.1f s   niveau %.3f"%(name,len(mix)/SR,np.sqrt((mix**2).mean())))

# Cinématique : contraction (0–7 s), silence d'un point (7–10,5 s), explosion, longue résonance.
t=times(34.); n=len(t); s=np.zeros(n)
pull=ramp(t,0,6.8)*(t<7.05)*(1-ramp(t,6.95,7.05))
s+=sweep(38+52*ramp(t,0,7)**2)*pull*.55
s+=noise(n,14)*pull**2.2*.8
for k,f in enumerate((110,164.8,220,277.2)): s+=sweep(f*(1+.9*ramp(t,1,7)**3)*(1+.002*np.sin(2*np.pi*(.3+.1*k)*t)))*pull**1.5*.10
hold=ramp(t,7.3,8.4)*(1-ramp(t,10.2,10.45)); s+=np.sin(2*np.pi*1318.5*t)*hold*.045*(.7+.3*np.sin(2*np.pi*(2+3*ramp(t,8,10.4))*t))
s+=np.sin(2*np.pi*41.2*t)*hold*.10
x=np.maximum(0,t-10.5); on=(t>=10.5)
s+=sweep(30+95*np.exp(-x*4.2))*np.exp(-x*.42)*on*np.minimum(1,x*400)*1.25
s+=noise(n,9)*np.exp(-x*.8)*on*np.minimum(1,x*300)*1.0+noise(n,2)*np.exp(-x*2.6)*on*.35
for k,f in enumerate((73.4,110,146.8,185,220,293.7,370)): 
    glow=ramp(t,11.5+.5*k,16+.5*k)*(1-ramp(t,27,33.6))
    for d in (-.0019,.0023): s+=np.sin(2*np.pi*f*(1+d)*t+k)*glow*.085/(1+.12*k)
for k,at in enumerate((15.2,16.6,17.5,19.4,20.3,22.6,24.1)):
    y=np.maximum(0,t-at); s+=np.sin(2*np.pi*(587.3,880,740,1174.7,987.8,1480,880)[k]*y)*np.exp(-y*1.9)*np.minimum(1,y*180)*.05
store('genesis',np.tanh(room(s,3.4,1.6,.45)/np.abs(s).max()*1.7))

# Alerte : deux notes douces, bouclables, sans stridence.
t=times(2.4); s=np.zeros(len(t))
for at,f in((0.,392.),(.34,311.1)):
    y=np.maximum(0,t-at); s+=(np.sin(2*np.pi*f*y)+.32*np.sin(4*np.pi*f*y)+.1*np.sin(6*np.pi*f*y))*np.exp(-y*4.6)*np.minimum(1,y*90)
store('alarm',s,.5)
# Choc sur la coque : coup sourd, métal qui résonne, vaisselle.
t=times(3.2); s=sweep(44+130*np.exp(-t*22))*np.exp(-t*3.4)*1.2+noise(len(t),5)*np.exp(-t*7)*.9
for f,d,a in((187,1.7,.30),(311,2.3,.20),(463,2.9,.15),(742,3.8,.10),(1210,5.2,.06)): s+=np.sin(2*np.pi*f*t+f)*np.exp(-t*d)*a
s+=noise(len(t),1.2)*np.exp(-np.maximum(0,t-.05)*11)*(t>.05)*.35
store('impact',np.tanh(room(s*np.minimum(1,t*900),1.6,3.2,.3)*1.2))
# Propulseurs : souffle qui monte, puis retombe.
t=times(3.4); shape=ramp(t,0,.22)*(1-ramp(t,1.5,3.3)); s=noise(len(t),6)*shape+noise(len(t),1.6)*shape**2*.35+sweep(52+26*ramp(t,0,.6)-20*ramp(t,1.6,3.3))*shape*.5
store('thrust',room(s,1.1,4,.2),.7)
# Tir d'interception et roche brisée.
t=times(.5); store('shot',(sweep(240+900*np.exp(-t*26))*np.exp(-t*11)*.6+noise(len(t),2.2)*np.exp(-t*24))*np.minimum(1,t*1500),.5)
t=times(1.7); s=noise(len(t),4)*np.exp(-t*6)+sweep(50+90*np.exp(-t*14))*np.exp(-t*4.5)*.9
for k in range(16):
    y=np.maximum(0,t-rng.uniform(.02,.7)); s+=np.sin(2*np.pi*rng.uniform(900,3600)*y)*np.exp(-y*rng.uniform(22,60))*(y>0)*rng.uniform(.04,.14)
store('shatter',room(s*np.minimum(1,t*900),1.2,4,.25),.75)
# Réparation : résine injectée, puis scellée.
t=times(.42); store('weld',(noise(len(t),1.1)*(.6+.4*np.sin(2*np.pi*31*t))*np.exp(-t*7)+np.sin(2*np.pi*(180+420*t)*t)*np.exp(-t*6)*.35)*np.minimum(1,t*300),.42)
t=times(1.5); s=np.zeros(len(t))
for at,f in((0,523.3),(.12,784),(.26,1046.5)):
    y=np.maximum(0,t-at); s+=np.sin(2*np.pi*f*y)*np.exp(-y*4)*np.minimum(1,y*200)
store('sealed',room(s,1.2,4,.3),.45)
