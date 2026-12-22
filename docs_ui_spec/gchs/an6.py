import json,collections
C=json.load(open('corpus/gchs_design_v2.json'))+json.load(open('corpus/gchs_design.json'))
ORD=[20,25,50,100,200,250,1000,10]
cnt=collections.Counter();bad=[]
for i,x in enumerate(C):
    q=x['request'];r=x['response']['result'];sm=q['sample'];g=q['glassware']
    mix=r['solutions']['sol_mix_1']
    T={s['id']:s['limitPpm']*sm['sampleMg']/1000/sm['volumeMl'] for s in q['solvents']}
    pur={s['id']:s['purityPct']/100 for s in q['solvents']}
    pred=None
    for M in ORD:
        for F in sorted(g['flasks']):
            w={k:round(M*t*F/1000/pur[k],1) for k,t in T.items()}
            if min(w.values())>=g['solvMin']-1e-9 and max(w.values())<=g['solvMax']+1e-9: pred=(M,F);break
        if pred:break
    t=mix['targets'];Ma=round(list(t.values())[0]/T[list(t)[0]],3)
    enl=any('Mixed solvent stock (validation) flask enlarged' in n for n in r['notes'])
    ok=pred and pred[0]==Ma and (pred[1]==mix['finalVolume'] or enl)
    cnt[('M',pred and pred[0]==Ma)]+=1; cnt[('all',bool(ok),enl)]+=1
    if not ok and len(bad)<8: bad.append((i,pred,Ma,mix['finalVolume'],enl,g['flasks'],g['solvMin'],g['solvMax']))
print(cnt)
for b in bad: print(b)
