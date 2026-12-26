# Filmara: Scraping → API Migration Plan

> **Audience:** implementation agents. Follow the phases in order. Each phase ends with a build/test gate.
> **Inputs:** `API_DOCS.md` (f2mx.top API docs, partly out of date, see §1), `CLAUDE.md` (architecture), live tests run on **2026‑12‑25**.
> **Probe scripts:** `tool/api_probe/*.py` (Python 3, stdlib only). Run them again before you start. The site changes often.

---

## 0. TL;DR for agents

| App feature | Today (scraping) | Target source | Verified live? |
|---|---|---|---|
| Search | HTML `/?s=` + `POST /quick-search` + **one HTML page fetch per hit** to get the poster | `POST /quick-search` (JSON) **only** | ✅ |
| Home sections | HTML `/` parsed with CSS selectors | `POST /quick-search` presets (JSON) | ✅ (see §3.3 filter caveats) |
| Home featured slider | HTML `#suggested-*` | quick-search preset (no featured API exists) | ✅ (substitute) |
| Detail metadata | HTML detail page + DOM | `GET /wp-json/wp/v2/{posts|series}/{id}?_embed` + quick-search hit | ✅ |
| Cast | HTML `.persons-list` | `GET /credits/{post_id}/` (small HTML fragment) | ✅ (fragment, not JSON) |
| **Series downloads (dub + soft-sub, all seasons and episodes)** | DOM `.download-season` (**old markup, no longer used**) | JSON blob in the series page: `<script type="application/json">` inside `.fdl` | ✅ **309/309 files for Breaking Bad; 50/50 sampled links return HTTP 206 with the declared size** |
| Movie downloads | DOM `.dubbled li` / `.hardsub li` (**broken: that markup is gone**) | `.fdl` SSR markup (`#fdl-p-dub`, `#fdl-p-sub`, `#fdl-p-more`) | ✅ (still HTML, but a small, stable plugin block) |
| Season/episode count | episodate.com (title matching) | computed from the series download JSON | ✅ → **remove episodate** |

> [!IMPORTANT]
> There is **no pure-JSON endpoint for download links**. `get_player_files` is auth-only, and `/wp/v2/*` has no download fields (`meta: []`).
> Series links come from a JSON document embedded in the page HTML. You extract it with one regex and `jsonDecode`, with no DOM walking.
> Movie links still need light parsing of the `.fdl` block. This is the only DOM parsing left after the migration.

---

## 1. Live test results (what was verified)

### 1.1 Search: `POST https://www.f2mx.top/quick-search` ✅
- The JSON body `{"q":"breaking bad","limit":20}` and the form body `q=...&sort=modified_at:desc` both work. Results are ranked by relevance.
- `{"q":"breaking bad","type":"series"}` → `[Breaking Bad (637, /series/breaking-bad/), The Bad Guys: Breaking In]`.
- A Persian query works too: `"بریکینگ بد"` → Breaking Bad.
- Hit fields: `_kind` (`post` | `term` = person), `type` (`"post"` = **movie**, `"series"` = series), `post_id` (int), `title` (may contain HTML entities such as `&#8217;` and `&#8211;`), `title_fa`, `url` (relative), `image` (relative; prefix `https://intocdn.top`, verified 200 image/jpeg), `rating` (num), `votes`, `year`, `imdb_id`, `is_dubbled`, `is_hardsub`, `release_date`/`modified_at` (unix seconds), `genres_ids`, `country_ids`, `category_ids`, `meta_data` (`"فیلم - 2011"` / `"سریال - 2008"`), `_formatted` (ignore it).
- No `q` and `sort: modified_at:desc` → the latest updated items (home feed).
- `limit` works up to at least 100.

> [!WARNING]
> Filter quirks seen live. They **contradict API_DOCS.md**:
> - `type:"series"` filters correctly.
> - `type:"movie"` returns **0** results (with and without other filters). `type:"post"`, `"anime"`, `"animation"` and `genres:[...]` are **ignored** (mixed results come back).
> - `dubbled:1` works (with no type, or with `type:"all"`/`"series"`).
> - `sort:"rating:desc"` combined with `min_year` works.
> - For movies, query without `type` and keep `hit.type == "post"` on the client.
> - For anime, genre and country sections, filter client-side on `category_ids`, `genres_ids` and `country_ids`, or use WP REST `?categories=` (see §3.3).

