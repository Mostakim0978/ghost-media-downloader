# GHOST — Ultimate Media Downloader

> **GHOST — Download Beyond Limits**  
> Original Anime Cyberpunk Cross-Platform Media Downloader crafted by **Mostakim**.

## Overview

GHOST is a production-ready cross-platform Flutter application targeting **Android**, **iOS**, **Responsive Web**, and **Tablets** from a single shared codebase, paired with a secure Node.js Express backend proxy (`backend/`) for Web CORS compliance, SSRF protection, rate limiting, and future API credential isolation.

## Key Features

- **Anime Cyberpunk Design System:** Deep obsidian/purple palette, neon purple & cyan lighting, subtle RGB glow, glassmorphism cards, animated particle background, custom original anime girl mascot (`assets/images/ghost_mascot.jpg`), animated GHOST logo, splash screen, and 3-slide onboarding carousel.
- **Real API Integration:** Powered by `https://www.noobs-api.pro.bd/m/alldl` via a modular `MediaProvider` interface (`NoobsAllDlProvider`). Dynamically renders only genuinely returned video & audio-only formats without ever fabricating links or qualities.
- **Download Engine:** Multi-download concurrent queue, real-time bytes/speed/progress tracking (both determinate `%` and chunked stream modes), Pause & Resume where upstream `Range` requests are supported, Smart Retry with automatic expired-link re-resolution, file management, sharing, and deletion.
- **6 Navigation Tabs:** Home Dashboard, Downloads Queue, Built-in Browser (real `WebView` on Android/iOS, policy-respecting Web Portal on Web), Searchable History, Favorites Vault, and Settings (with live API health test, storage inspector, opt-in auto clipboard detection, Privacy Policy & Terms of Service).
- **Built-in Cyberpunk Media Player:** Custom controls with Play/Pause, +/-10s skip, seek bar, volume slider + mute, playback speed (`0.5x`–`2.0x`), fullscreen mode, media info sheet, share, and audio-only visualizer.

## Documentation

- [API Integration & Provider Architecture](docs/API_INTEGRATION.md)
- [Android, iOS & Web Build / Deployment Guide](docs/BUILD_AND_DEPLOY.md)
