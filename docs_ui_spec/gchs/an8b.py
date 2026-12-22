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
     'n':n,'err':abs(r/M-1),'sumFlaskInter':sum(f for a,f in inter),'maxFlaskInter':max([f for a,f in inter],default=0),
     'sumAl':sum(ald),'maxAl':max(ald),'minAl':min(ald),'ngrad':sum(1 for a in ald if a in grad and a not in v),
     'overMax':sum(1 for a,f in inter if f>g['maxFlaskMl']),'firstAl':ald[0],'firstFlask':c[0][1] if n>1 else 0,
     'sumFlask':sum(f for a,f in c),'maxRatioSkew':(max(f/a for a,f in c)/min(f/a for a,f in c)),
     'lastAl':ald[-1],'prod':r,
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
res=[]
single=[(n,s) for n in names for s in (1,-1)]
for o in single: res.append((acc([o]),[o]))
res.sort(key=lambda t:-t[0]);print(res[:10],flush=True)
res2=[]
for o1 in single:
    for o2 in single:
        if o1[0]==o2[0]: continue
        res2.append((acc([o1,o2]),[o1,o2]))
res2.sort(key=lambda t:-t[0]);print(res2[:10],flush=True)
print('--- overMax first',flush=True)
base=('overMax',1)
r2=[]
for o in single:
    if o[0]=='overMax': continue
    r2.append((acc([base,o]),[base,o]))
r2.sort(key=lambda t:-t[0]);print(r2[:10],flush=True)
r3=[]
for o1 in single:
    for o2 in single:
        if len({o1[0],o2[0],'overMax'})<3: continue
        r3.append((acc([base,o1,o2]),[base,o1,o2]))
r3.sort(key=lambda t:-t[0]);print(r3[:12],len(valid),flush=True)
print('=== failures of [n,lastAl]')
order=[('n',1),('lastAl',1)]
k=0
for d,cs,act,fs in valid:
    keys=[tuple(s*f[n] for n,s in order) for f in fs]
    bk=min(keys); ties=[x for x in range(len(cs)) if keys[x]==bk]
    ak=cs.index(act)
    if ak not in ties:
        print(d['i'],'V',d['V'],'M',d['M'],'act',act,'best(n=%d,lastAl=%s) options:'%(bk[0],bk[1]),[cs[t] for t in ties][:6],'| pip',d['g']['pipettes'],'grad',d['g']['allowGrad'],d['g']['gradMaxMl'],'fl',d['g']['flasks'],'max',d['g']['maxFlaskMl'],'tol',d['tol'])
        k+=1
        if k>14: break
