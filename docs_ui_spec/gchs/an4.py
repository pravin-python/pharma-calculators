import json,collections
C=json.load(open('corpus/gchs_design_v2.json'))+json.load(open('corpus/gchs_design.json'))
bad=collections.Counter(); ex=[]
for i,x in enumerate(C):
    q=x['request'];r=x['response']['result'];sm=q['sample'];g=q['glassware']
    mix=r['solutions'].get('sol_mix_1')
    if not mix: bad['nomix']+=1; continue
    V=sm['volumeMl']; 
    tgt={s['id']:s['limitPpm']*sm['sampleMg']/1000/V for s in q['solvents']}
    pur={s['id']:s['purityPct']/100 for s in q['solvents']}
    fv=mix['finalVolume']
    # predict flask: smallest flask s.t. all weights>=solvMin
    def wts(F): return {k:round(20*t*F/1000/pur[k],1) for k,t in tgt.items()}
    pred=None
    for F in sorted(g['flasks']):
        w=wts(F)
        if min(w.values())>=g['solvMin']-1e-9 and max(w.values())<=g['solvMax']+1e-9: pred=F;break
    act={c['weigh']:c['mg'] for c in mix['components']}
    ok = pred==fv and all(abs(act[k]-wts(fv)[k])<1e-9 for k in act)
    bad[('flaskOK',pred==fv)]+=1; bad[('wOK',ok)]+=1
    if not ok and len(ex)<6: ex.append((i,pred,fv,g['flasks'],g['solvMin'],g['solvMax'],act,wts(fv)))
print(bad)
for e in ex: print(e)