### 1.2 Detail metadata: WP REST ✅
- `GET /wp-json/wp/v2/series/637` → `id, slug, link, title.rendered` (a long SEO title such as "دانلود سریال … Breaking Bad …", **not display-ready**), `excerpt.rendered` (**the synopsis**, as HTML), `featured_media`, `class_list` (`genres-crime`, `actors-aaron-paul`, `directors-…`, `country-…`), `categories`, `meta: []`.
- `?_embed=wp:featuredmedia` → `_embedded['wp:featuredmedia'][0].source_url` (full poster) and `media_details.sizes`.
- Movies use `GET /wp-json/wp/v2/posts/{id}` with the same schema.
- Slug → id lookup: `GET /wp-json/wp/v2/series?slug=breaking-bad&_fields=id,link` → `[{"id":637,…}]`.
- There is **no** `genres` REST route (404). Genre names exist only as English slugs in `class_list`. Persian genre names are only in the page HTML.

### 1.3 Cast: `GET /credits/{post_id}/` ✅
- 200, ~110 KB HTML fragment. It has `<section data-group="star|actor|director|writer|producer|composer|cinematographer|editor|creator">` groups with person cards. It is smaller and more stable than the full page, but it is still HTML.

### 1.4 Series download JSON ✅ (this is the key part)
Fetch `GET {series.url}` (for example `/series/breaking-bad/`). The page contains exactly **one** `<script type="application/json">`, inside `div.fdl`. The real shape is **different from API_DOCS.md §7.2**:

```jsonc
{
  "base":  { "9": "https://bnrhd3fvb374s4bkwzxm54xf.abrtech.top/pnot/", "4": "https://…abrtech.top/yA3f/" }, // MAP keyed by server id (string), not a list
  "play":  "https://www.f2mx.top/series/breaking-bad/?id=637",   // contains the post id
  "login": true,
  "seasons": [                                   // index 0 = first season button ("فصل ۱"); see 1.4.2
    {
      "types": {                                 // keys present: any of "dub", "sub", "none"
        "dub": [ { "q": "1080p", "spec": "BluRay x264", "eps": [ EP, EP, … ] }, … ],
        "sub": [ { "q": "1080p", "spec": "x264",        "eps": [ … ] }, … ]
      },
      "note": { "dub": ["به اتمام رسیده", ""], "sub": ["به اتمام رسیده", ""] } // [status, extra text]; key "aud" exists when q == "صوت"
    }
  ]
}
```

**EP tuple:** `[from, to, label, sizeMB, minutes, serverId, path, fileId]`, as documented in `box.v-0a76b4ab.js`:

| idx | meaning | notes |
|---|---|---|
| 0,1 | episode range | `to > from` means a multi-episode pack |
| 2 | label | `0` = normal episode; a non-empty string = special file (name it with the label). Display name: `label` or `"قسمت {from}"` (+ `" و {to}"` for a range) |
| 3 | size in MB | |
| 4 | minutes | runtime source for series |
| 5 | server id | key into `base` (convert to string) |
| 6 | relative path | |
| 7 | file id | online player `play?playit=f{fileId}`, **auth-only, do not use** |

**Download URL:** `base[str(ep[5])] + ep[6] + "?v=" + <12-digit random, first digit 1-9>`.
**KMPlayer URL:** the same URL (the site uses the same link for `data-km`).

**Coverage tested:**

| Series | Seasons | dub | soft-sub | Files | Probe |
|---|---|---|---|---|---|
| Breaking Bad (637) | 5 | 1080p, 720p every season | 1080p, 720p, 480p every season | 309 | 50/50 links: HTTP 206, MKV magic bytes, size within 15% of `sizeMB` |
| The Boys (58471) | 5 | 1080/720/480 | up to 4K + x265 10-bit variants (S5) | 264 | 68/68 OK; two servers (`4`, `9`) mixed across seasons |
| One Piece anime (80529) | 2 | 529 eps | 1155 + 25 (airing) | 1709 | sampled OK; **season 2 starts at ep 1156**; `.mp4` files appear too |

