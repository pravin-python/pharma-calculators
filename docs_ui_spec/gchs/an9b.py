import json,collections,itertools
C=json.load(open('corpus/gchs_design_v2.json'))+json.load(open('corpus/gchs_design.json'))
def vols(g):
    v=set(g['pipettes']);grad=set()
    if g['allowGrad']:
        k=1
        while k*0.1<=g['gradMaxMl']+1e-9: grad.add(round(k*0.1,1)); k+=1
    return v,grad
D=[]
for i,x in enumerate(C):
    q=x['request'];r=x['response']['result'];sm=q['sample'];g=q['glassware'];sols=r['solutions']
    mix=sols['sol_mix_1'];T={s['id']:s['limitPpm']*sm['sampleMg']/1000/sm['volumeMl'] for s in q['solvents']}
    t=mix['targets'];M=round(list(t.values())[0]/T[list(t)[0]])
    for s in sols.values():
        if s['group']=='lin' and s['level']:
            c=[c for c in s['components'] if c['src']]
            if len(c)==1 and c[0]['src']=='sol_mix_1':
                # level in % of limit: s['level']; solution final conc target  => factor
                Ft=M*100.0/s['level']
                D.append(dict(i=i,Ft=Ft,a=c[0]['vol'],f=s['finalVolume'],g=g,tol=s['tol'],V=sm['volumeMl'],mode=sm['mode'],lev=s['level'],reps=s['reps'],vm=q['std']['vialMl'],sv=sm['vialMl']))
print(len(D))
def cands(d):
    g=d['g'];v,grad=vols(g);P=sorted(v|grad);F=sorted(g['flasks']);out=[]
    for a in P:
        for f in F:
            if a<=f and abs(f/a/d['Ft']-1)<=d['tol']/100+1e-9: out.append((a,f))
    return out,v,grad
valid=[]
for d in D:
    cs,v,grad=cands(d)
    if (d['a'],d['f']) in cs: valid.append((d,cs,v,grad))
print('valid',len(valid))
def fe(c,d,v,grad):
    a,f=c
    return {'err':round(abs(f/a/d['Ft']-1),4),'f':f,'a':a,'grad':int(a not in v),'overMax':int(f>d['g']['maxFlaskMl']),'aSmall':int(a<1),'fSmall':int(f<10),'fV':abs(f-d['V']),'f<V':int(f<d['V']),'ratioA':a/f,'f>=V':int(f>=d['V']),'aGt5':int(a>5)}
F=[(d,cs,[fe(c,d,v,grad) for c in cs],cs.index((d['a'],d['f']))) for d,cs,v,grad in valid]
names=list(F[0][2][0].keys())
single=[(n,s) for n in names for s in (1,-1)]
def acc(order):
    tot=0.0
    for d,cs,fs,ak in F:
        keys=[tuple(s*f[n] for n,s in order) for f in fs];bk=min(keys);ties=[k for k in range(len(cs)) if keys[k]==bk]
        if ak in ties: tot+=1/len(ties)
    return round(tot,1)

sel=[('overMax',1),('grad',1),('fV',1),('err',1),('a',1),('a',-1),('f',1),('f',-1),('aGt5',1),('fSmall',1),('aSmall',1),('f<V',1),('f>=V',-1)]
best=[]
for k in (3,4):
    for comb in itertools.permutations(sel,k):
        if len({c[0] for c in comb})<k: continue
        best.append((acc(list(comb)),comb))
    best.sort(key=lambda t:-t[0]);print(k,best[:6],flush=True)
