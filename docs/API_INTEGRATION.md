# GHOST — API Integration & Provider Architecture

**Developer:** Mostakim  
**Primary Provider:** `https://www.noobs-api.pro.bd/m/alldl`

---

## 1. Inspected Live API Contract

### Endpoint
```http
GET https://www.noobs-api.pro.bd/m/alldl?url=<URL_ENCODED_MEDIA_URL>
```

### Supported Platforms (Verified Live)
- **YouTube** (`youtube.com`, `youtu.be`, `youtube.com/shorts/...`)
- **TikTok** (`tiktok.com`, `vm.tiktok.com`, `vt.tiktok.com`)
- **Instagram** (`instagram.com`)
- **Facebook** (`facebook.com`, `fb.watch`)
- **CapCut** (`capcut.com`)
- **TeraBox** (`terabox.com`, `teraboxapp.com`)

### Observed Response Shapes

#### YouTube (`HTTP 200`)
```json
{
  "status": true,
  "inputUrl": "https://www.youtube.com/watch?v=dQw4w9WgXcQ",
  "platform": "youtube",
  "title": "Rick Astley - Never Gonna Give You Up (Official Video) (4K Remaster) - Rick Astley (360p, h264).mp4",
  "thumbnail": "https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg",
  "url": "https://www.noobs-api.pro.bd/m/ytDL?stream=...",
  "format": "mp4"
}
```

#### TikTok (`HTTP 200` — Video + Audio-Only Track)
```json
{
  "status": true,
  "inputUrl": "https://www.tiktok.com/@scout2015/video/6718335390845095173",
  "platform": "tiktok",
  "title": "...",
  "thumbnail": "https://p16-common-sign.tiktokcdn-us.com/...",
  "url": "https://www.noobs-api.pro.bd/m/alldl?stream=...",
  "music": "https://v16m.tiktokcdn-us.com/...&mime_type=audio_mpeg..."
}
```

#### Error Responses (`HTTP 400`)
```json
{"status": false, "error": "Provide a URL (?url=...)"}
{"status": false, "error": "Supported platforms: TikTok, YouTube, Instagram, Facebook, CapCut, and TeraBox URLs."}
{"status": false, "error": "Could not extract Instagram media (post may be private, deleted, or temporarily unavailable)."}
```

---

## 2. How GHOST Parses & Honors Real Responses

- **Parser:** `MediaInfo.fromApiJson` in `lib/data/models/media_info.dart`
- **Zero Fabrication:** GHOST only lists qualities and formats actually present in the JSON payload (`url`, `music`, `audio`, `hd`, `sd`, or arrays `formats`/`medias`/`links`/`downloads`).
  - Example: For YouTube responses with a single `url` (`mp4`), only that single MP4 stream is offered.
  - Example: For TikTok responses returning both `url` and `music`, GHOST offers both MP4 Video and Audio-Only MP3.
- **Stream Progress Honesty:** Upstream stream endpoints such as `/m/ytDL?stream=...` use chunked transfer encoding without `Content-Length` and return HTTP `200` on `Range` headers. GHOST detects whether `Content-Length` and `206 Partial Content` are honored and shows:
  - Determinate `%` progress + Pause/Resume when supported by the stream.
  - Live downloaded MB + speed (`MB/s`) + animated neon stream bar when chunked transfer is used.
- **Expired Stream Recovery:** Stream links expire after ~20 minutes (`cache-control: public, max-age=1200`). Tapping **Retry** on a failed download automatically re-resolves the original `sourceUrl` via the API to obtain a fresh stream token.

---

## 3. Swapping or Adding Providers

All API calls flow through the abstract `MediaProvider` interface in `lib/data/providers/media_provider.dart`:

```dart
abstract class MediaProvider {
  String get providerName;
  Future<MediaInfo> resolveMedia(String inputUrl, {CancelToken? cancelToken});
  String buildStreamUrl(String directMediaUrl, {String? fileName, bool inline = false});
  String? buildThumbnailUrl(String? rawThumbnailUrl);
  Future<ProviderHealthResult> checkHealth();
}
```

To plug in a different API provider later:
1. Implement `MediaProvider` in a new file under `lib/data/providers/` (or change `UPSTREAM_API_BASE` and `UPSTREAM_API_KEY` in `backend/.env`).
2. Swap the provider instance in `lib/data/services/app_controller.dart`.
3. No UI, download queue, or player code needs to change.

---

## 4. Secure Backend Proxy (`backend/server.js`)

Because `https://www.noobs-api.pro.bd/m/alldl` does not emit browser CORS headers and CDN thumbnails (like TikTok) block cross-origin canvas reads, GHOST ships with a Node.js Express backend (`backend/server.js`):

| Endpoint | Purpose | Protections |
|---|---|---|
| `GET /api/health` | Health check & latency probe | Public status |
| `GET /api/resolve?url=...` | Proxies media extraction to `UPSTREAM_API_BASE` | URL validation, SSRF IP block, rate limit (30/min), 25s timeout, server-side optional API key |
| `GET /api/stream?url=...&filename=...` | Streams media with `Range` pass-through & CORS headers | SSRF DNS+IP guard, rate limit (60/min), disconnect abort |
| `GET /api/thumbnail?url=...` | CORS-safe image relay for Flutter Web | SSRF guard, `image/*` content-type check, 1h cache |