#### 1.4.1 Edge cases you must handle
- Groups can have **gaps**. Breaking Bad S2 dub 720p has 12 files and starts at E02. Do not assume `eps.length` equals the episode count.
- The **same quality can appear twice with different `spec`** (The Boys S5 sub `4K WEB-DL x264` + `4K … x265 10bit Dolby Vision HDR10+`). The quality key is `q + " " + spec`.
- A season may have only some of the types (One Piece S2: `sub` only). The type `none` is a raw/no-subtitle release. `q == "صوت"` is a dub **audio-only** track.
- Episode numbers are absolute for some anime. Display `from` as given and do not renumber.

#### 1.4.2 Season labels
The JSON has no season number. Labels come from the `<button class="fdl-season" data-season="{index}">فصل ۱</button>` elements (Persian digits). Choose one:
1. (Recommended) Read these labels with one regex: `<button[^>]*class="fdl-season"[^>]*data-season="(\d+)"[^>]*>(.*?)</button>`, strip the tags, and convert Persian digits.
2. If none are found, fall back to `"فصل {index+1}"`.

### 1.5 Movie downloads (`.fdl` SSR markup) ✅
Movie pages have **no** JSON blob. The links are server-rendered:
```
div.fdl
  button.fdl-tab[data-type=dub|sub|more]      // more = "صوت دوبله" (dub audio track only)
  p.fdl-info  → "مدت <b>۱۲۲ دقیقه</b>، بدون حذفیات"   // runtime
  div.fdl-list#fdl-p-{dub|sub|more}
    section.fdl-q
      h3.fdl-qname span           → "1080p"
      div.fdl-row
        div.fdl-spec span         → "BluRay · x264"
        div.fdl-sub               → "صدا: فارسی، انگلیسی 5.1"
        div.fdl-size              → "۲٫۶ گیگابایت"
        a.fdl-main[href]          → direct link (already has ?v=)
        button[data-km]           → KMPlayer link (same URL)
```

### 1.6 Confirmed broken today
In the live HTML: `class="dubbled"` = 0 hits and `handleDownloadClick` = 0 hits. **The current `_fetchMovieDownloadLinks` and the `kmLink` extraction return nothing.** Series detection by `.download-season` is unreliable: the string appears 7 times on *movie* pages too. This migration fixes a real bug, not only a refactor.

---

## 2. Target architecture

```
lib/core/
  constants/app_constants.dart      baseUrl, cdnUrl = 'https://intocdn.top', quickSearchPath, wpJsonPath
  network/f2m_client.dart           NEW: one Dio instance (UA, timeouts, error → AppException mapping moved from ScraperService)
  services/
    f2m_api_service.dart            NEW: quickSearch(), getPost(id), getSeries(id), findSeriesIdBySlug(), getCredits(id)
    download_box_parser.dart        NEW: pure functions: parseSeriesBox(html) and parseMovieBox(html) → List<DownloadLink>
    cache_service.dart              keep; key by "type:postId" instead of the URL
  (DELETE) scraper_service.dart, api_service.dart (episodate)
lib/data/models/
  api/quick_search_hit.dart         NEW DTO (fromJson, tolerant number/string parsing)
  api/series_box.dart               NEW DTO: SeriesBox, SeasonBox, QualityGroup, EpisodeFile
  media/media.dart                  + postId (int?), imdbId, votes, titleFa
  media/download_link.dart          + spec, sizeMb, minutes, episodeTo, label, seasonIndex; type values: 'dubbed' | 'subtitle' | 'none' | 'audio'
  media/series_detail.dart          seasons/episodes computed from the box; status from note
```

Rules:
- **No `package:html` DOM parsing** outside `download_box_parser.dart` (movie box + credits). Everything else is JSON.
- All parsers are **pure** (string in, model out) and unit-tested with fixtures stored in `test/fixtures/`.
- Keep the presenter/provider/repository layers and their public method names, so the UI changes stay small.

---

## 3. Phased implementation

### Phase 0: Prep (≈0.5h)
1. Branch: `refactor/api-migration` from `develop` (create `develop` from `main` if needed, per PLAN.md).
2. Run `python tool/api_probe/search_probe.py "breaking bad"` and `python tool/api_probe/series_download_probe.py /series/breaking-bad/`. **If either fails, stop and report.**
3. Save fixtures into `test/fixtures/`: `quick_search_breaking_bad.json`, `series_637_rest.json`, `post_4492_rest.json`, `series_breaking_bad.html` (or only its `.fdl` block, to keep it small), `series_the_boys.fdl.html`, `movie_4492.fdl.html`, `credits_637.html`. `tool/api_probe/sample_series_box_breaking_bad.json` is already there.

