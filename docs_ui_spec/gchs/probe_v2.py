import sys, json, random, copy, time
sys.path.insert(0, 'E:/CHROMEXA_360/Project/labquants_capture')
from probe import call
import design_fuzz as F
R = random.Random(2026)
base = json.load(open('E:/CHROMEXA_360/Project/labquants_capture/gchs_req.json'))
out = 'E:/CHROMEXA_360/Project/labquants_capture/corpus/gchs_design_v2.json'
N = int(sys.argv[1])
res = []
sol_pool = base['solvents']
for i in range(N):
    F.R = R
    b = F.gchs_variant()
    # extra variation: tweak a few more params
    p = b['params']
    p['sstN'] = R.choice([1,2,3]); p['sstVials'] = R.choice([3,6]); p['specBlanks'] = R.choice([1,2,3])
    p['loqVials']=R.choice([3,6]); p['lodVials']=R.choice([2,3]); p['lodRatio']=R.choice([0.33,0.5,0.3])
    p['linReps']=R.choice([1,2]); p['accReps']=R.choice([2,3]); p['rangeN']=R.choice([3,6]); p['robConds']=R.choice([4,6,8]); p['robReps']=R.choice([1,2])
    b['std']['vialMl']=R.choice([2,5,10]); b['sample']['vialMl']=b['std']['vialMl']
    if R.random()<.3: b['sample']['placeboMg']=R.choice([250,500])
    if R.random()<.3:
        for s in b['solvents']:
            if R.random()<.5: s['loqPpm']=round(s['limitPpm']*R.choice([0.05,0.1,0.2]),2)
    r = call('/v1/gchs/design', b)
    res.append({'endpoint':'gchs_design_v2','request':b,'response':r})
    if i%20==19:
        json.dump(res, open(out,'w',encoding='utf8'), ensure_ascii=False)
        print(i+1, flush=True)
json.dump(res, open(out,'w',encoding='utf8'), ensure_ascii=False)
print('done', sum(1 for x in res if isinstance(x['response'],dict) and x['response'].get('ok')))
