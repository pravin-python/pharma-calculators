import json,collections,re
C=json.load(open('corpus/gchs_design_v2.json'))+json.load(open('corpus/gchs_design.json'))
cnt=collections.Counter();ex=[]
for i,x in enumerate(C):
    q=x['request'];r=x['response']['result'];sm=q['sample'];g=q['glassware']
    mix=r['solutions'].get('sol_mix_1')
    T={s['id']:s['limitPpm']*sm['sampleMg']/1000/sm['volumeMl'] for s in q['solvents']}
    t=mix['targets']
    M=[round(t[k]/T[k],3) for k in t]
    Mv=M[0]
    enl=any('Mixed solvent stock (validation) flask enlarged' in n for n in r['notes'])
    nsolv=len(mix['components']); 
    cnt[(Mv,enl,nsolv==len(q['solvents']))]+=1
    if Mv not in (20,) and len(ex)<5: ex.append((i,Mv,mix['finalVolume'],g['flasks'],g['solvMin'],g['solvMax'],r['notes'][:1],T))
print(cnt)
for e in ex: print(e)
print('----')
for i,x in enumerate(C):
    q=x['request'];r=x['response']['result'];sm=q['sample'];g=q['glassware']
    mix=r['solutions']['sol_mix_1'];T={s['id']:s['limitPpm']*sm['sampleMg']/1000/sm['volumeMl'] for s in q['solvents']}
    t=mix['targets'];Mv=round(list(t.values())[0]/T[list(t)[0]],3)
    if Mv in(10,25,100,200,250,1000):
        pur={s['id']:s['purityPct']/100 for s in q['solvents']}
        print(i,'M',Mv,'fv',mix['finalVolume'],'fl',g['flasks'],'min/max',g['solvMin'],g['solvMax'],'T',{k:round(v,3) for k,v in T.items()},'pip',g['pipettes'],'V',sm['volumeMl'],sm['mode'],'w',[c['mg'] for c in mix['components']])
