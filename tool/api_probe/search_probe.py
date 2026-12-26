import json, urllib.request, urllib.parse, sys
UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
B = 'https://www.f2mx.top'

def post(body, ctype):
    req = urllib.request.Request(B + '/quick-search', data=body, method='POST', headers={
        'Content-Type': ctype, 'User-Agent': UA, 'X-Requested-With': 'XMLHttpRequest',
        'Origin': B, 'Referer': B + '/'})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read().decode())

def show(label, hits):
    print('==', label, len(hits))
    for h in hits[:8]:
        print('  ', h.get('_kind'), h.get('type'), h.get('post_id'), h.get('title'), '|', h.get('year'), h.get('url'), 'dub', h.get('is_dubbled'), 'sub', h.get('is_hardsub'))

q = sys.argv[1] if len(sys.argv) > 1 else 'breaking bad'
show('form', post(urllib.parse.urlencode({'q': q, 'sort': 'modified_at:desc'}).encode(), 'application/x-www-form-urlencoded; charset=UTF-8'))
show('json q only', post(json.dumps({'q': q}).encode(), 'application/json; charset=utf-8'))
show('json q+type series', post(json.dumps({'q': q, 'limit': 20, 'type': 'series', 'sort': None}).encode(), 'application/json; charset=utf-8'))
show('json q fa', post(json.dumps({'q': 'بریکینگ بد', 'limit': 20}).encode(), 'application/json; charset=utf-8'))
