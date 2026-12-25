import sys,bisect,subprocess,collections
b,f=sys.argv[1:3]; base=sys.argv[3] if len(sys.argv)>3 and sys.argv[3]!='-' else None; N=int(sys.argv[4]) if len(sys.argv)>4 else 30; nf=float(sys.argv[5]) if len(sys.argv)>5 else 0
syms=[]
for l in subprocess.run(['nm','-C','--defined-only',b],capture_output=True,text=True).stdout.splitlines():
    a,t,n=l.split(' ',2)
    if t in 'tTwW' and not n.startswith('$'): syms.append((int(a,16)&~1,n))
syms.sort(); ad=[s[0] for s in syms]; end=ad[-1]+4096
L=[('ld.so',0x40810000),('SDL2',0x40842000),('SDL2_image',0x40994000),('libm',0x409c2000),('pthread',0x40a43000),('dl',0x40a6c000),('rt',0x40a7f000),('libc',0x40a96000),('JIT/other',0x40bd0000)]
def lib(pc):
    n='low'
    for a,b in L:
        if pc>=b: n='['+a+']'
    return n
def load(f):
    d=collections.Counter()
    for l in open(f):
        v,pc,n,c=l.split(); d[int(v),int(pc,16),int(n)]+=int(c)
    return d
d=load(f)
if base: 
    for k,c in load(base).items(): d[k]-=c
F=collections.Counter(); V=collections.Counter(); J=collections.Counter()
for (v,pc,n),c in d.items():
    i=n*c; V[v]+=i
    nm=syms[bisect.bisect_right(ad,pc)-1][1] if ad[0]<=pc<end else lib(pc) 
    F[v,nm]+=i
sdl=sum(c for (v,n),c in F.items() if n=='[SDL2]'); tot=sum(V.values())-sdl;
print('SDL %.1fM (software picture, GPU on the device) not counted;'%(sdl/1e6),end=' ')
print('total %.1fM'%(tot/1e6),'per frame %.2fM'%(tot/1e6/nf) if nf else '',{v:round(c/1e6,1) for v,c in V.most_common(8)})
for (v,n),c in F.most_common(N): print('%5.1f%% %9.1fM v%d %s'%(100*c/tot,c/1e6,v,n[:90]))