**Gate:** fixtures are committed.

### Phase 1: Networking layer (≈1h)
1. Create `F2mClient` with the Dio config from `ScraperService` (UA header, 15s timeouts) and move the DioException → `AppException` mapping into one private `_guard()` helper. Remove the outer `catch (e)` that currently wraps `AppException` back into `unknown`; rethrow `AppException` as is.
2. Methods: `getText(path)`, `getJson(path, {query})`, `postJson(path, body)`. Default headers for quick-search: `Content-Type: application/json; charset=utf-8`, `X-Requested-With: XMLHttpRequest`, `Origin`/`Referer: https://www.f2mx.top/`.
3. Add `AppConstants.cdnUrl` and the helper `String resolveImage(String? p)` (keep absolute URLs as they are; prefix relative paths with the CDN).
4. Add `String decodeEntities(String)` in `utils.dart` (`&#8217; &#8211; &amp; &quot; &#038;` + numeric entities in general).

**Gate:** `flutter analyze` is clean, and unit tests for `resolveImage` and `decodeEntities` pass.

### Phase 2: Search (≈1.5h)
1. Add the `QuickSearchHit` DTO. Parse numbers defensively: the `_formatted` copy holds strings, the top level holds numbers. Ignore `_formatted`.
2. `F2mApiService.quickSearch({String? q, int limit = 20, String? type, String? sort, bool? dubbed, String? minYear, String? maxYear})`. Send only the non-null keys (`dubbled: 1`, not `true`).
3. Mapper `QuickSearchHit → Media`:
   - `title` = `decodeEntities(title)`; also store `titleFa`.
   - `posterUrl` = `resolveImage(image)`.
   - `url` = `baseUrl + url`, `postId` = `post_id`.
   - `type` = `hit.type == 'series' ? 'series' : 'movie'`.
   - `subtitle` = `is_hardsub`, `doubled` = `is_dubbled`.
   - `year`, `rating`: format `rating` to 1 decimal place.
   - Drop `_kind == 'term'` (people) for now; keep a TODO for the Actors page in PLAN.md.
4. Rewrite `MediaRepositoryImpl.searchMedia`: **one** quick-search call with `limit: 40`. Delete the HTML `/?s=` scrape and the per-hit page fetches (this also removes N+1 network calls).

**Gate:** the search screen shows posters, ratings and dub/sub badges for "breaking bad", "the boys" and "بریکینگ بد". The unit test with the fixture passes.

### Phase 3: Series download box (≈3h, highest priority)
1. DTOs in `series_box.dart`. `EpisodeFile.fromList(List l)` reads: `from=l[0]`, `to=l[1]`, `label = l[2] is String && l[2].isNotEmpty ? l[2] : null`, `sizeMb=l[3]`, `minutes=l[4]`, `server='${l[5]}'`, `path=l[6]`, `fileId=l[7]`. `base` is `Map<String,String>`. Tolerate the list form from the docs as well: if `base is List`, index by position.
2. `parseSeriesBox(String html) → SeriesBox?`:
   - Regex: `<script[^>]*type=["']application/json["'][^>]*>([\s\S]*?)</script>`, then `jsonDecode`, and accept the result only if it has `seasons`.
   - Season labels from §1.4.2.
3. `SeriesBox.toDownloadLinks()` produces a flat `List<DownloadLink>` for each season → type (`dub→'dubbed'`, `sub→'subtitle'`, `none→'none'`; if `q=='صوت'` → `'audio'`) → group → ep:
   - `season`: the label (for example `"فصل 1"`, Latin digits so the existing sort in `download_bottom_sheet.dart` keeps working), `seasonIndex`.
   - `quality`: `"${q} ${spec}".trim()`, so the duplicate-quality case stays distinct. Also store `spec` separately.
   - `episode`: `label ?? (to > from ? '$from-$to' : '$from')`.
   - `url = base[server] + path + '?v=' + rand12()`, `kmLink = url`, `sizeMb`, `minutes`.
4. Derived values on `SeriesDetail`:
   - `seasons` = `box.seasons.length`.
   - `episodes` = the number of distinct `(from,to)` with `label==null` across all types and seasons.
   - `status` = `note[sub|dub][0]` of the **last** season.
   - `time` = the median `minutes`.
