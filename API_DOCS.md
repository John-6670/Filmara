# f2mx.top (Film2Media) — Unofficial HTTP API Documentation

> **Base URL:** `https://www.f2mx.top` (`https://f2mx.top` redirects to `https://www.f2mx.top/`)
> **Documented via:** Live browser traffic and frontend bundle inspection (`script.f2m`, `box.js`, `credits.js`, and WordPress REST discovery index).

---

## Table of Contents

1. [Overview & Architecture](#1-overview--architecture)
2. [Authentication & Security](#2-authentication--security)
3. [Search & Filtering API (Meilisearch Proxy)](#3-search--filtering-api-meilisearch-proxy)
4. [Custom WordPress REST Endpoints](#4-custom-wordpress-rest-endpoints)
5. [WordPress AJAX Endpoints (`admin-ajax.php`)](#5-wordpress-ajax-endpoints-admin-ajaxphp)
6. [WordPress Core REST Endpoints (`/wp-json/wp/v2/`)](#6-wordpress-core-rest-endpoints-wp-jsonwpv2)
7. [SSR Fragments, Download Box & Auxiliary Endpoints](#7-ssr-fragments-download-box--auxiliary-endpoints)
8. [Pagination, Caching & Error Formats](#8-pagination-caching--error-formats)
9. [Caveats & Auth-Gated Areas](#9-caveats--auth-gated-areas)

---

## 1. Overview & Architecture

**Film2Media** (`f2mx.top`) is a Persian-language movie, TV series, and anime catalog offering direct CDN download links, online streaming (for authenticated users), cast/crew pages, user watchlists/tracking, and comments.

| Layer | Technology / Details |
|---|---|
| **Backend / CMS** | WordPress with custom theme `film2media` and custom plugins (`film2media-downloads`, `film2media-data`), Yoast SEO, LiteSpeed Cache |
| **Web Server** | `openresty/1.27.1.2` |
| **Caching** | Custom Redis page cache (`x-f2m-redis-cache`, `x-f2m-redis-ttl: 600`) + LiteSpeed Cache (`x-litespeed-cache`) |
| **Search Backend** | Meilisearch exposed via `POST /quick-search` |
| **Static Assets CDN** | `https://intocdn.top` (relative `image` paths from search results are prefixed with `https://intocdn.top`) |
| **WebSockets / GraphQL / OpenAPI** | None exposed (`/graphql` redirects to `/profile/`; `/swagger.json` returns `403`; REST discovery is via `GET /wp-json/`) |

### Base API Entry Points

- `https://www.f2mx.top/quick-search` — Search & filter JSON API
- `https://www.f2mx.top/wp-json/` — WordPress REST API + custom namespaces (`film2media/v1`, `f2m/v1`)
- `https://www.f2mx.top/wp-admin/admin-ajax.php` — WordPress AJAX actions
- `https://www.f2mx.top/credits/{post_id}/` — Cast & crew HTML fragment endpoint
- `https://www.f2mx.top/captcha.php` — Login/registration CAPTCHA image endpoint

---

## 2. Authentication & Security

### Session & REST Auth
- **Cookie-based WordPress sessions** (`credentials: 'same-origin'`) are used for authenticated frontend AJAX calls, online streaming, watchlists, and comments.
- **WordPress REST Auth:** Supports `X-WP-Nonce` (for cookie-authenticated REST calls) and Application Passwords (`https://www.f2mx.top/wp-admin/authorize-application.php`, advertised in `/wp-json/`).

### CORS & Common Headers
- **WP REST API (`/wp-json/*`):**
  - `Access-Control-Allow-Headers: Authorization, X-WP-Nonce, Content-Disposition, Content-MD5, Content-Type`
  - `Access-Control-Expose-Headers: X-WP-Total, X-WP-TotalPages, Link`
- **AJAX (`admin-ajax.php`):**
  - `Access-Control-Allow-Origin: https://www.f2mx.top`
  - `Access-Control-Allow-Credentials: true`
  - Expected request header: `X-Requested-With: XMLHttpRequest`
- **Quick Search (`/quick-search`):**
  - `Access-Control-Allow-Origin: https://www.f2mx.top`

### Auth Forms & CAPTCHA
All authentication pages live under `/profile/` and are protected by a 5-digit image CAPTCHA:

| Flow | Page URL | Form Fields (`POST`) |
|---|---|---|
| **Login** | `GET /profile/` | `username`, `password`, `challenge_captcha` (5 digits `[0-9۰-۹٠-٩]{5}`), `submit` |
| **Register** | `GET /profile/?action=register` | `signup_username`, `signup_phone`, `signup_email`, `signup_password`, `signup_password_confirm`, `challenge_captcha`, `submit` |
| **Forgot Password** | `GET /profile/?action=forgot` | `username`, `challenge_captcha`, `submit` |
| **CAPTCHA Image** | `GET /captcha.php?w=150&h=50&v={24_hex_hash}` | Returns `200 OK` CAPTCHA image |

---

## 3. Search & Filtering API (Meilisearch Proxy)

### `POST /quick-search`

Primary search and catalog filtering endpoint backed by Meilisearch. Used in two modes by the frontend.

#### Mode 1: Header Live Autocomplete (Form-Encoded)
Triggered after typing more than 1 character (300ms debounce).

- **Headers:** `Content-Type: application/x-www-form-urlencoded; charset=UTF-8`
- **Body:** `q={query}&sort=modified_at:desc`

```bash
curl -X POST "https://www.f2mx.top/quick-search" \
  -H "Content-Type: application/x-www-form-urlencoded; charset=UTF-8" \
  --data-urlencode "q=harry potter" \
  --data-urlencode "sort=modified_at:desc"
```

#### Mode 2: Full Search & Filter Hydration (JSON)
Triggered on `/?s=...` or filtered catalog views.

- **Headers:** `Content-Type: application/json; charset=utf-8`
- **Request Body Schema:**

| Field | Type | Required | Description |
|---|---|---|---|
| `q` | `string` | No | Search query text |
| `limit` | `integer` | No | Maximum number of hits to return (frontend default: `20`) |
| `type` | `string` | No | Content filter: `"series"` works reliably. **Live quirks (2026-12-25):** `"movie"` returns `0` results; `"post"`, `"anime"`, and `"animation"` are ignored (mixed results returned). Filter movies client-side on `hit.type == "post"`. |
| `sort` | `string \| null` | No | Sort order: `null`, `"release_date:desc"`, `"rating:desc"`, `"year:desc"`, `"modified_at:desc"` |
| `genres` | `string[]` | No | **Live quirk:** currently ignored by the endpoint; filter client-side on `genres_ids` |
| `country` | `string[]` | No | Country IDs or slugs |
| `dubbled` | `integer` | No | Set `1` to filter Persian-dubbed titles |
| `subtitle` | `integer` | No | Set `1` to filter subtitled titles |
| `min_year` | `string` | No | Minimum release year (e.g., `"1800"`) |
| `max_year` | `string` | No | Maximum release year (e.g., `"2026"`) |
| `rating` | `string` | No | Minimum IMDb rating threshold |

```bash
curl -X POST "https://www.f2mx.top/quick-search" \
  -H "Content-Type: application/json; charset=utf-8" \
  -d '{
    "q": "harry potter",
    "limit": 20,
    "type": "movie",
    "sort": "rating:desc",
    "min_year": "2000",
    "max_year": "2026"
  }'
```

#### Response (`200 OK`, `application/json`)
Returns a JSON array of hit objects. Each hit has `_kind: "post"` (movie/series) or `_kind: "term"` (actor/person).

```json
[
  {
    "_kind": "post",
    "id": "post_52205",
    "post_id": 52205,
    "type": "post",
    "title": "Harry Potter and the Deathly Hallows: Part 2",
    "title_fa": "هری پاتر و یادگاران مرگ - قسمت دوم",
    "url": "/52205/harry-potter-and-the-deathly-hallows-part-2-2011/",
    "image": "/wp-content/uploads/2025/05/c54HpQmuwXjHq2C9wmoACjxoom3-360x480.webp",
    "meta_data": "فیلم - 2011",
    "imdb_id": "tt1201607",
    "is_rating": true,
    "rating": 8.1,
    "votes": 1074878,
    "year": 2011,
    "release_date": 1309996800,
    "modified_at": 1748603495,
    "is_dubbled": true,
    "is_hardsub": true,
    "is_members_only": 0,
    "category_ids": [1],
    "country_ids": [74923, 74924],
    "genres_ids": [49199, 49182, 49170],
    "_formatted": {
      "title": "<em>Harry</em> Potter and the Deathly Hallows: Part 2"
    }
  }
]
```

**Notes:**
- Relative `image` paths are resolved against `https://intocdn.top` by the frontend (`toCDN()`).
- Person/actor hits (`_kind: "term"`) return `title`, `url`, and `image`.

---

## 4. Custom WordPress REST Endpoints

### 4.1 Record Online Playback Progress

`POST /wp-json/film2media/v1/watch`

Tracks a logged-in user's playback position in the online video player.

- **Auth:** Required (WordPress session cookie + `X-WP-Nonce`)
- **Parameters (all required integers):**

| Parameter | Type | Range | Description |
|---|---|---|---|
| `post` | `integer` | `0` .. `4294967295` | WordPress post ID |
| `edition` | `integer` | `0` .. `255` | Edition/version index |
| `season` | `integer` | `0` .. `65535` | Season number |
| `episode` | `integer` | `0` .. `65535` | Episode number |
| `position` | `integer` | `0` .. `86400` | Current playback position in seconds |
| `duration` | `integer` | `60` .. `86400` | Total media duration in seconds |

### 4.2 Get Online Player Media Files

`GET /wp-json/f2m/v1/get_player_files`

Retrieves playable stream URLs/sources for the online player.

- **Auth:** Required
- **Unauthenticated Response (`401 Unauthorized`):**
```json
{
  "code": "rest_forbidden",
  "message": "با عرض پوزش، شما اجازهٔ این کار را ندارید.",
  "data": {
    "status": 401
  }
}
```

---

## 5. WordPress AJAX Endpoints (`admin-ajax.php`)

**Endpoint:** `https://www.f2mx.top/wp-admin/admin-ajax.php`
**Headers:** `X-Requested-With: XMLHttpRequest` (and `Content-Type: application/x-www-form-urlencoded; charset=UTF-8` for `POST`).

| Action (`action` param) | Method | Auth | Parameters | Response / Behavior |
|---|---|---|---|---|
| `f2m_series_playtable` | `GET` | Public | `day={selected}` | Returns HTML markup for the weekly series release schedule carousel (`#series-table-play .splide`). |
| `notices_user_set_last_read` | `POST` | Required | *(none)* | Marks user notifications as read when `#notificationsList` expands. |
| `user_watchlist` | `POST` | Required | `post_id={id}` | JSON `{ "response": "added" \| ... }`. Toggles a title in the user's watchlist. |
| `user_tracking` | `POST` | Required | `post_id={id}` | JSON `{ "response": "added" \| ... }`. Toggles series update tracking notifications. |
| `user_fav_person` | `POST` | Required | `actor_slug={slug}` | JSON `{ "response": "added" \| ... }`. Toggles favorite actor/person from `/person/{slug}/`. |
| `post_comment_user_feedback` | `POST` | Public/Session | `reaction={like\|dislike}`, `target={id}`, `type={post\|comment}` | JSON `{ "status": bool, "fill": bool, "like": int\|string, "dislike": int\|string, "total": int\|string, "satisfaction": number }`. |
| `f2m_report_problem` | `POST` | Public/Session | `inputs={serialized_form}` | JSON `{ "status": bool, "response": "string" }`. Submits a broken-link report from `#reportModal`. |

> **Note:** Sending an unauthenticated or empty `POST` to `admin-ajax.php` returns `200 OK` with `Content-Length: 0`.

---

## 6. WordPress Core REST Endpoints (`/wp-json/wp/v2/`)

The REST API root (`GET /wp-json/`) exposes **211 routes** across namespaces: `oembed/1.0`, `film2media/v1`, `f2m/v1`, `wp/v2`, `yoast/v1`, `litespeed/v1`, `litespeed/v3`, `wp-site-health/v1`, `wp-block-editor/v1`, and `wp-abilities/v1`.

| Endpoint | Method | Auth | Description & Key Response Fields |
|---|---|---|---|
| `/wp-json/` | `GET` | Public | Full WordPress REST discovery index (~495 KB JSON). |
| `/wp-json/wp/v2/posts` | `GET` | Public | Movies & posts collection (`9,451+` items). Fields: `id`, `date`, `modified`, `slug`, `status`, `type` (`"post"`), `link`, `title.rendered`, `content.rendered`, `excerpt.rendered`, `author`, `featured_media`, `categories`, `tags`, `class_list` (includes `genres-*`, `country-*`, `language-*`, `film_collection-*`), `_links`. |
| `/wp-json/wp/v2/series` | `GET` | Public | Custom post type `series` (also supports `/wp-json/wp/v2/series/{id}`). Same core schema as `/posts` with `type: "series"` and `class_list` containing `genres-*`, `stars-*`, `actors-*`, `directors-*`, `country-*`, and `language-*`. |
| `/wp-json/wp/v2/search?search={term}` | `GET` | Public | Built-in WP search returning `[{ id, title, url, type, subtype ("post" \| "series"), _links }]`. |
| `/wp-json/wp/v2/categories` | `GET` | Public | Categories list: `{ id, count, description, link, name, slug, taxonomy, parent, meta, _links }`. |
| `/wp-json/wp/v2/comments?post={id}` | `GET` | Public | Approved comments for a post: `{ id, post, parent, author_name, date, date_gmt, content.rendered, link, status, type, _links }`. |
| `/wp-json/wp/v2/media?parent={id}` | `GET` | Public | Post media attachments (`id`, `type: "attachment"`, `slug`, `link`, `description.rendered`, etc.). |
| `/wp-json/wp/v2/types` | `GET` | Public | Registered post types (`post`, `series`, `page`, `attachment`, etc.). |
| `/wp-json/wp/v2/taxonomies` | `GET` | Public | Registered taxonomies (`category`, `post_tag`, `nav_menu`, `wp_pattern_category`). |
| `/wp-json/oembed/1.0/embed?url={post_url}` | `GET` | Public | Standard oEmbed metadata (`version`, `provider_name`, `provider_url`, `author_name`, `title`, etc.). |
| `/wp-json/wp/v2/users` | `GET` | **Blocked (`401`)** | Restricted: `{"code":"rest_forbidden","message":"Not allowed.","data":{"status":401}}`. |

### Example: Fetch Latest Series via WP REST API
```bash
curl "https://www.f2mx.top/wp-json/wp/v2/series?per_page=10&page=1"
```

---

## 7. SSR Fragments, Download Box & Auxiliary Endpoints

### 7.1 Cast & Crew HTML Fragment
- **Endpoint:** `GET /credits/{post_id}/`
- **Response:** `200 OK`, `text/html; charset=UTF-8` (Redis cached for 600s).
- **Details:** Loaded dynamically by `credits.js` via `fetch(url, { credentials: 'same-origin' })`. Contains role filter chips and `<section data-group="...">` person cards (`star`, `director`, `writer`, `producer`, `composer`, `cinematographer`, `editor`, `actor`).

### 7.2 Embedded Download Box JSON (Series Pages)
Series detail pages embed a `<script type="application/json">` payload inside `.fdl` (parsed by `box.v-0a76b4ab.js`). Verified live shape (2026-12-25):

```json
{
  "base": { "9": "https://cdn-host-9.example/pnot/", "4": "https://cdn-host-4.example/yA3f/" },
  "play": "https://www.f2mx.top/series/breaking-bad/?id=637",
  "login": true,
  "seasons": [
    {
      "types": {
        "dub": [
          { "q": "1080p", "spec": "BluRay x264", "eps": [[1, 1, 0, 1250, 58, 9, "Series/...", 12345]] }
        ],
        "sub": [
          { "q": "1080p", "spec": "x264", "eps": [[1, 1, 0, 980, 58, 9, "Series/...", 12346]] }
        ]
      },
      "note": { "dub": ["به اتمام رسیده", ""], "sub": ["به اتمام رسیده", ""] }
    }
  ]
}
```

- `base` is a map keyed by string server ID (clients should also tolerate a list form as fallback).
- `types` contains any subset of `"dub"`, `"sub"`, `"none"`. When `q == "صوت"`, the group is a dub audio-only track.
- **Episode Tuple Structure:** `[from, to, label, sizeMB, durationMinutes, serverId, relativePath, fileId]`
  - `label` is `0` for normal episodes, or a non-empty string for special files.
- **Direct Download URL Construction:** `base[str(serverId)] + relativePath + "?v=" + <12-digit random, first digit 1-9>`
- **Online Player URL Construction:** `play + "?playit=f" + fileId` (auth-only; redirects unauthenticated users to `/profile/`).
- **Season Labels:** Read from `<button class="fdl-season" data-season="{index}">فصل ۱</button>` elements (fallback: `"فصل {index+1}"`).

### 7.3 SSR Catalog & Pagination Routes
- **Search / Filter Page:** `GET /?s={q}&type={...}&genre[]={...}&sortby={...}&imdbrate={...}&madeby[]={...}&min_year={...}&max_year={...}&paged={n}`
- **Series Archive Pagination:** `GET /series/page/{n}/` (observed up to page `80`)

### 7.4 Blocked / Non-Functional Paths
- `GET /sub-api/` (referenced in `robots.txt`) — Returns `502 Bad Gateway` on direct GET.
- `GET` / `POST /xmlrpc.php` — Returns `403 Forbidden`.
- `GET /swagger.json` — Returns `403 Forbidden`.

---

## 8. Pagination, Caching & Error Formats

### Pagination
- **WP REST API (`/wp-json/wp/v2/*`):**
  - Query params: `page` (default `1`), `per_page` (`1`–`100`, default `10`).
  - Response headers: `X-WP-Total`, `X-WP-TotalPages`, and RFC 5988 `Link` (`rel="next"` / `rel="prev"`).
- **Quick Search (`POST /quick-search`):**
  - Uses `limit` in JSON mode (frontend default `20`); no offset/cursor pagination is exposed by the frontend script.
- **SSR Archives:** Path-based (`/page/{n}/`) or query-based (`paged={n}`).

### Caching Headers
- `x-f2m-redis-cache`, `x-f2m-redis-key`, `x-f2m-redis-ttl: 600`, `x-f2m-redis-skip`
- `x-litespeed-cache`, `x-litespeed-cache-control`, `x-litespeed-tag`

### Rate Limiting
- No explicit `X-RateLimit-*` or `Retry-After` headers were observed during inspection.

### Error Response Format (WP REST API)
Standard WordPress REST error envelope:
```json
{
  "code": "rest_invalid_param",
  "message": "پارامتر(های) نامعتبر: per_page",
  "data": {
    "status": 400,
    "params": {
      "per_page": "per_page باید بین 1 (شامل) و 100 (شامل) باشد"
    },
    "details": {
      "per_page": {
        "code": "rest_out_of_bounds",
        "message": "per_page باید بین 1 (شامل) و 100 (شامل) باشد",
        "data": null
      }
    }
  }
}
```

Observed status codes:
- `400` (`rest_invalid_param` / `rest_out_of_bounds`)
- `401` (`rest_forbidden`)
- `403` (WAF/server block on `/xmlrpc.php`, `/swagger.json`)
- `404` (`rest_post_invalid_id`, `rest_no_route`)
- `502` (`/sub-api/`)

---

## 9. Caveats & Auth-Gated Areas

- **Authenticated-Only Payloads:** `GET /wp-json/f2m/v1/get_player_files`, `POST /wp-json/film2media/v1/watch`, `/wp-json/wp/v2/users`, online playback (`?playit=...`), and user-state AJAX actions (`user_watchlist`, `user_tracking`, `user_fav_person`, `notices_user_set_last_read`) require a logged-in WordPress session. Because `/profile/` is protected by an image CAPTCHA (`/captcha.php`), authenticated response bodies were not captured.
- **Mutating Actions:** `f2m_report_problem`, `post_comment_user_feedback`, and `/profile/` form submissions were documented from frontend JS and DOM schemas without mutating live site state.
