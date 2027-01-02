import glob, re, math, statistics as st, sys
BD = sys.argv[1] if len(sys.argv) > 1 else "/tmp/batch"
def ci(xs):
    if len(xs) < 2: return (st.mean(xs) if xs else 0, 0, 0)
    m = st.mean(xs); sd = st.stdev(xs); return (m, sd, 1.96*sd/math.sqrt(len(xs)))
def wilson(k, n):
    if n == 0: return (0,0,0)
    p = k/n; z = 1.96; d = 1 + z*z/n; c = (p + z*z/(2*n))/d; h = z*math.sqrt(p*(1-p)/n + z*z/(4*n*n))/d
    return (p, c-h, c+h)
for mode in ["rush", "forage"]:
    files = sorted(glob.glob(f"{BD}/{mode}_*.txt"))
    res = []; notes = []; errs = 0; maxtribe=[]; peakint=[]; births=[]; days_all=[]
    for f in files:
        txt = open(f).read()
        errs += len(re.findall(r"SCRIPT ERROR", txt))
        m = re.search(r"RESULT (WIN|LOSS) after (\d+) days, ([\d.]+) game minutes, tribe (\d+), hides (\d+), stuck days (\d+)", txt)
        if not m: continue
        days = re.findall(r"^\[run\] day (\d+)\s+(\d+)s\s+hides (\d+) \(total (\d+)\)\s+tribe (\d+)\s+avg int (\d+)", txt, re.M)
        tribes = [int(d[4]) for d in days]; ints=[int(d[5]) for d in days]
        res.append(dict(win=m.group(1)=="WIN", days=int(m.group(2)), mins=float(m.group(3)), tribe=int(m.group(4)), hides=int(m.group(5)), stuck=int(m.group(6)),
                        maxtribe=max(tribes) if tribes else 0, peakint=max(ints) if ints else 0, daylens=[int(d[1]) for d in days], hpd=[int(d[2]) for d in days]))
        notes += [l for l in txt.splitlines() if "note:" in l]
    n = len(res); wins = [r for r in res if r["win"]]
    print(f"== {mode}: {n} finished runs of {len(files)}; script errors {errs}")
    p, lo, hi = wilson(len(wins), n); print(f"win rate {len(wins)}/{n} = {p*100:.0f}% (95% CI {lo*100:.0f}-{hi*100:.0f}%)")
    for key, label in [("days","days to win"),("mins","game minutes to win"),("tribe","final tribe size"),("maxtribe","peak tribe size"),("peakint","peak avg Int")]:
        xs = [r[key] for r in wins]
        if xs:
            m, sd, h = ci(xs); print(f"  wins {label}: mean {m:.1f} +/- {h:.1f} (sd {sd:.1f}, range {min(xs)}-{max(xs)})")
    losses=[r for r in res if not r["win"]]
    if losses:
        xs=[r["hides"] for r in losses]; m,sd,h=ci(xs); print(f"  losses: hides reached mean {m:.1f} +/- {h:.1f}, days {ci([r['days'] for r in losses])[0]:.1f}")
    dl=[x for r in res for x in r["daylens"]]; hp=[x for r in res for x in r["hpd"]]
    if dl: print(f"  day length mean {st.mean(dl):.0f}s (range {min(dl)}-{max(dl)}), hides per day mean {st.mean(hp):.2f}, max {max(hp)}")
    births=[]; starts=[]
    for f in files:
        txt=open(f).read()
        tr=[int(x) for x in re.findall(r"^\[run\] day \d+\s+\d+s\s+hides \d+ \(total \d+\)\s+tribe (\d+)", txt, re.M)]
        births.append(sum(max(0,b-a) for a,b in zip(tr,tr[1:])))
    print(f"  births per run (seen as tribe growing day to day): mean {st.mean(births):.2f}, max {max(births)}, runs with any {sum(1 for b in births if b>0)}/{len(births)}")
    leaders=[l for f in files for l in open(f).read().splitlines() if "LEADER" in l]
    print(f"  leader deaths in the field: {len(leaders)} ({', '.join(sorted(set(l.split('LEADER ')[1] for l in leaders)))})")
    print(f"  stuck days total {sum(r['stuck'] for r in res)}")
    for nt in notes[:6]: print("  ", nt[:400])
