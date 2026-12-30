"""Exact toy model for the night run. Never reads/writes a save."""
from itertools import product

from csv import writer
from pathlib import Path
paths = ['市+坊','市+楼','坊+楼']
def survive(hp, seq, prob, route, heal=32, bells=2):
    h0=[min(100,x+(heal if '市' in route else 0)) for x in hp]
    # State probability mass, absorbing on the first down.
    states={tuple(h0):1.}
    for attack in seq:
        if attack=='火' and '坊' in route: continue
        if attack!='火' and '楼' in route and bells:
            bells-=1
            continue
        targets=[0,1] if attack=='火' else [int(attack)]
        for i in targets:
            p=prob[i]
            new={}
            for h,w in states.items():
                for hit,odds in [(False,1-p),(True,p)]:
                    left=list(h)
                    if hit:left[i]-=18 if attack=='火' else 32
                    key=tuple(left)
                    if left[i]>0:new[key]=new.get(key,0)+w*odds
            states=new
    return sum(states.values())
patterns=['火0火1火0火1','01火01火01','火火0火火1火火','00火0火111']
def results(h,s,p,**kw):return [round(100*survive(h,s,p,r,**kw),5) for r in paths]
if __name__=='__main__':
    grid=list(product(product([25,50,75,100],repeat=2),patterns,product([.2,.4,.6],repeat=2)))
    for opts in [{},{'heal':20},{'heal':44},{'bells':1},{'bells':3}]:
        cnt=[0]*4
        for h,s,p in grid:
            v=results(h,s,p,**opts)
            cnt[v.index(max(v)) if v.count(max(v))==1 else 3]+=1
        print(opts,cnt)
    with Path(__file__).with_name('路线对照.csv').open('w',encoding='utf-8-sig',newline='') as f:
        out=writer(f)
        out.writerow(['甲血','乙血','攻击顺序','甲失误率','乙失误率']+[r+' 无倒地%' for r in paths]+[r+' 三响无倒地%' for r in paths])
        for h,s,p in grid:out.writerow([*h,s,*p,*results(h,s,p),*results(h,s,p,bells=3)])
    for s in patterns:
        for h in [(25,50),(50,50),(75,75),(100,100)]:
            print(h,s,results(h,s,(.4,.4)))
    assert results((100,100),'火01',(.5,.5))==[100]*3
    assert results((1,1),'火01',(1,1))==[100,100,100]

