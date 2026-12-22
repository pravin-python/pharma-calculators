import json,itertools
d=json.load(open('corpus/assay_design.json'))
SUMS=True
def cands(q,conc,cn,lv,tolpct=None,maxF=None):
    g=q['glassware']; tol=g['tolPct']/100 if tolpct is None else tolpct
    out=[]
    pip=[(v,False) for v in g['pipettes']]
    if g['allowGrad']:
        have=set(g['pipettes'])
        for t in range(1,int(round(g['gradMaxMl']*10))+1):
            v=t/10
            if v not in have: pip.append((v,True))
    tgt=cn*lv/100
    base=list(pip)
    if SUMS:
        for (a,ga),(b,gb) in itertools.combinations_with_replacement(base,2):
            if not ga and not gb: pip.append((round(a+b,4),'sum'))
    for F in g['flasks']:
        if F>g['maxFlaskMl']: continue
        for v,gr in pip:
            if v>=F: continue
            if gr=='sum': gr=False  # treat sum as volumetric
            if g.get('minPipetteMl') and v<g['minPipetteMl']: continue
            got=conc*v/F; err=abs(got-tgt)/tgt
            if err<=tol+1e-12: out.append((v,F,gr,err))
    return out
H={
 'near5':lambda c:(c[2],abs(c[0]-5),c[3]),
 'near5_noerr':lambda c:(c[2],abs(c[0]-5)),
 'minflask':lambda c:(c[2],c[1],c[3]),
 'maxvol':lambda c:(c[2],-c[0],c[3]),
 'err_first':lambda c:(round(c[3],6),c[2],abs(c[0]-5)),
 'near_mid':lambda c:(c[2],c[1]/c[0] if False else abs(c[0]-6),c[3]),
}
tot=0;ok={k:0 for k in H};bad=[]
for i,c in enumerate(d):
    q=c['request'];r=c['response']['result'];p=q['params']
    if not p['linOn'] or p['cuOn']: continue
    st=[s for s in r['solutions'] if s['id']=='raw_LS-1']
    if not st: continue
    st=st[0];ref=q['testRefActiveId'];conc=st['targets'][ref]
    dil=1
    for dd in q['testDilutions']: dil*=dd['aliquotMl']/dd['toVolumeMl']
    cn=q['testEquivMg']/q['testFlaskMl']*1000*dil
    lvls=sorted(p['linLevels'])
    sols=[s for s in r['solutions'] if s['role']=='lin']
    for lv,s in zip(lvls,sols):
        v=s['components'][0]['vol'];F=s['finalVolumeMl']
        cs=cands(q,conc,cn,lv)
        if not cs: continue
        tot+=1
        for k,f in H.items():
            b=min(cs,key=f)
            if (b[0],b[1])==(v,F): ok[k]+=1
            elif k=='near5' and len(bad)<15: bad.append((i,lv,(v,F),b[:2],sorted(cs,key=f)[:3]))
print(tot,ok)
for b in bad: print(b)
