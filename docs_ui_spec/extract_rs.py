import json,sys,os
sys.path.insert(0,'..')
dec=json.JSONDecoder()
d=json.load(open(sys.argv[1],encoding='utf8'))
t=d[0]['text'] if isinstance(d,list) else d
while isinstance(t,str): t,_=dec.raw_decode(t.lstrip())
out=sys.argv[2]
for i,r in enumerate(t):
    n=r['u'].split('/v1/')[-1].replace('/','_')
    b=json.loads(r['b']) if r.get('b') else None
    rr=json.loads(r['r']) if r.get('r') else None
    json.dump({'url':r['u'],'request':b,'response':rr},open(f'{out}/{sys.argv[3]}_{n}.json','w'),indent=1)
    print(n,len(r.get('b') or ''),len(r.get('r') or ''))
