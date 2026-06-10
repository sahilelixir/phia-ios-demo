# Phia iOS Demo — Production-Grade Feed & Image Pipeline

SwiftUI demo built for a [Phia](https://phia.com) iOS hiring pitch. It shows how a **client-side image and pagination architecture** can make the same CDN assets feel dramatically faster than a naive implementation.

**Not a Phia clone.** Original UI inspired by their home feed, using **real `cdn.phia.com` product images** and a **mock API** with realistic latency.

| | |
|---|---|
| **Live API** | https://phia-mock-backend.onrender.com |
| **Backend repo** | https://github.com/sahilelixir/phia-mock-backend |
| **Ashby listing** | [Pitch Yourself @ Phia](https://jobs.ashbyhq.com/phia/d54a3c16-d4a1-4ed7-b551-af165e7fd16f) |

---

## Problem

Using the Phia app, product text (name, brand, price) often appears quickly, but **images lag** — gray skeletons for seconds while scrolling. Pagination can feel like everything loads at once while media never catches up.

This demo isolates the **client-side fix**: same slow API + same CDN images, but with production patterns used by Pinterest, Instagram, etc.

---

## What this demo implements

### Networking (`PhiaAPIClient`)
- Real `URLSession` against hosted mock API (not bundled JSON)
- Request coalescing, exponential retry on 5xx / network errors
- ETag support for cacheable endpoints (trending/brands)
- Feed uses **session-based cursor pagination** (`session` + `cursor` query params)

### Feed UX (`HomeViewModel`)
- **Parallel section fetch** — trending, brands, and feed load independently
- **Scroll read-ahead** — next API page prefetched ~4.5 viewport heights before bottom; appended ~2.5 heights out
- **Read-ahead buffer** — next page held in memory; auto-appends when fetch completes near scroll position
- **Pull-to-refresh** dismisses when JSON lands; images continue in background
- **Deduped pagination** — prevents duplicate products from race conditions

### Image pipeline (`ImagePipeline`)
- 3-tier cache: memory → disk → network
- Display-size downsample via `CGImageSourceCreateThumbnailAtIndex` (off main thread)
- Concurrent download limit + priority queue (visible cells > prefetch)
- Cache-first display in `RemoteProductImage` (no skeleton flash when cached)
- Prefetch by scroll position and page load

---

## Requirements

- Xcode 26+ (iOS 26.2 deployment target in project)
- iPhone or Simulator with network access
- Mock API reachable (Render free tier may cold-start ~30–60s after idle)

---

## Run the iOS app

1. Clone this repo and open `phia.xcodeproj` in Xcode.
2. API URL is set in `AppInfo.plist` → `PHIA_API_BASE_URL` (default: production Render URL).
3. Select your device/simulator and **Run** (⌘R).

To point at a local API during development, change `PHIA_API_BASE_URL` to your Mac's LAN IP, e.g. `http://192.168.1.x:3000`.

---

## Project structure

```
phia/
├── phiaApp.swift              # App entry, font registration
├── ContentView.swift          # Root → RootView (splash + tabs)
├── Views/
│   ├── PhiaHomeView.swift     # Home feed + pull-to-refresh + scroll pagination
│   ├── PhiaSplashView.swift   # Animated launch splash
│   └── Components/            # Product cards, top bar, remote images, skeletons
├── ViewModels/
│   └── HomeViewModel.swift    # Feed state, pagination, prefetch orchestration
├── Services/
│   ├── PhiaAPIClient.swift    # HTTP client
│   ├── ImagePipeline.swift    # Image cache + download + decode
│   └── Cache/                 # API response cache, feed disk snapshot
├── Models/                    # Product, EditorialEdit, API DTOs
└── Theme/                     # Phia typography + colors (GT Super, PP Neue Montreal)

AppInfo.plist                  # PHIA_API_BASE_URL → mock backend on Render
phia.xcodeproj/
```

Mock backend source: [phia-mock-backend](https://github.com/sahilelixir/phia-mock-backend)

---

## License

Demo project for portfolio / hiring purposes. Phia brand assets and product images belong to Phia. Not affiliated with Phia.
