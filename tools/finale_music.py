#!/usr/bin/env python3
"""Musique originale du grand final, entièrement synthétisée (aucun échantillon tiers).
Usage : python3 tools/finale_music.py sortie.wav
Les repères suivent les durées de CHAPTERS dans game/finale.gd."""
import sys, wave
import numpy as np
SR=22050
LENGTH=112.
START=[0,9,20,33,46,61,74]
n=int(SR*LENGTH); t=np.arange(n)/SR
rng=np.random.default_rng(1923)
left=np.zeros(n); right=np.zeros(n)
NOTE={'C':0,'C#':1,'D':2,'D#':3,'E':4,'F':5,'F#':6,'G':7,'G#':8,'A':9,'A#':10,'B':11}
def hz(name): return 440.*2**((NOTE[name[:-1]]+12*(int(name[-1])+1)-69)/12)
def ramp(x,a,b): k=np.clip((x-a)/(b-a),0,1); return k*k*(3-2*k)
def pad(name,start,stop,level,pan=.5,attack=2.4,release=3.2,bright=5):
    i0=int(max(0,start)*SR); i1=min(n,int((stop+release)*SR)); x=t[i0:i1]
    shape=ramp(x,start,start+attack)*(1-ramp(x,stop,stop+release)); f=hz(name); s=np.zeros_like(x)
    for detune,phase in((-.0022,.3),(0,1.7),(.0026,4.1)):
        for k in range(1,bright+1):
            if f*k>6500: break
            s+=np.sin(2*np.pi*f*k*(1+detune)*x+phase*k+.6*np.sin(2*np.pi*.11*x+phase))/k**1.75
    s*=shape*level*(.9+.1*np.sin(2*np.pi*.17*x+f))
    left[i0:i1]+=s*np.sqrt(1-pan); right[i0:i1]+=s*np.sqrt(pan)
def bell(name,at,level,pan=.5):
    i0=int(at*SR); i1=min(n,i0+int(3.2*SR)); x=np.arange(i1-i0)/SR; f=hz(name)
    s=(np.sin(2*np.pi*f*x)*np.exp(-x*2.1)+.35*np.sin(2*np.pi*f*2.01*x)*np.exp(-x*3.6)+.10*np.sin(2*np.pi*f*5.4*x)*np.exp(-x*9))*np.minimum(1,x*180)*level
    left[i0:i1]+=s*np.sqrt(1-pan); right[i0:i1]+=s*np.sqrt(pan)
def boom(at,level):
    i0=int(at*SR); i1=min(n,i0+int(7*SR)); x=np.arange(i1-i0)/SR
    f=34+70*np.exp(-x*5); s=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-x*.75)
    noise=rng.standard_normal(len(x)); k=np.exp(-np.arange(400)/60.); k/=k.sum(); noise=np.convolve(noise,k)[:len(x)]*7
    s+=noise*np.exp(-x*1.25)*.55; s*=np.minimum(1,x*300)*level
    left[i0:i1]+=s; right[i0:i1]+=s
def wind(a,b,level):
    i0=int(a*SR); i1=int(b*SR); x=np.arange(i1-i0)/(i1-i0)
    noise=np.convolve(rng.standard_normal(len(x)),np.exp(-np.arange(200)/18.)/18.)[:len(x)]
    s=noise*x**3*level; left[i0:i1]+=s; right[i0:i1]+=np.roll(s,331)
def chord(names,a,b,level,bright=5,attack=2.4):
    for i,name in enumerate(names): pad(name,a,b,level/(1+.12*i),.25+.5*((i*2)%5)/4,attack,3.2,bright)
# Atome : une note tenue et quelques éclats.
chord(['D2','A3'],0.3,7.8,.16,3,3.)
for at,name in((1.6,'A5'),(3.1,'E5'),(4.4,'F#5'),(5.9,'D6'),(7.1,'A5')): bell(name,at,.10,.3+.1*(at%4))
wind(6.4,9.0,.5)
# Big Bang
boom(9.0,.95); chord(['D2','A2','D3','F#3','A3','E4'],9.4,19.,.17,6,1.6)
# Premières étoiles
chord(['B1','F#2','B2','D3','F#3'],20.,26.,.16,5); boom(25.9,.30)
chord(['G1','D2','G2','B2','D3','A3'],26.,32.2,.18,6)
# Supernova : tension, puis éclat à 4,6 s.
chord(['E2','B2','E3','G3'],33.,37.2,.15,4); wind(35.,37.6,.8); boom(37.6,1.05)
chord(['C2','G2','C3','E3','G3','B3'],38.,45.2,.18,6,1.2)
# Des mondes
chord(['A1','E2','A2','C#3','E3','B3'],46.,53.5,.16,5); chord(['F#1','C#2','F#2','A2','C#3','E3'],53.5,60.2,.17,5)
# Galaxie
chord(['D2','A2','D3','F#3','A3','C#4','E4'],61.,67.5,.17,6); chord(['B1','F#2','B2','D3','F#3','A3','E4'],67.5,73.6,.18,6)
# Toile cosmique : montée finale, puis longue résolution.
chord(['G1','D2','G2','B2','D3','A3'],74.,79.2,.19,6); chord(['A1','E2','A2','D3','E3','B3'],79.2,84.,.20,7)
boom(84.,.55); chord(['D1','D2','A2','D3','F#3','A3','D4','F#4'],84.,104.,.20,7,1.4)
# Arpège : discret au début, plein à la fin.
scale={20:['B4','D5','F#5','A5'],26:['G4','B4','D5','A5'],38.4:['C5','E5','G5','B5'],46:['A4','C#5','E5','B5'],53.5:['F#4','A4','C#5','E5'],61:['D5','F#5','A5','C#6'],67.5:['B4','D5','F#5','E6'],74:['G4','B4','D5','A5'],79.2:['A4','D5','E5','B5'],84:['D5','F#5','A5','D6']}
marks=sorted(scale); ends=marks[1:]+[104]
for a,b in zip(marks,ends):
    if a==26: b=32
    step=1.3 if a<40 else .65 if a<61 else .433; k=0; at=a+.6
    while at<b-.2:
        bell(scale[a][(k*3+k//4)%4],at,.045+.02*(a>=61),.2+.6*((k*7)%10)/10); at+=step; k+=1
# Réverbération : bruit décroissant, différent pour chaque oreille.
def reverb(dry):
    m=int(3.4*SR); x=np.arange(m)/SR; tail=rng.standard_normal(m)*np.exp(-x*1.7)*np.minimum(1,x*40)
    tail=np.convolve(tail,np.ones(5)/5)[:m]; size=1<<int(np.ceil(np.log2(n+m)))
    wet=np.fft.irfft(np.fft.rfft(dry,size)*np.fft.rfft(tail,size),size)[:n]; return wet/np.abs(wet).max()*np.abs(dry).max()
mix=np.stack([left+.42*reverb(left),right+.42*reverb(right)],1)
mix*=(1-ramp(t,104.,LENGTH-.3))[:,None]
mix=np.tanh(mix/np.abs(mix).max()*1.9); mix*=.86/np.abs(mix).max()
with wave.open(sys.argv[1],'wb') as out:
    out.setnchannels(2); out.setsampwidth(2); out.setframerate(SR); out.writeframes((mix*32767).astype('<i2').tobytes())
for a,b in zip(START,START[1:]+[LENGTH]):
    part=mix[int(a*SR):int(b*SR)]; print("%5.1f–%5.1f s  niveau %.3f  crête %.3f"%(a,b,np.sqrt((part**2).mean()),np.abs(part).max()))
