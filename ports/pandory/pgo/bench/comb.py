import sys,subprocess,collections
sys.argv=[sys.argv[0]]+sys.argv[1:]
B,T,N=sys.argv[1],sys.argv[2],int(sys.argv[3]); games=sys.argv[4:]
src=open('top.py').read().split("d=load(f)")[0].replace("b,f=sys.argv[1:3]","b=B;f=''").replace("base=sys.argv[3] if len(sys.argv)>3 and sys.argv[3]!='-' else None;","").replace("N=int(sys.argv[4]) if len(sys.argv)>4 else 30; nf=float(sys.argv[5]) if len(sys.argv)>5 else 0","")
exec(src)
F=collections.defaultdict(lambda:[0]*len(games)); H=collections.Counter()
for gi,g in enumerate(games):
    d=load(f'b-{T}-{g}/p.m1')
    for k,c in load(f'b-{T}-{g}/p.m0').items(): d[k]-=c
    for (v,pc,n),c in d.items():
        nm=syms[bisect.bisect_right(ad,pc)-1][1] if ad[0]<=pc<end else lib(pc)
        if nm=='[SDL2]' or not c: continue
        F[(v if v==2 else 0,nm)][gi]+=n*c/1e6; H[pc,n,nm]+=n*c/1e6
print('%-8s'%'',*['%8s'%g[:8] for g in games],'  Minsn per 100 frames')
print('total   ',*['%8.0f'%sum(x[i] for x in F.values()) for i in range(len(games))])
for (v,n),x in sorted(F.items(),key=lambda t:-sum(t[1]))[:N]: print('%7.0f '%sum(x),*['%8.1f'%y for y in x],'T%d'%v,n[:70])
if '-h' in sys.argv: pass
open('hot.txt','w').write('\n'.join('%.1f %x %d %s'%(c,pc,n,nm) for (pc,n,nm),c in H.most_common(400)))
