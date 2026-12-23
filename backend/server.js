'use strict';

const dns = require('dns').promises;
const net = require('net');
const path = require('path');
const fs = require('fs');
const { Readable } = require('stream');
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');

const PORT = Number(process.env.PORT || 8787);
const HOST = process.env.HOST || '0.0.0.0';
const UPSTREAM_API_BASE = (
  process.env.UPSTREAM_API_BASE || 'https://www.noobs-api.pro.bd/m/alldl'
).trim();
const UPSTREAM_API_KEY = (process.env.UPSTREAM_API_KEY || '').trim();
const UPSTREAM_API_KEY_HEADER = (
  process.env.UPSTREAM_API_KEY_HEADER || 'X-API-Key'
).trim();
const UPSTREAM_TIMEOUT_MS = Number(process.env.UPSTREAM_TIMEOUT_MS || 25000);
const ALLOWED_ORIGINS = (process.env.ALLOWED_ORIGINS || '*')
  .split(',')
  .map((s) => s.trim())
  .filter(Boolean);

const SUPPORTED_PLATFORMS = [
  'tiktok',
  'youtube',
  'instagram',
  'facebook',
  'capcut',
  'terabox',
];

const app = express();
app.set('trust proxy', 1);

app.use(
  helmet({
    hsts: false,
    crossOriginResourcePolicy: { policy: 'cross-origin' },
    crossOriginEmbedderPolicy: false,
    contentSecurityPolicy: false, // Allow Flutter CanvasKit / WebAssembly & media playback
  })
);

app.use(
  cors({
    origin: (origin, callback) => {
      if (!origin || ALLOWED_ORIGINS.includes('*') || ALLOWED_ORIGINS.includes(origin)) {
        return callback(null, true);
      }
      return callback(new Error('Origin not allowed by CORS'));
    },
    methods: ['GET', 'HEAD', 'OPTIONS'],
    exposedHeaders: [
      'Content-Length',
      'Content-Range',
      'Content-Disposition',
      'Accept-Ranges',
      'Content-Type',
      'X-Ghost-Upstream-Status',
    ],
  })
);

const resolveLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: Number(process.env.RESOLVE_RATE_LIMIT_MAX || 30),
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    status: false,
    error: 'Rate limit exceeded. Please wait a moment before making more requests.',
  },
});

const streamLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: Number(process.env.STREAM_RATE_LIMIT_MAX || 60),
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    status: false,
    error: 'Too many concurrent media stream requests. Please slow down.',
  },
});

function isPrivateIp(ip) {
  if (!ip) return true;
  if (ip.startsWith('::ffff:')) {
    return isPrivateIp(ip.slice(7));
  }
  if (net.isIPv4(ip)) {
    const parts = ip.split('.').map(Number);
    if (parts[0] === 10) return true;
    if (parts[0] === 127) return true;
    if (parts[0] === 0) return true;
    if (parts[0] === 169 && parts[1] === 254) return true;
    if (parts[0] === 172 && parts[1] >= 16 && parts[1] <= 31) return true;
    if (parts[0] === 192 && parts[1] === 168) return true;
    if (parts[0] === 100 && parts[1] >= 64 && parts[1] <= 127) return true;
    if (parts[0] >= 224) return true;
    return false;
  }
  if (net.isIPv6(ip)) {
    const normalized = ip.toLowerCase();
    if (normalized === '::1' || normalized === '::') return true;
    if (normalized.startsWith('fc') || normalized.startsWith('fd')) return true;
    if (normalized.startsWith('fe80:')) return true;
    return false;
  }
  return true;
}

async function validateExternalUrl(rawUrl) {
  if (typeof rawUrl !== 'string' || !rawUrl.trim()) {
    throw new Error('Provide a valid URL (?url=...)');
  }
  const trimmed = rawUrl.trim();
  if (trimmed.length > 2048) {
    throw new Error('URL exceeds maximum allowed length.');
  }
  let parsed;
  try {
    parsed = new URL(trimmed);
  } catch {
    throw new Error('Invalid URL format. Include http:// or https://');
  }
  if (parsed.protocol !== 'http:' && parsed.protocol !== 'https:') {
    throw new Error('Only HTTP and HTTPS URLs are permitted.');
  }
  const hostname = parsed.hostname.toLowerCase();
  if (
    hostname === 'localhost' ||
    hostname.endsWith('.local') ||
    hostname.endsWith('.internal') ||
    hostname === '0.0.0.0'
  ) {
    throw new Error('Private or local network addresses are not permitted.');
  }
  if (net.isIP(hostname)) {
    if (isPrivateIp(hostname)) {
      throw new Error('Private IP addresses are not permitted.');
    }
    return parsed;
  }
  try {
    const records = await dns.lookup(hostname, { all: true });
    if (!records || records.length === 0) {
      throw new Error('Unable to resolve target host.');
    }
    for (const rec of records) {
      if (isPrivateIp(rec.address)) {
        throw new Error('Target host resolves to a restricted private address.');
      }
    }
  } catch (err) {
    if (err.message && err.message.includes('restricted')) {
      throw err;
    }
    throw new Error('Target host could not be resolved.');
  }
  return parsed;
}

