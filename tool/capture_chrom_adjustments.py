"""Captures a deterministic fuzz corpus for the LabQuants `pa_batch` chromatographic-adjustment functions.

POSTs {"calls":[{"f": name, "a": args}, ...]} to https://api.labquants.com/v1/calc/pa_batch (the batch endpoint the
Flutter web app used) and stores [{f, a, r}] in test_fixtures/chrom_adjustments.json (r = the server's result for
that call, or null). Needs the live API; run once from the project root:  python tool/capture_chrom_adjustments.py
"""
import json
import os
import random
import urllib.request

URL = 'https://api.labquants.com/v1/calc/pa_batch'
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'test_fixtures', 'chrom_adjustments.json')
rnd = random.Random(20261222)

SCALARS = [0, 0.1, 0.5, 1, 2, 3, 5, 7, 7.4, 10, 12.5, 14, 15, 20, 25, 30, 40, 50, 60, 80, 99.9, 100, 150, 250, 300, 1000, -1, -5, 13.9, 0.2]
VOLS = [0, 0.5, 1, 1.5, 2, 5, 10, 20, 50, 100, 0.001, -2, 3.7]


def pick(pool):
    return rnd.choice(pool)


def rnum(lo, hi, nd=2):
    return round(rnd.uniform(lo, hi), nd)


def mono_args():
    return {'mono': pick(SCALARS) if rnd.random() < 0.6 else rnum(-2, 120, rnd.choice([0, 1, 2, 3]))}


def comps(n):
    # a plausible monograph composition summing to 100 (sometimes not)
    cuts = sorted(rnd.sample(range(1, 100), n - 1))
    parts = [b - a for a, b in zip([0] + cuts, cuts + [100])]
    if rnd.random() < 0.15:
        parts[0] += rnd.choice([-3, 2, 7])
    return [float(p) for p in parts]


def f_ranges_for(mono):
    return {'min': mono * 0.7, 'max': mono * 1.3, 'unit': '%', 'ruleText': 'x', 'isCapped': False, 'note': None}


GEN = {}
for fn in ['calcPH', 'calcBufferSalt', 'calcIsoColumnTemp', 'calcGrdColumnTemp', 'calcRetentionTime', 'calcGCColumnLength',
           'calcGCFilmThickness', 'calcGCFlowRate', 'calcGCHoldTime', 'calcGCInjectorTemp', 'calcGCInternalDiameter',
           'calcGCOvenTemp', 'calcGCParticleSize', 'calcGCRampRate']:
    GEN[fn] = mono_args
GEN['calcIsoFlowRateRange'] = lambda: {'f2': pick(SCALARS) if rnd.random() < 0.6 else rnum(-1, 5, 3)}
GEN['calcIsoMobilePhaseComponent'] = lambda: {'mono': pick(SCALARS) if rnd.random() < 0.5 else rnum(0, 100, 1), 'ncomp': pick([0, 1, 2, 3, 4, 5, 7, 10, -1])}
GEN['calcTLCMinorComponent'] = GEN['calcIsoMobilePhaseComponent']
GEN['calcTLCApplicationVolume'] = lambda: {'mono': pick(VOLS) if rnd.random() < 0.6 else rnum(0, 30, 2), 'isFineParticle': rnd.random() < 0.5}
GEN['calcIsoColumnDimension'] = lambda: {
    'l1': pick([0, 50, 100, 150, 250, -5, 75.5]), 'l2': pick([0, 30, 50, 100, 150, 250, 300, 12.5]),
    'dp1': pick([0, 1.7, 3, 3.5, 5, 10, -1]), 'dp2': pick([0, 1.7, 2.6, 3, 5, 10]),
    'isTppToSpp': rnd.random() < 0.5, 'n1': pick([None, 0, 5000, 10000, 12345.6, -3]), 'n2': pick([None, 0, 4000, 9000, 15000, 20000])}
GEN['calcGrdColumnDimension'] = lambda: {
    'l1': pick([0, 50, 100, 150, 250, -5]), 'l2': pick([0, 30, 50, 100, 150, 250, 300]),
    'dp1': pick([0, 1.7, 3, 3.5, 5, 10]), 'dp2': pick([0, 1.7, 2.6, 3, 5, 10]),
    'isTppToSpp': rnd.random() < 0.5, 'ratio1': pick([None, 0, 5000, 10000, 12345.6]), 'ratio2': pick([None, 0, 4000, 9000, 15000, 20000])}
