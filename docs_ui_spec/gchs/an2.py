import json, itertools, collections
C=json.load(open('corpus/gchs_design_v2.json'))+json.load(open('corpus/gchs_design.json'))
def vols(g):
    v=set(g['pipettes'])
    if g['allowGrad']:
        k=1
        while k*0.1<=g['gradMaxMl']+1e-9: v.add(round(k*0.1,1)); k+=1
    return sorted(v)
def steps(g,maxflask_rule):
    P=vols(g);F=sorted(g['flasks'])
    return [(a,f) for a in P for f in F if a<=f]
def chain_opts(g,Ft,tol,maxsteps=2):
    S=steps(g,None);res=[]
    for a,f in S:
        r=f/a
        if abs(r/Ft-1)<=tol/100: res.append(((a,f),))
    if maxsteps>=2:
        for s1 in S:
            for s2 in S:
                r=s1[1]/s1[0]*s2[1]/s2[0]
                if abs(r/Ft-1)<=tol/100: res.append((s1,s2))
    return res
def chain(sols,sid):
    ch=[];cur=sols[sid]
    while True:
        cs=[c for c in cur['components'] if c['src'] and c['src'].startswith('sol_')]
        if not cs: break
        c=cs[0]; ch.append((c['vol'],cur['finalVolume'])); cur=sols[c['src']]
    return tuple(ch[::-1]),cur
data=[]
for i,x in enumerate(C):
    r=x['response']['result'];g=x['request']['glassware'];sols=r['solutions']
    for sid,s in sols.items():
        if s['role']=='loq':
            ch,root=chain(sols,sid)
            if root['id']!='sol_mix_1' or len(ch)==0: continue
            t=s['targets'];k=list(t)[0]
            Ft=root['concentrations'][k]/t[k]
            data.append((i,g,Ft,s['tol'],ch,s))
print(len(data), collections.Counter(len(d[4]) for d in data))
# for each, how many alternatives
nalt=collections.Counter()
for i,g,Ft,tol,ch,s in data[:400]:
    # check reported chain is in options
    opts=chain_opts(g,Ft,tol,2)
    in_=tuple(ch) in [tuple(o) for o in opts]
    single=[o for o in opts if len(o)==1]
    nalt[(len(ch),bool(single),in_)]+=1
print(nalt)
print('-----')
k=0
for i,g,Ft,tol,ch,s in data:
    opts=chain_opts(g,Ft,tol,2)
    single=[o for o in opts if len(o)==1]
    if len(ch)==2 and single:
        print(i,'F=%.1f'%Ft,'chosen',ch,'singles',single,'pip',g['pipettes'],'grad',g['allowGrad'],g['gradMaxMl'],'max',g['maxFlaskMl'],'fl',g['flasks'])
        k+=1
        if k>14: break
