import json,sys
def show(x):
    q=x['request'];r=x['response']['result']
    print('SAMPLE',q['sample'],'STD',{k:v for k,v in q['std'].items() if k!='weights'},'W',q['std']['weights'])
    print('SOLV',[(s['id'],s['name'],s['limitPpm'],s['purityPct'],s['loqPpm']) for s in q['solvents']])
    print('PARAMS',{k:v for k,v in q['params'].items()})
    print('GW',q['glassware'])
    print('NOTES',r['notes'],'WARN',r['warnings'])
    for k,v in r['rawStocks'].items(): print('RAW',k,v['code'],v['kind'],v['weights'],v['volumeMl'],v['makeTimes'],v['reps'])
    for k,s in r['solutions'].items():
        comps=[(c['src'] or c['weigh'] or c['matrix'], c['vol'] if c['vol'] is not None else c['mg']) for c in s['components']]
        print(s['code'],s['id'],s['group'],s['role'],s['name'][:48],'|fv',s['finalVolume'],'|',comps,'|reps',s['reps'],'mk',s['makeTimes'],'v',s['vials'],'tol',s['tol'],'ot' if s['overTol'] else '', s['level'],s['note'][:30])
if __name__=='__main__':
    f=sys.argv[1];i=int(sys.argv[2])
    show(json.load(open(f))[i])
