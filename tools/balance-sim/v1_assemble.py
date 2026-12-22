# v0.1 shop: chance that a player who wants a named set of fortunes has SEEN them all in time.
import random
C=[f"C{i:02d}" for i in range(1,13)];R=[f"R{i:02d}" for i in range(1,13)];A=[f"A{i:02d}" for i in range(1,7)]
def odds(d): return (.8,.2,0) if d<=3 else (.6,.35,.05) if d<=7 else (.45,.45,.1)
def rar(d):
    x=random.random();o=odds(d); return C if x<o[0] else R if x<o[0]+o[1] else A
def trial(want,last,budget):
    own=set(); seen_all=set()
    first=random.sample(C,3)
    pick=[f for f in first if f in want]; 
    if pick: own.add(pick[0])
    cash=5
    price={'C':4,'R':6,'A':8}
    for d in range(1,last+1):
        cash+=5
        direct=random.choice([f for f in rar(d) if f not in own])
        if direct in want and (budget is None or cash>=price[direct[0]]+1):
            own.add(direct); cash-=price[direct[0]]+1
        for _ in range(2):
            pool=rar(d); el=[f for f in pool if f not in own]
            if not any(w[0]==el[0][0] for w in want-own): continue
            p=price[el[0][0]]
            if budget is not None and cash<p: continue
            cash-=p
            two=random.sample(el,2); g=[f for f in two if f in want]
            if g: own.add(g[0])
        if want<=own: return True
    return False
random.seed(1)
N=60000
for name,w,last in [("Example C (R01 R02 C04 C08) by Day 9",{"R01","R02","C04","C08"},8),("Contrarian pair (A02 A06) by Day 12",{"A02","A06"},11),("Bad luck engine (C10 R03 A04) by Day 12",{"C10","R03","A04"},11),("Example C by Day 12",{"R01","R02","C04","C08"},11)]:
    a=sum(trial(w,last,None) for _ in range(N))/N; b=sum(trial(w,last,1) for _ in range(N))/N
    print(f"{name}: unlimited money {100*a:.1f}%   real budget, buying nothing else {100*b:.1f}%")
