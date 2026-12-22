import json,sys
sys.path.insert(0,'ui_spec/gchs')
exec(open('ui_spec/gchs/an2.py').read().split("data=[]")[0])
C=C
x=C[int(sys.argv[1])];g=x['request']['glassware']
F=float(sys.argv[2]);tol=10
S=steps(g,None)
res=[]
for s1 in S:
    for s2 in S:
        r=s1[1]/s1[0]*s2[1]/s2[0]
        e=abs(r/F-1)*100
        if e<=tol: res.append((round(e,3),s1,s2))
res.sort()
print(g)
print(len(res))
for r in res[:40]: print(r)