5. **Delete `ApiService` (episodate)** and `AppConstants.baseApiUrl`.
6. Unit tests (fixture): Breaking Bad → 5 seasons; 309 links; S1 has dub qualities {1080p, 720p} and sub {1080p, 720p, 480p}; S2 dub 720p has 12 links starting at E02; every URL starts with `https://` and contains `?v=` plus 12 digits. The Boys S5 sub has two distinct `4K …` qualities. One Piece: the season 2 first episode = 1156.

**Gate:** the tests pass. Manual check: open Breaking Bad in the app, the bottom sheet lists 5 seasons, both dub and sub, every quality, and a download launches.

### Phase 4: Movie download box (≈1.5h)
1. `parseMovieBox(String html) → List<DownloadLink>` with `package:html`, scoped to `div.fdl` only:
   - For each `div.fdl-list[id^=fdl-p-]`: the type comes from the id suffix (`dub→dubbed`, `sub→subtitle`, `more→audio`).
   - For each `section.fdl-q`: `q = h3.fdl-qname`.
   - For each `div.fdl-row`: `spec = .fdl-spec` (replace `·` with a space), `url = a.fdl-main[href]` (decode `&#038;`), `kmLink = button[data-km]`, `sizeText = .fdl-size`.
2. Movie runtime: from `p.fdl-info b` (convert Persian digits).
3. Unit test with the `movie_4492.fdl.html` fixture (El Camino): it has `dub`, `sub` and `more` tabs, `1080p BluRay x264` links ending in `.mkv?v=…`, and 34 media URLs in total (count the distinct `a.fdl-main`).

**Gate:** the tests pass, and an El Camino download works from the app.

### Phase 5: Detail metadata (≈2h)
1. **Route change:** pass `postId` and `type` with the URL:
   `/detail?url=…&title=…&id=637&type=series`. Update every `context.push/go` call site: `movie_card.dart`, `home_screen.dart`, `search_screen.dart`. Keep `url` as the fallback.
2. `MediaRepositoryImpl.getMediaDetail({required String url, int? postId, String? type})` runs **in parallel** (`Future.wait`):
   - a. `GET /wp-json/wp/v2/{type=='series'?'series':'posts'}/{id}?_embed=wp:featuredmedia` → synopsis (`excerpt.rendered` without tags, entities decoded), poster (`source_url`), genres (`class_list` entries with the `genres-` prefix; prettify slug → Title Case), cast-role slugs.
   - b. `GET url` (the page HTML) → `parseSeriesBox` / `parseMovieBox`. **The page fetch is unavoidable for downloads.**
   - c. `GET /credits/{id}/` → `parseCredits()` → `List<Cast>` (name, role from `data-group`, image). If this fails, use an empty list. **Never fail the whole detail because of cast.**
   - d. Display data the REST API lacks (rating, year, votes, IMDb, dub/sub flags, clean title, `title_fa`): reuse the `Media` the user tapped (pass it via `GoRouter extra`, or look it up in a small in-memory `postId → Media` map filled by search and home). If it is missing, call `quickSearch(q: slugToTitle, limit: 5)` and match on `post_id`.
3. Missing ids: movie URLs contain the id (`/4492/slug/`, regex `^/(\d+)/`). For series URLs (`/series/{slug}/`), call `findSeriesIdBySlug`, or read `box.play`'s `?id=`.
4. Fields with **no API source**:
   - Release date (`اکران`) and country name: drop them from the UI, or show `year` and leave country empty.
   - `backdropUrl`: use the full-size featured image.
   - Document these decisions in the PR.
5. Type detection: use `hit.type` / the route `type`. Never infer the type from the DOM.

**Gate:** the detail screen renders for Breaking Bad, The Boys, One Piece (anime) and El Camino, with poster, synopsis, genres, cast and downloads.

### Phase 6: Home (≈2h)
Replace `parseFeatured` and `parseSections` with quick-search presets. Run them in parallel and cache them as today:

