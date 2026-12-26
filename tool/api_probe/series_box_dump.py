import json, urllib.request, re, sys, random
UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
B = 'https://www.f2mx.top'

def get(url):
    req = urllib.request.Request(url if url.startswith('http') else B + url, headers={'User-Agent': UA})
    with urllib.request.urlopen(req, timeout=40) as r:
        return r.read().decode('utf-8', 'replace')

def probe(url):
    req = urllib.request.Request(url, headers={'User-Agent': UA, 'Range': 'bytes=0-15', 'Referer': B + '/'})
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.status, r.headers.get('Content-Type'), r.headers.get('Content-Range'), r.read(16)[:8]
    except urllib.error.HTTPError as e:
        return e.code, None, None, None
    except Exception as e:
        return 'ERR', str(e)[:80], None, None

def extract_box(html):
    m = re.search(r'<script[^>]*type=["\']application/json["\'][^>]*>(.*?)</script>', html, re.S)
    return json.loads(m.group(1)) if m else None

path = sys.argv[1]
html = get(path)
box = extract_box(html)
if not box:
    print('NO BOX'); sys.exit(1)
base = box['base']
print('base', base, '| play', box['play'], '| login', box['login'], '| top keys', list(box.keys()))
probed = 0
for si, s in enumerate(box.get('seasons', [])):
    print(f'Season {si+1}: note={s.get("note")}')
    for t, groups in s['types'].items():
        for g in groups:
            eps = g['eps']
            nums = [(e[0], e[1]) for e in eps]
            print(f'   {t:4} {g["q"]:6} {g.get("spec","")!s:18} {len(eps):3} files  eps {nums[0]}..{nums[-1]}  extra-keys={[k for k in g if k not in ("q","spec","eps")]}  flags3={sorted({e[2] for e in eps})} servers={sorted({e[5] for e in eps})}')
            if probed < 3 and (si in (0, len(box["seasons"]) - 1)):
                e = eps[-1]
                url = base[str(e[5])] + e[6] + '?v=' + str(random.randint(10**11, 10**12 - 1))
                print('      probe', url[:140], '->', probe(url))
                probed += 1
# movie-style blob?
if 'seasons' not in box:
    print(json.dumps(box, ensure_ascii=False)[:3000])