GEN['calcIsoScaledFlowRate'] = lambda: {
    'f1': pick([0, 0.5, 1, 1.5, 2, -1]), 'dc1': pick([0, 2.1, 3, 4.6, 4.0]), 'dc2': pick([0, 2.1, 3, 4.6, 2.0]),
    'dp1': pick([0, 1.7, 3, 5, 10]), 'dp2': pick([0, 1.7, 2.6, 3, 5])}
GEN['calcScaledInjectionVolume'] = lambda: {
    'vinj1': pick([0, 1, 5, 10, 20, -1]), 'l1': pick([0, 50, 100, 150, 250]), 'l2': pick([0, 30, 100, 150, 250]),
    'dc1': pick([0, 2.1, 3, 4.6]), 'dc2': pick([0, 2.1, 3, 4.6])}
GEN['calcScaledGradientTimes'] = lambda: {
    'originalTimes': [round(rnd.uniform(0, 40), 2) for _ in range(rnd.randint(0, 6))],
    'f1': pick([0, 0.5, 1, 1.5, 2]), 'f2': pick([0, 0.5, 1, 1.2, 2, 3]), 'l1': pick([0, 100, 150, 250]), 'l2': pick([0, 50, 100, 150]),
    'dc1': pick([0, 3, 4.6]), 'dc2': pick([0, 2.1, 3, 4.6])}
GEN['calcDwellAdjustment'] = lambda: {
    'scaledTimes': [round(rnd.uniform(0, 40), 2) for _ in range(rnd.randint(0, 6))],
    'd0': pick([0, 0.5, 1, 1.1, 2]), 'd': pick([0, 0.5, 1, 1.1, 1.0005, 2, 3.5]), 'flowRate': pick([0, 0.5, 1, 1.5, -1])}


def rebalance():
    n = rnd.randint(0, 5)
    c = comps(n) if n >= 1 and n <= 4 else ([] if n == 0 else comps(4) + [3.0])
    n = len(c)
    return c, rnd.choice([-1] + list(range(max(n, 1)))) if rnd.random() < 0.95 else n + 1


def reb_args():
    c, mi = rebalance()
    base = c[mi] if 0 <= mi < len(c) else 5.0
    return {'monographComps': c, 'minorIndex': mi, 'proposedMinorVal': round(base + rnd.choice([-15, -10, -5, -2, 0, 1.5, 4, 10, 12, 30]), 2),
            'offsetIndex': pick([-1, 0, 1, 2])}


def allr_args():
    c, mi = rebalance()
    mono = c[mi] if 0 <= mi < len(c) else 5.0
    return {'monographComps': c, 'minorIndex': mi, 'minorRange': f_ranges_for(mono)}


GEN['calcMultiComponentRebalance'] = reb_args
GEN['calcAllComponentsAllowableRanges'] = allr_args

N = 90
calls = []
for fn, g in GEN.items():
    seen = set()
    for _ in range(N * 3):
        a = g()
        k = json.dumps(a, sort_keys=True)
        if k in seen:
            continue
        seen.add(k)
        calls.append({'f': fn, 'a': a})
        if len(seen) >= N:
            break

out = []
B = 40
for i in range(0, len(calls), B):
    chunk = calls[i:i + B]
    req = urllib.request.Request(URL, data=json.dumps({'calls': chunk}).encode(), headers={'Content-Type': 'application/json'}, method='POST')
    with urllib.request.urlopen(req, timeout=60) as r:
        resp = json.loads(r.read())
    results = resp.get('result', {}).get('results')
    if not resp.get('ok') or results is None or len(results) != len(chunk):
        # fall back to one call at a time so a single bad call does not lose the batch
        for c in chunk:
            req = urllib.request.Request(URL, data=json.dumps({'calls': [c]}).encode(), headers={'Content-Type': 'application/json'}, method='POST')
            with urllib.request.urlopen(req, timeout=60) as r:
                one = json.loads(r.read())
            res = (one.get('result') or {}).get('results')
            out.append({'f': c['f'], 'a': c['a'], 'r': res[0] if res else None, 'raw': None if res else one})
        continue
    for c, res in zip(chunk, results):
        out.append({'f': c['f'], 'a': c['a'], 'r': res})

with open(OUT, 'w', encoding='utf8') as f:
    json.dump(out, f, ensure_ascii=False)
print(len(out), 'cases ->', os.path.abspath(OUT))
