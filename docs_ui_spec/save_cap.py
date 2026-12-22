import json, sys, os
def load(path):
    d = json.load(open(path, encoding='utf8'))
    t = d[0]['text'] if isinstance(d, list) else d
    dec = json.JSONDecoder()
    while isinstance(t, str):
        t, _ = dec.raw_decode(t.lstrip())
    return t
recs = load(sys.argv[1]); out = sys.argv[2]
os.makedirs(out, exist_ok=True)
for i, r in enumerate(recs):
    name = r['u'].split('/v1/')[-1].replace('/', '_')
    fn = os.path.join(out, f"{sys.argv[3]}_{i}_{name}.json")
    rr = r.get('r'); 
    try: rr = json.loads(rr)
    except Exception: pass
    bb = r.get('b')
    try: bb = json.loads(bb)
    except Exception: pass
    json.dump({'u': r['u'], 'req': bb, 'res': rr}, open(fn, 'w'), indent=1); print(fn, len(json.dumps(rr)))
