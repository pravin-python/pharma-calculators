import json,itertools,collections,math,sys
D=json.load(open('ui_spec/gchs/spike_data.json'))
def vols(g):
    v=set(g['pipettes']);grad=set()
    if g['allowGrad']:
        k=1
        while k*0.1<=g['gradMaxMl']+1e-9: grad.add(round(k*0.1,1)); k+=1
    return v,grad
def cands(d,maxint=2):
    g=d['g'];v,grad=vols(g);P=sorted(v|grad);F=sorted(g['flasks']);V=d['V'];M=d['M'];tol=d['tol']/100
    out=[]
    # direct
    for a in P:
        if abs(V/a/M-1)<=tol: out.append(((a,V),))
    for a1 in P:
        for f1 in F:
            if a1>f1: continue
            for a2 in P:
                r=f1/a1*V/a2
                if abs(r/M-1)<=tol: out.append(((a1,f1),(a2,V)))
    if maxint>=2:
        for a1 in P:
            for f1 in F:
                if a1>f1: continue
                for a2 in P:
                    for f2 in F:
                        if a2>f2: continue
                        for a3 in P:
                            r=f1/a1*f2/a2*V/a3
                            if abs(r/M-1)<=tol: out.append(((a1,f1),(a2,f2),(a3,V)))
    return out,v,grad
def feats(c,d,v,grad):
    g=d['g'];M=d['M']
    n=len(c);r=1
    for a,f in c: r*=f/a
    inter=c[:-1]
    ald=[a for a,f in c]
    return {
     'n':n,'err':round(abs(r/M-1),5),'sumFlaskInter':sum(f for a,f in inter),'maxFlaskInter':max([f for a,f in inter],default=0),
     'sumAl':sum(ald),'maxAl':max(ald),'minAl':min(ald),'ngrad':sum(1 for a in ald if a in grad and a not in v),
     'overMax':sum(1 for a,f in inter if f>g['maxFlaskMl']),'firstAl':ald[0],'firstFlask':c[0][1] if n>1 else 0,
     'sumFlask':sum(f for a,f in c),'maxRatioSkew':(max(f/a for a,f in c)/min(f/a for a,f in c)),
     'lastAl':ald[-1],'prod':r,'aLow1':sum(1 for a in ald if a<1),'aLow2':sum(1 for a in ald if a<2),'aLow05':sum(1 for a in ald if a<=0.5),
    }
rows=[]
for d in [x for x in D if len(x['chain'])<=2]:
    cs,v,grad=cands(d,1)
    act=tuple(map(tuple,d['chain']))
    if act not in cs: 
        rows.append(None); continue
    rows.append((d,cs,act,[feats(c,d,v,grad) for c in cs]))
print('chains found in cands',sum(1 for r in rows if r),'of',len(rows))
valid=[r for r in rows if r]
names=list(valid[0][3][0].keys())
import random
def acc(order,ret=False):
    ok=0;tot=0.0
    for d,cs,act,fs in valid:
        keys=[tuple(s*f[n] for n,s in order) for f in fs]
        bk=min(keys); ties=[k for k in range(len(cs)) if keys[k]==bk]
        ak=cs.index(act)
        if ak in ties:
            tot+=1.0/len(ties)
            if len(ties)==1: ok+=1
    return round(tot,1) if not ret else ok

sel=[(n,s_) for n in ['n','err','aLow1','aLow2','aLow05','sumFlask','maxFlaskInter','ngrad','overMax','sumAl','maxAl','minAl','firstFlask','lastAl'] for s_ in (1,-1)]
best=[]
for k in (2,3):
    best=[]
    for comb in itertools.permutations(sel,k):
        if len({c[0] for c in comb})<k: continue
        best.append((acc(list(comb)),comb))
    best.sort(key=lambda t:-t[0]);print(k,[ (round(b[0],1),b[1]) for b in best[:5]],len(valid),flush=True)
