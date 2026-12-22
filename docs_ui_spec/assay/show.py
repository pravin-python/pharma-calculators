import json,sys
d=json.load(open(sys.argv[1] if len(sys.argv)>3 else 'corpus/assay_design.json'))
i=int(sys.argv[-1]) if len(sys.argv)>1 else 0
c=d[i]; q=c['request']; r=c['response']['result']
p=q['params']
print('CASE',i,'lin',p['linSource'],'acc',p['accMode'],'cu',p['cuOn'],'corn',p['accPerStrengthCorners'],'pot',p['applyPotency'],'testEq',q['testEquivMg'],q['testFlaskMl'],q['testDilutions'],'std',q['stdWeights'],q['stdFlaskMl'],q['stdDilutions'])
print(' pot',[a['potencyPct'] for a in q['actives']],'gw',json.dumps(q['glassware']))
print(' linLv',p['linLevels'],'accLv',p['accLevels'],'accReps',p['accReps'])
for s in r['solutions']:
    comps=[]
    for c in s['components']:
        t=[]
        for k in ['src','vol','weighAnalyte','weighMg','matrix','strengthId','matrixMg','eqMg','units']:
            if c[k] is not None: t.append(f'{k}={c[k]}')
        comps.append(','.join(t))
    print(s['id'],s['code'],s['role'],'V',s['finalVolumeMl'],'x',s['reps'],'mk',s['makeTimes'],'T' if s['thenDilute'] else '-',json.dumps({k:round(v,4) for k,v in s['targets'].items()}),'|',' ; '.join(comps),'|',s['prepNote'][:50])
print('WARN',r['warnings']); print('NOTES',r['notes'])
print('MAT',json.dumps(r['materialRequirements']))