| Section title (keep the Persian titles from the live site) | Request | Client filter |
|---|---|---|
| فیلم‌های به روز شده | `{limit:60, sort:'modified_at:desc'}` | `type=='post'`, take 20 |
| سریال‌های به روز شده | `{limit:20, type:'series', sort:'modified_at:desc'}` | |
| برترین فیلم‌های {currentYear} | `{limit:60, sort:'rating:desc', min_year:'Y', max_year:'Y'}` | `type=='post'` |
| فیلم‌های دوبله فارسی | `{limit:60, dubbled:1, sort:'modified_at:desc'}` | `type=='post'` |
| سریال‌های دوبله | `{limit:20, type:'series', dubbled:1, sort:'modified_at:desc'}` | |
| Featured slider | `{limit:10, sort:'rating:desc', min_year:'{Y-1}'}` | |

- Korean, Turkish, Chinese and anime sections: **optional.** Resolve the category ids once via `GET /wp-json/wp/v2/categories?search=کره&_fields=id,name,slug`, then filter quick-search results on `category_ids`, or use `GET /wp-json/wp/v2/series?categories={id}&per_page=20&_embed=wp:featuredmedia` (that response lacks rating and dub flags). Ship without these sections if the results look poor.
- `HomeData`/`HomeSection` stay the same.

> [!CAUTION]
> Pre-existing cache bugs to fix in the same PR:
> - `HomeData.toJson` stores `featured` as `e.toString()`, which breaks the cache round-trip. Use `e.toJson()`.
> - `isHomeCacheValid` reads `'homepage_timestamp'`, but the writer stores `'home_timestamp'`, so the home cache is never valid.
> - Bump the cache schema: add a `cache_version` key and clear the boxes on mismatch. The old cached `DownloadLink`/`Media` JSON lacks the new fields.

**Gate:** the home screen loads in under 3s on a warm network, every section has posters, and pull-to-refresh (`getHomeNew`) works.

### Phase 7: Cleanup and docs (≈1h)
1. Delete `scraper_service.dart` and `api_service.dart`. Remove `beautiful_soup_dart` (unused) from `pubspec.yaml`. Keep `html` (used by the movie box and credits parsers only). Remove `http` if nothing uses it (`grep -r "package:http/"`).
2. `app_providers.dart`: register `F2mClient` → `F2mApiService` → `MediaRepositoryImpl(api:, cache:)`.
3. `DownloadLinkTile` / bottom sheet: show `sizeMb` (format MB/GB) and `spec`. Map the type labels: `dubbed→دوبله`, `subtitle→زیرنویس`, `none→بدون زیرنویس`, `audio→صوت دوبله`. The bottom sheet currently maps every non-`subtitle` type to `دوبله`; fix that ternary in 3 places.
4. Update `CLAUDE.md` (data flow, key files, "Known Constraints") and fix `API_DOCS.md` §7.2 with the real box schema (§1.4 here) and the §3 filter quirks.
5. Bump the version to `1.2.0+3` only if PLAN.md's Feature 1 has not shipped; otherwise use a patch bump.

**Gate:** `flutter analyze` clean, `flutter test` green, `flutter build apk --release` and `flutter build windows --release` succeed.

---

## 4. Testing checklist (final acceptance)

- [ ] Search: "breaking bad", "the boys", "one piece", "بریکینگ بد" all return posters, rating and badges, with no extra page fetch per result.
- [ ] Series: **every season** appears. Both **dub (دوبله) and soft-sub (زیرنویس)** appear where they exist. Every quality appears, including duplicate-quality variants. Every episode appears, including gaps and absolute numbering.
- [ ] Spot check: each season's first and last episode link returns HTTP 206 (`series_download_probe.py` does this for any slug).
- [ ] Movie: the dub, sub and audio-only tabs, the links and the KMPlayer intent all work.
- [ ] Detail works with **and** without `id` in the route (deep link with only a `url`).
- [ ] Offline or timeout: the existing Persian error UI appears. Cast failure does not block the screen.
- [ ] Cache: reopening a detail within the TTL makes no network calls. A schema bump clears stale entries.

## 5. Risks

| Risk | Mitigation |
|---|---|
| The site renames `.fdl` classes or changes the box JSON | All parsing is isolated in `download_box_parser.dart` with fixtures; rerun the probe scripts |
| quick-search `type` filters stay buggy | Client-side filtering is already planned |
| CDN hosts (`*.abrtech.top`) rotate | Never hard-code them; always read `base` from the box |
| Region blocking / VPN | Keep the current error message ("…فیلترشکن…") |
| Download box behind login (`login:true`) | `login` only gates **online playback**; the direct links worked unauthenticated in every test |