function sanitizeFilename(input, fallback = 'ghost_media.mp4') {
  if (!input || typeof input !== 'string') return fallback;
  const cleaned = input
    .replace(/[\r\n"\\/:*?<>|]+/g, '_')
    .replace(/\s+/g, ' ')
    .trim()
    .slice(0, 140);
  return cleaned || fallback;
}

app.get('/api/health', (_req, res) => {
  res.json({
    status: true,
    service: 'ghost-backend',
    brand: 'GHOST — Download Beyond Limits',
    developer: 'Mostakim',
    version: '1.0.0',
    supportedPlatforms: SUPPORTED_PLATFORMS,
    upstreamConfigured: Boolean(UPSTREAM_API_BASE),
  });
});

app.get('/api/resolve', resolveLimiter, async (req, res) => {
  const rawUrl = req.query.url;
  try {
    await validateExternalUrl(rawUrl);
  } catch (err) {
    return res.status(400).json({ status: false, error: err.message });
  }

  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), UPSTREAM_TIMEOUT_MS);

  try {
    const target = `${UPSTREAM_API_BASE}?url=${encodeURIComponent(rawUrl.trim())}`;
    const headers = {
      Accept: 'application/json',
      'User-Agent': 'GHOST-Downloader/1.0',
    };
    if (UPSTREAM_API_KEY) {
      headers[UPSTREAM_API_KEY_HEADER] = UPSTREAM_API_KEY;
    }

    const upstream = await fetch(target, {
      method: 'GET',
      headers,
      signal: controller.signal,
    });

    const text = await upstream.text();
    let payload;
    try {
      payload = JSON.parse(text);
    } catch {
      return res.status(502).json({
        status: false,
        error: `Upstream provider returned a non-JSON response (HTTP ${upstream.status}).`,
      });
    }

    return res.status(upstream.status).json(payload);
  } catch (err) {
    if (err && err.name === 'AbortError') {
      return res.status(504).json({
        status: false,
        error: 'Upstream media provider timed out. Please try again.',
      });
    }
    return res.status(502).json({
      status: false,
      error: 'Failed to reach upstream media provider.',
    });
  } finally {
    clearTimeout(timer);
  }
});

app.get('/api/stream', streamLimiter, async (req, res) => {
  const rawUrl = req.query.url;
  const disposition = req.query.disposition === 'inline' ? 'inline' : 'attachment';
  const filename = sanitizeFilename(req.query.filename, 'ghost_media.mp4');

  let parsedUrl;
  try {
    parsedUrl = await validateExternalUrl(rawUrl);
  } catch (err) {
    return res.status(400).json({ status: false, error: err.message });
  }

  const controller = new AbortController();
  req.on('close', () => {
    if (!res.writableEnded) {
      controller.abort();
    }
  });

  try {
    const forwardHeaders = {
      'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36',
    };
    if (req.headers.range) {
      forwardHeaders.Range = req.headers.range;
    }

    const upstream = await fetch(parsedUrl.toString(), {
      method: 'GET',
      headers: forwardHeaders,
      redirect: 'follow',
      signal: controller.signal,
    });

    if (!upstream.ok && upstream.status !== 206) {
      return res.status(upstream.status).json({
        status: false,
        error: `Media stream returned HTTP ${upstream.status}. The link may have expired — try refreshing.`,
      });
    }

    const contentType = upstream.headers.get('content-type') || 'application/octet-stream';
    res.status(upstream.status);
    res.setHeader('Content-Type', contentType);
    res.setHeader(
      'Content-Disposition',
      `${disposition}; filename="${filename}"`
    );

    const passthroughHeaders = ['content-length', 'content-range', 'accept-ranges', 'cache-control'];
    for (const h of passthroughHeaders) {
      const val = upstream.headers.get(h);
      if (val) res.setHeader(h, val);
    }

    if (!upstream.body) {
      return res.end();
    }

    const nodeStream = Readable.fromWeb(upstream.body);
    nodeStream.on('error', () => {
      if (!res.headersSent) {
        res.status(502).end();
      } else {
        res.end();
      }
    });
    nodeStream.pipe(res);
  } catch (err) {
    if (err && err.name === 'AbortError') {
      return;
    }
    if (!res.headersSent) {
      return res.status(502).json({
        status: false,
        error: 'Unable to stream media from upstream host.',
      });
    }
  }
});

app.get('/api/thumbnail', streamLimiter, async (req, res) => {
  const rawUrl = req.query.url;
  let parsedUrl;
  try {
    parsedUrl = await validateExternalUrl(rawUrl);
  } catch (err) {
    return res.status(400).json({ status: false, error: err.message });
  }

  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 12000);
  try {
    const upstream = await fetch(parsedUrl.toString(), {
      headers: {
        'User-Agent':
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36',
      },
      signal: controller.signal,
    });
    if (!upstream.ok) {
      return res.status(upstream.status).end();
    }
    const contentType = upstream.headers.get('content-type') || 'image/jpeg';
    if (!contentType.startsWith('image/')) {
      return res.status(415).json({ status: false, error: 'Resource is not an image.' });
    }
    res.setHeader('Content-Type', contentType);
    res.setHeader('Cache-Control', 'public, max-age=3600');
    const buf = Buffer.from(await upstream.arrayBuffer());
    return res.send(buf);
  } catch {
    return res.status(502).end();
  } finally {
    clearTimeout(timer);
  }
});

// Serve Flutter Web production build if present
const webBuildDir = path.resolve(__dirname, '..', 'build', 'web');
if (fs.existsSync(path.join(webBuildDir, 'index.html'))) {
  app.use(express.static(webBuildDir));
  app.get('*', (req, res, next) => {
    if (req.path.startsWith('/api/')) return next();
    res.sendFile(path.join(webBuildDir, 'index.html'));
  });
}

app.listen(PORT, HOST, () => {
  console.log(`GHOST Backend running at http://${HOST}:${PORT}`);
  console.log(`Upstream API: ${UPSTREAM_API_BASE}`);
  if (fs.existsSync(path.join(webBuildDir, 'index.html'))) {
    console.log(`Serving Flutter Web bundle from ${webBuildDir}`);
  }
});
