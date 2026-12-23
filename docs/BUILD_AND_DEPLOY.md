# GHOST — Build & Deployment Guide

**App Name:** GHOST — Download Beyond Limits  
**Developer:** Mostakim  
**Architecture:** Single cross-platform Flutter codebase (Android, iOS, Web, Tablet) + Node.js Backend Proxy

---

## 1. Android Build & Release APK

### Prerequisites
- Flutter 3.x (tested on Flutter 3.50.0 / Dart 3.14.0)
- Android SDK 35 + Java 17/21

### Build Release APK
```bash
cd /home/antigravity/ghost
flutter pub get
flutter build apk --release
```
Output APK:
`build/app/outputs/flutter-apk/app-release.apk`

### Optional: Build Split-per-ABI APKs (Smaller Downloads)
```bash
flutter build apk --release --split-per-abi
```

### Optional: Point Mobile Build to Your Hosted Backend Proxy by Default
```bash
flutter build apk --release --dart-define=GHOST_PROXY_URL=https://ghost-api.yourdomain.com
```

---

## 2. iOS Build Instructions (Requires macOS + Xcode)

> Note: Apple requires macOS and Xcode to compile and sign `.ipa` binaries. All iOS platform configurations (`ios/Runner/Info.plist`, Files app sharing, 15 `AppIcon.appiconset` icons, and `webview_flutter_wkwebview` / `video_player_avfoundation` plugins) are already configured in this project.

### Steps on macOS
```bash
cd ghost
flutter pub get
cd ios && pod install && cd ..
flutter build ios --release
```
Then open `ios/Runner.xcworkspace` in Xcode:
1. Select your Apple Developer Team under **Signing & Capabilities**.
2. Update Bundle Identifier if desired (default: `com.mostakim.ghost.ghostDownloader`).
3. Run **Product → Archive** to distribute via TestFlight / App Store or install on a connected iPhone/iPad.

### iOS File Access
`UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace` are enabled in `ios/Runner/Info.plist`, so all downloaded files in `Documents/GHOST` automatically appear inside the native iOS **Files** app under *On My iPhone → GHOST*.

---

## 3. Web Build & Production Deployment

### Step 1: Build Responsive Flutter Web Bundle
```bash
cd /home/antigravity/ghost
flutter build web --release
```
Output directory: `build/web/`

### Step 2: Run Unified Backend Proxy + Web Host
`backend/server.js` automatically serves `build/web/` AND exposes `/api/resolve`, `/api/stream`, `/api/thumbnail`, and `/api/health` on the same origin (zero CORS issues):

```bash
cd /home/antigravity/ghost/backend
cp .env.example .env
npm install
PORT=8787 npm start
```
Open `http://localhost:8787` (or deploy to Render, Railway, Fly.io, Cloud Run, or any VPS with HTTPS via Nginx/Caddy).

### Deploying Static Web Separately (e.g., Vercel / Netlify / Firebase Hosting)
If you host `build/web/` on a separate static CDN, deploy `backend/` to a Node host and build Flutter Web with:
```bash
flutter build web --release --dart-define=GHOST_PROXY_URL=https://your-backend.example.com
```
