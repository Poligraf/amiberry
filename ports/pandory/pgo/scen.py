#!/usr/bin/env python3
"""scen.py <scenario file> -> AMIBERRY_PGO_KEYS string.   Times are wall-clock seconds from the emulator's start (qemu runs ~0.3x real time).
Lines:  <sec> tap KEY [holdms]    <sec> hold KEY ms    <sec> shot    <sec> quit
        every <from> <to> <step> tap KEY [holdms]    (a loop)        every <from> <to> <step> shot
        seq <sec> <step> KEY KEY KEY ...             (taps one after another)
        # comment
KEY: up down left right fire(A) fire2(B) c d e f space enter esc 1 2 p y n tab, or a raw SDL scancode number."""
import sys
K={'up':82,'down':81,'left':80,'right':79,'fire':4,'fire2':5,'c':6,'d':7,'e':8,'f':9,'space':44,'enter':40,'esc':41,'1':30,'2':31,'3':32,'p':19,'y':28,'n':17,'tab':43,'ret':40}
def sc(k): return K[k] if k in K else int(k)
out=[]
def tap(t,k,h=1500): out.extend([f"{int(t*1000)}:{sc(k)}:d", f"{int(t*1000)+h}:{sc(k)}:u"])
for ln in open(sys.argv[1]):
    ln=ln.split('#')[0].split()
    if not ln: continue
    if ln[0]=='every':
        a,b,s=map(float,ln[1:4]); rest=ln[4:]; t=a
        while t<=b:
            if rest[0]=='shot': out.append(f"{int(t*1000)}:shot")
            else: tap(t,rest[1],int(rest[2]) if len(rest)>2 else 1500)
            t+=s
    elif ln[0]=='seq':
        t=float(ln[1]); s=float(ln[2])
        for k in ln[3:]: tap(t,k); t+=s
    else:
        t=float(ln[0]); a=ln[1]
        if a=='shot': out.append(f"{int(t*1000)}:shot")
        elif a=='quit': out.append(f"{int(t*1000)}:quit")
        elif a=='tap': tap(t,ln[2],int(ln[3]) if len(ln)>3 else 1500)
        elif a=='hold': tap(t,ln[2],int(ln[3]))
print(';'.join(out))
