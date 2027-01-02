import glob, re, math, statistics as st, sys
def ci(xs):
    if len(xs) < 2: return (st.mean(xs) if xs else 0, 0)
    return (st.mean(xs), 1.96*st.stdev(xs)/math.sqrt(len(xs)))
def wil(k,n):
    if n==0: return (0,0,0)
    p=k/n; z=1.96; d=1+z*z/n; c=(p+z*z/(2*n))/d; h=z*math.sqrt(p*(1-p)/n+z*z/(4*n*n))/d; return (p,c-h,c+h)
DL = re.compile(r"^\[run\] day (\d+)\s+(\d+)s\s+hides (\d+) \(total (\d+)\)\s+born (\d+)\s+tribe (\d+)\s+avg int (\d+) str ([\d.]+) spd (\d+) lung (\d+) proc (\d+) hp (\d+)\s+club ([\d.]+)% spear ([\d.]+)%", re.M)
for p in sys.argv[1:]:
    for mode in ["forage","rush"]:
        fs=sorted(glob.glob(f"/tmp/bp{p}/{mode}_*.txt"))
        runs=[]
        for f in fs:
            t=open(f).read()
            m=re.search(r"RESULT (WIN|LOSS) after (\d+) days, ([\d.]+) game minutes, tribe (\d+), hides (\d+), stuck days (\d+), births (\d+)", t)
            if not m: continue
            days=[tuple(x) for x in DL.findall(t)]
            runs.append(dict(win=m.group(1)=="WIN", days=int(m.group(2)), mins=float(m.group(3)), tribe=int(m.group(4)), hides=int(m.group(5)), stuck=int(m.group(6)), births=int(m.group(7)),
                             tr=[int(d[5]) for d in days], ints=[int(d[6]) for d in days], club=[float(d[12]) for d in days], spear=[float(d[13]) for d in days],
                             last=days[-1] if days else None, err=len(re.findall("SCRIPT ERROR", t))))
        n=len(runs)
        if n==0: continue
        w=sum(r["win"] for r in runs); pw,lo,hi=wil(w,n)
        def f(key, sub=None):
            xs=[r[key] for r in (sub if sub is not None else runs)]
            m,h=ci(xs); return f"{m:.1f} ±{h:.1f} (range {min(xs)}-{max(xs)})"
        peak=[max(r["tr"]) for r in runs]; m_pk,h_pk=ci(peak)
        pint=[max(r["ints"]) for r in runs]; m_pi,h_pi=ci(pint)
        pclub=[max(r["club"]) for r in runs]; pspear=[max(r["spear"]) for r in runs]
        wins=[r for r in runs if r["win"]]
        print(f"== proc x{p} {mode}: {n} runs, errors {sum(r['err'] for r in runs)}, stuck days {sum(r['stuck'] for r in runs)}")
        print(f"  wins {w}/{n} ({pw*100:.0f}%, CI {lo*100:.0f}-{hi*100:.0f}%)" + (f"; days to win {f('days', wins)}" if wins else ""))
        print(f"  births per game {f('births')}; final tribe {f('tribe')}; peak tribe {m_pk:.1f} ±{h_pk:.1f} (max {max(peak)})")
        print(f"  peak avg Int {m_pi:.0f} ±{h_pi:.0f}; peak club {st.mean(pclub):.1f}% (max {max(pclub):.1f}%), peak spear {st.mean(pspear):.1f}% (max {max(pspear):.1f}%)")
        # tribe by day
        maxd=max(len(r["tr"]) for r in runs); curve=[]
        for d in range(min(maxd,16)):
            xs=[r["tr"][d] for r in runs if len(r["tr"])>d]
            if len(xs)>=max(5,n//3): curve.append(f"d{d+1}:{st.mean(xs):.1f}")
        print("  avg tribe by day:", " ".join(curve))
        fin=[r["last"] for r in wins if r["last"]]
        if fin:
            print("  avg stats on the winning day: int %.0f str %.1f speed %.0f lung %.0f hp %.0f proc %.0f" % tuple(st.mean(float(x[i]) for x in fin) for i in (6,7,8,9,11,10)))
