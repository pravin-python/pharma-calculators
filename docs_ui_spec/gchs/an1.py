import json
C=json.load(open('corpus/gchs_design_v2.json'))+json.load(open('corpus/gchs_design.json'))
def chain(sols,sid):
    ch=[];cur=sols[sid]
    while True:
        cs=[c for c in cur['components'] if c['src'] and c['src'].startswith('sol_')]
        if not cs: break
        c=cs[0]; ch.append((c['vol'],cur['finalVolume'])); cur=sols[c['src']]
    return ch[::-1],cur
n=0
for i,x in enumerate(C[:60]):
    r=x['response']['result'];g=x['request']['glassware']
    sols=r['solutions']
    for sid,s in sols.items():
        if s['role']=='loq':
            ch,root=chain(sols,sid)
            t=s['targets']; k=list(t)[0]
            F=root['concentrations'][k]/t[k] if root['concentrations'].get(k) else None
            print(i,'F=%.2f'%F if F else None,'tol',s['tol'],'chain',ch,'| pip',g['pipettes'],'fl',g['flasks'],'max',g['maxFlaskMl'],'grad',g['allowGrad'],g['gradMaxMl'],'| %',x['request']['params']['loqPct'],'ratio',s['finalVolume'], x['request']['sample']['mode'],x['request']['std']['vialMl'])
