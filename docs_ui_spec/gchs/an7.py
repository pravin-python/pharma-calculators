import json,collections,itertools,math
C=json.load(open('corpus/gchs_design_v2.json'))+json.load(open('corpus/gchs_design.json'))
def vols(g):
    v=set(g['pipettes'])
    if g['allowGrad']:
        k=1
        while k*0.1<=g['gradMaxMl']+1e-9: v.add(round(k*0.1,1)); k+=1
    return sorted(v)
DATA=[]
for i,x in enumerate(C):
    q=x['request'];r=x['response']['result'];sm=q['sample'];g=q['glassware'];sols=r['solutions']
    mix=sols['sol_mix_1'];T={s['id']:s['limitPpm']*sm['sampleMg']/1000/sm['volumeMl'] for s in q['solvents']}
    t=mix['targets'];M=round(list(t.values())[0]/T[list(t)[0]])
    sp=[s for s in sols.values() if s['group']=='spec' and s['role']=='spiked']
    if not sp: continue
    s=sp[0]
    comp=[c for c in s['components'] if c['src']]
    if not comp: continue
    c=comp[0]
    chain=[(c['vol'],s['finalVolume'])]
    cur=sols[c['src']]
    while cur['id']!='sol_mix_1':
        cc=cur['components'][0]; chain.append((cc['vol'],cur['finalVolume'])); cur=sols[cc['src']]
    chain=chain[::-1]
    DATA.append(dict(i=i,V=s['finalVolume'],M=M,chain=chain,g=g,tol=s['tol'],mode=sm['mode']))
print(len(DATA),collections.Counter(len(d['chain']) for d in DATA))
json.dump(DATA,open('ui_spec/gchs/spike_data.json','w'))
for d in DATA[:25]: print(d['i'],d['mode'],'V',d['V'],'M',d['M'],d['chain'],'pip',d['g']['pipettes'],'grad',d['g']['allowGrad'],d['g']['gradMaxMl'],'fl',d['g']['flasks'],'max',d['g']['maxFlaskMl'])
