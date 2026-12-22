"""Fresh probes of /v1/diss/design with a different seed -> corpus/diss_design_v2.json (run from labquants_capture)."""
import sys, json, random
sys.path.insert(0, '.')
import design_fuzz as df
from probe import call
df.R = random.Random(2026)
n = int(sys.argv[1]) if len(sys.argv) > 1 else 80
out = []
for i in range(n):
    b = df.diss_variant()
    out.append({'endpoint': 'diss_design', 'request': b, 'response': call('/v1/diss/design', b)})
json.dump(out, open('corpus/diss_design_v2.json', 'w', encoding='utf8'), indent=1, ensure_ascii=False)
print(len(out), sum(1 for x in out if isinstance(x['response'], dict) and x['response'].get('ok')))
