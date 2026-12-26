import json, urllib.request, re, sys, random, concurrent.futures as cf
UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
B = 'https://www.f2mx.top'
path = sys.argv[1]
html = urllib.request.urlopen(urllib.request.Request(B + path, headers={'User-Agent': UA}), timeout=40).read().decode()
box = json.loads(re.search(r'<script[^>]*type=["\']application/json["\'][^>]*>(.*?)</script>', html, re.S).group(1))
labels = re.findall(r'<button[^>]*class="[^"]*fdl-season[^"]*"[^>]*>(.*?)</button>', html, re.S)
print('season buttons:', [re.sub(r'<[^>]+>', ' ', l).strip() for l in labels])
print('season button raw:', re.findall(r'<button[^>]*fdl-season[^>]*>', html)[:2])

def fresh(u): return u + '?v=' + str(random.randint(10**11, 10**12 - 1))
jobs = []
total = 0
for si, s in enumerate(box['seasons']):
    for t, groups in s['types'].items():
        for g in groups:
            total += len(g['eps'])
            for e in {id(g['eps'][0]): g['eps'][0], id(g['eps'][-1]): g['eps'][-1]}.values():
                jobs.append((si + 1, t, g['q'], g['spec'], e[0], fresh(box['base'][str(e[5])] + e[6]), e[3]))

def probe(j):
    req = urllib.request.Request(j[5], headers={'User-Agent': UA, 'Range': 'bytes=0-15'})
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            size = int(r.headers.get('Content-Range', '/0').split('/')[-1])
            return j, r.status, size
    except Exception as ex:
        return j, str(ex)[:60], 0

ok = 0
with cf.ThreadPoolExecutor(8) as ex:
    for j, st, size in ex.map(probe, jobs):
        good = st == 206 and abs(size / 1048576 - j[6]) / max(j[6], 1) < 0.15
        ok += good
        if not good: print('  FAIL', j[:5], st, size, j[6])
print(f'total episode files in box: {total}; probed {len(jobs)} (first+last of every season/type/quality); OK {ok}/{len(jobs)} (206 + size within 15% of declared MB)')
