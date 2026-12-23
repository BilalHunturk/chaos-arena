import { spawn } from 'node:child_process';
import crypto from 'node:crypto';
import dgram from 'node:dgram';
import fs from 'node:fs';
import http from 'node:http';
import net from 'node:net';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export const CODE_ALPHABET = 'ABCDEFGHJKMNPRSTUVYZ23456789';
const CODE_LEN = 4;
const BEACON_PROTO = 'kaos_room_v1';
const DEFAULT_UDP_PORT = 7778;
const DEFAULT_MAX_MANAGED = 4;
const DEFAULT_ROOM_TTL_MS = 5000;
const MAX_JSON_BODY_BYTES = 8192;
const SPAWN_READY_TIMEOUT_MS = 8000;

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.mjs': 'application/javascript; charset=utf-8',
  '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream',
  '.json': 'application/manifest+json; charset=utf-8',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.css': 'text/css; charset=utf-8',
  '.wav': 'audio/wav',
  '.ogg': 'audio/ogg',
};

const API_CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
};

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const DEFAULT_PROJECT_ROOT = path.resolve(__dirname, '..');

function normalizeIp(rawIp) {
  const ip = String(rawIp || '').trim();
  if (!ip) return '127.0.0.1';
  if (ip.toLowerCase().startsWith('::ffff:')) return ip.slice(7);
  return ip;
}

function formatHostPort(ip, port) {
  if (ip.includes(':') && !(ip.startsWith('[') && ip.endsWith(']'))) {
    return `[${ip}]:${port}`;
  }
  return `${ip}:${port}`;
}

function asInt(value, fallback = 0) {
  if (typeof value === 'number' && Number.isFinite(value)) return Math.trunc(value);
  return fallback;
}

function clampInt(value, min, max, fallback) {
  const n = asInt(value, fallback);
  if (n < min) return min;
  if (n > max) return max;
  return n;
}

function resolveGodotBin(explicitBin) {
  if (explicitBin !== undefined) {
    if (typeof explicitBin === 'string' && explicitBin.trim() && fs.existsSync(explicitBin)) {
      return explicitBin;
    }
    return null;
  }
  const envBin = (process.env.GODOT_BIN || '').trim();
  if (envBin && fs.existsSync(envBin)) return envBin;
  const localAppData = (process.env.LOCALAPPDATA || '').trim();
  if (localAppData) {
    const winDefault = path.join(
      localAppData,
      'Programs',
      'Godot',
      'Godot_v4.7.2-stable_win64_console.exe',
    );
    if (fs.existsSync(winDefault)) return winDefault;
  }
  return null;
}

function sanitizeLabel(value, maxLen, fallback) {
  const clean = String(value ?? '')
    .replace(/[\r\n\0]+/g, ' ')
    .trim()
    .slice(0, maxLen);
  return clean || fallback;
}

function parseBeacon(raw, senderIp) {
  if (!raw || typeof raw !== 'string') return null;
  let data;
  try {
    data = JSON.parse(raw);
  } catch {
    return null;
  }
  if (!data || typeof data !== 'object' || Array.isArray(data)) return null;
  if (data.proto !== BEACON_PROTO) return null;
  if ('private' in data && typeof data.private !== 'boolean') return null;

  const code = String(data.code || '')
    .trim()
    .toUpperCase()
    .replace(/\s+/g, '');
  if (!/^[A-Z0-9]{2,8}$/.test(code)) return null;

  const port = asInt(data.port, 0);
  if (port <= 0 || port > 65535) return null;

  const name = sanitizeLabel(data.name, 48, `Oda ${code}`);
  const host = sanitizeLabel(data.host, 24, 'Sunucu');

  return {
    code,
    name,
    host,
    ip: normalizeIp(senderIp),
    port,
    players: Math.max(0, asInt(data.players, 0)),
    max_players: Math.max(1, asInt(data.max_players, 6)),
    map_index: Math.max(0, asInt(data.map_index, 0)),
    mode_index: Math.max(0, asInt(data.mode_index, 0)),
    state: Math.max(0, asInt(data.state, 0)),
    private: Boolean(data.private),
  };
}

function generateUniqueCode(rooms, managed, inFlightCodes) {
  for (let attempt = 0; attempt < 256; attempt++) {
    let code = '';
    for (let i = 0; i < CODE_LEN; i++) {
      code += CODE_ALPHABET[crypto.randomInt(0, CODE_ALPHABET.length)];
    }
    if (!rooms.has(code) && !managed.has(code) && !inFlightCodes.has(code)) {
      return code;
    }
  }
  throw Object.assign(new Error('No free room code available'), {
    statusCode: 503,
    publicMessage: 'Yeni oda kodu üretilemedi. Lütfen tekrar deneyin.',
  });
}

function canBindPort(candidatePort) {
  return new Promise((resolve) => {
    const tester = net.createServer();
    tester.unref();
    tester.once('error', () => resolve(null));
    tester.listen(candidatePort, '127.0.0.1', () => {
      const boundPort = tester.address().port;
      tester.close(() => resolve(boundPort));
    });
  });
}

async function allocateFreePort(startPort, usedPorts) {
  for (let p = startPort; p < startPort + 100 && p <= 65535; p++) {
    if (usedPorts.has(p)) continue;
    const ok = await canBindPort(p);
    if (ok !== null) return ok;
  }
  const ephemeral = await canBindPort(0);
  if (ephemeral !== null) return ephemeral;
  throw Object.assign(new Error('No free TCP port available'), {
    statusCode: 503,
    publicMessage: 'Uygun sunucu portu bulunamadı.',
  });
}

function readJsonBody(req, maxBytes = MAX_JSON_BODY_BYTES) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let totalBytes = 0;
    let settled = false;

    req.on('data', (chunk) => {
      if (settled) return;
      totalBytes += chunk.length;
      if (totalBytes > maxBytes) {
        settled = true;
        req.resume();
        reject(
          Object.assign(new Error('Body too large'), {
            statusCode: 413,
            publicMessage: 'İstek gövdesi çok büyük (en fazla 8 KB).',
          }),
        );
        return;
      }
      chunks.push(chunk);
    });

    req.on('end', () => {
      if (settled) return;
      settled = true;
      const raw = Buffer.concat(chunks).toString('utf8').trim();
      if (!raw) {
        reject(
          Object.assign(new Error('Empty body'), {
            statusCode: 400,
            publicMessage: 'Geçersiz JSON istek gövdesi.',
          }),
        );
        return;
      }
      let parsed;
      try {
        parsed = JSON.parse(raw);
      } catch {
        reject(
          Object.assign(new Error('Invalid JSON'), {
            statusCode: 400,
            publicMessage: 'Geçersiz JSON istek gövdesi.',
          }),
        );
        return;
      }
      if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) {
        reject(
          Object.assign(new Error('JSON root must be object'), {
            statusCode: 400,
            publicMessage: 'Geçersiz JSON istek gövdesi.',
          }),
        );
        return;
      }
      resolve(parsed);
    });

    req.on('error', () => {
      if (settled) return;
      settled = true;
      reject(
        Object.assign(new Error('Read error'), {
          statusCode: 400,
          publicMessage: 'İstek okunamadı.',
        }),
      );
    });
  });
}

export function parseServerReadyPort(line, fallbackPort) {
  if (typeof line !== 'string' || !line.includes('KAOS_SERVER_READY')) return null;
  const match = line.match(/\bport=(\d+)\b/);
  if (match) {
    const parsed = Number(match[1]);
    if (Number.isInteger(parsed) && parsed >= 1 && parsed <= 65535) {
      return parsed;
    }
  }
  return fallbackPort;
}

export function buildGodotServerArgs({ projectRoot, port, code, mapIndex, modeIndex, name, isPrivate }) {
  const args = [
    '--headless',
    '--path',
    projectRoot,
    '--',
    '--server',
    `--port=${port}`,
    `--code=${code}`,
    `--map=${mapIndex}`,
    `--mode=${modeIndex}`,
    `--room-name=${name}`,
    '--idle-exit=60',
  ];
  if (isPrivate) args.push('--private');
  return args;
}

function defaultSpawnRoom({
  code,
  port,
  name,
  mapIndex,
  modeIndex,
  isPrivate,
  projectRoot,
  godotBin,
  spawnFn = spawn,
  onSpawn,
  onExit,
}) {
  const binPath = resolveGodotBin(godotBin);
  if (!binPath) {
    return Promise.reject(
      Object.assign(new Error('Godot binary not found'), {
        statusCode: 503,
        publicMessage: 'Oda sunucusu şu anda kullanılamıyor (Godot bulunamadı).',
      }),
    );
  }

  const args = buildGodotServerArgs({
    projectRoot,
    port,
    code,
    mapIndex,
    modeIndex,
    name,
    isPrivate,
  });

  return new Promise((resolve, reject) => {
    let settled = false;
    let exited = false;
    let stdoutBuf = '';
    const child = spawnFn(binPath, args, {
      stdio: ['ignore', 'pipe', 'pipe'],
      windowsHide: true,
    });
    if (child.stderr && typeof child.stderr.resume === 'function') {
      child.stderr.resume();
    }

    const fireExit = () => {
      if (exited) return;
      exited = true;
      if (typeof onExit === 'function') onExit();
    };

    const killChild = () => {
      try {
        if (!child.killed) child.kill();
      } catch {
        // ignore termination errors
      }
    };

    if (typeof onSpawn === 'function') {
      onSpawn(killChild);
    }

    const timer = setTimeout(() => {
      if (settled) return;
      settled = true;
      killChild();
      reject(
        Object.assign(new Error('Godot server ready timeout'), {
          statusCode: 503,
          publicMessage: 'Oda sunucusu zaman aşımına uğradı.',
        }),
      );
    }, SPAWN_READY_TIMEOUT_MS);

    child.stdout.on('data', (chunk) => {
      if (settled) return;
      stdoutBuf += chunk.toString('utf8');
      const lines = stdoutBuf.split(/\r?\n/);
      stdoutBuf = lines.pop() || '';
      for (const line of lines) {
        const boundPort = parseServerReadyPort(line, port);
        if (boundPort !== null) {
          settled = true;
          clearTimeout(timer);
          resolve({ ip: '127.0.0.1', port: boundPort, child, kill: killChild });
          return;
        }
      }
    });

    child.once('error', (err) => {
      clearTimeout(timer);
      if (!settled) {
        settled = true;
        reject(
          Object.assign(err, {
            statusCode: 503,
            publicMessage: 'Oda sunucusu başlatılamadı.',
          }),
        );
      } else {
        fireExit();
      }
    });

    child.once('exit', () => {
      clearTimeout(timer);
      if (!settled) {
        settled = true;
        reject(
          Object.assign(new Error('Godot server exited before ready'), {
            statusCode: 503,
            publicMessage: 'Oda sunucusu başlatılırken kapandı.',
          }),
        );
      } else {
        fireExit();
      }
    });
  });
}

function sendJson(res, statusCode, payload) {
  const body = JSON.stringify(payload);
  res.writeHead(statusCode, {
    ...API_CORS_HEADERS,
    'Content-Type': 'application/json; charset=utf-8',
    // no-transform: Cloudflare gzip'lerse eski web istemcileri yanıtı açamıyor.
    'Cache-Control': 'no-cache, no-store, no-transform',
  });
  res.end(body);
}

function proxyUpgradeSocket(req, clientSocket, head, targetIp, targetPort) {
  let established = false;
  let sending502 = false;
  const upstream = net.connect(targetPort, targetIp, () => {
    if (clientSocket.destroyed) {
      upstream.destroy();
      return;
    }
    established = true;
    const hostHeader = formatHostPort(targetIp, targetPort);
    let rawReq = `${req.method} ${req.url || '/'} HTTP/${req.httpVersion}\r\n`;
    for (let i = 0; i < req.rawHeaders.length; i += 2) {
      const k = req.rawHeaders[i];
      const v = k.toLowerCase() === 'host' ? hostHeader : req.rawHeaders[i + 1];
      rawReq += `${k}: ${v}\r\n`;
    }
    rawReq += '\r\n';
    upstream.write(rawReq);
    if (head && head.length) upstream.write(head);
    upstream.pipe(clientSocket);
    clientSocket.pipe(upstream);
  });

  const cleanup = () => {
    if (!sending502 && !clientSocket.destroyed) clientSocket.destroy();
    if (!upstream.destroyed) upstream.destroy();
  };

  upstream.on('error', () => {
    if (!established && !clientSocket.destroyed) {
      sending502 = true;
      clientSocket.end('HTTP/1.1 502 Bad Gateway\r\n\r\n');
      if (!upstream.destroyed) upstream.destroy();
      return;
    }
    cleanup();
  });
  clientSocket.on('error', cleanup);
  clientSocket.once('close', cleanup);
  upstream.once('close', cleanup);
}

export function createPwaServer(opts = {}) {
  const root = path.resolve(opts.root || 'build/web');
  const host = opts.host ?? '0.0.0.0';
  const port = opts.port !== undefined ? Number(opts.port) : 8080;
  const defaultWsPort = opts.defaultWsPort !== undefined ? Number(opts.defaultWsPort) : 7777;
  const udpPort = opts.udpPort !== undefined ? opts.udpPort : DEFAULT_UDP_PORT;
  const maxManaged = opts.maxManaged !== undefined ? Number(opts.maxManaged) : DEFAULT_MAX_MANAGED;
  const roomTtlMs = opts.roomTtlMs !== undefined ? Number(opts.roomTtlMs) : DEFAULT_ROOM_TTL_MS;
  const projectRoot = path.resolve(opts.projectRoot || DEFAULT_PROJECT_ROOT);
  const godotBin = opts.godotBin;
  const spawnFn = typeof opts.spawnFn === 'function' ? opts.spawnFn : spawn;
  const customSpawnRoom = typeof opts.spawnRoom === 'function' ? opts.spawnRoom : null;

  const rooms = new Map(); // code -> room record
  const managed = new Map(); // code -> { code, ip, port, isPrivate, kill, child }
  const inFlightCodes = new Set();
  const inFlightPorts = new Set();
  const inFlightKillers = new Set();
  let pendingSpawns = 0;
  let closed = false;
  let boundHttpPort = port;
  let boundUdpPort = null;
  let udpSocket = null;
  let pruneTimer = null;

  function canCreateRooms() {
    return Boolean(customSpawnRoom || resolveGodotBin(godotBin));
  }

  function pruneRooms(now = Date.now()) {
    for (const [code, room] of rooms) {
      if (room.managed && managed.has(code)) continue;
      if (now - room.seenAt > roomTtlMs) {
        rooms.delete(code);
      }
    }
  }

  function ingestBeacon(raw, senderIp, now = Date.now()) {
    const parsed = parseBeacon(raw, senderIp);
    if (!parsed) return false;
    const managedEntry = managed.get(parsed.code);
    if (managedEntry) {
      rooms.set(parsed.code, {
        ...parsed,
        ip: managedEntry.ip,
        port: managedEntry.port,
        private: managedEntry.isPrivate || parsed.private,
        managed: true,
        seenAt: now,
      });
    } else {
      rooms.set(parsed.code, {
        ...parsed,
        managed: false,
        seenAt: now,
      });
    }
    return true;
  }

  function getPublicRoomsList() {
    pruneRooms();
    const list = [];
    for (const room of rooms.values()) {
      if (room.private === true) continue;
      list.push({
        code: room.code,
        name: room.name,
        host: room.host,
        players: room.players,
        max_players: room.max_players,
        map_index: room.map_index,
        mode_index: room.mode_index,
        state: room.state,
        ws_path: `/ws/${room.code}`,
        source: 'Sunucu',
      });
    }
    list.sort((a, b) => a.code.localeCompare(b.code));
    return list;
  }

  function cleanupManagedRoom(code) {
    if (managed.has(code)) {
      managed.delete(code);
    }
    const existing = rooms.get(code);
    if (existing && existing.managed) {
      rooms.delete(code);
    }
  }

  function stopAllManaged() {
    for (const killFn of [...inFlightKillers]) {
      inFlightKillers.delete(killFn);
      try {
        killFn();
      } catch {
        // ignore child termination errors
      }
    }
    for (const [code, entry] of [...managed.entries()]) {
      try {
        if (typeof entry.kill === 'function') {
          entry.kill();
        } else if (entry.child && !entry.child.killed) {
          entry.child.kill();
        }
      } catch {
        // ignore child termination errors
      }
      cleanupManagedRoom(code);
    }
  }

  async function handleCreateRoom(req, res) {
    if (req.method !== 'POST') {
      sendJson(res, 405, { error: 'Bu uç nokta yalnızca POST isteği kabul eder.' });
      return;
    }

    let body;
    try {
      body = await readJsonBody(req, MAX_JSON_BODY_BYTES);
    } catch (err) {
      sendJson(res, err.statusCode || 400, {
        error: err.publicMessage || 'Geçersiz JSON istek gövdesi.',
      });
      return;
    }

    if (managed.size + pendingSpawns >= maxManaged) {
      sendJson(res, 429, {
        error: `En fazla ${maxManaged} eşzamanlı oda açılabilir. Lütfen daha sonra tekrar deneyin.`,
      });
      return;
    }

    if (!canCreateRooms()) {
      sendJson(res, 503, {
        error: 'Oda sunucusu şu anda kullanılamıyor (Godot bulunamadı).',
      });
      return;
    }

    if (closed) {
      sendJson(res, 503, {
        error: 'Sunucu kapatılıyor.',
      });
      return;
    }

    pruneRooms();
    let code;
    let allocatedPort;
    let activeKiller = null;
    pendingSpawns += 1;
    try {
      code = generateUniqueCode(rooms, managed, inFlightCodes);
      inFlightCodes.add(code);

      const usedPorts = new Set([boundHttpPort, defaultWsPort, DEFAULT_UDP_PORT, ...inFlightPorts]);
      if (boundUdpPort) usedPorts.add(boundUdpPort);
      for (const m of managed.values()) usedPorts.add(m.port);
      for (const r of rooms.values()) usedPorts.add(r.port);

      const startPort = Math.max(1024, defaultWsPort + 3);
      allocatedPort = await allocateFreePort(startPort, usedPorts);
      inFlightPorts.add(allocatedPort);

      const rawName = body.name ?? body.room_name ?? '';
      const roomName = sanitizeLabel(rawName, 48, `Oda ${code}`);
      const rawHost = body.host ?? body.player_name ?? 'Sunucu';
      const hostName = sanitizeLabel(rawHost, 24, 'Sunucu');
      const mapIndex = clampInt(body.map_index ?? body.map, 0, 9, 0);
      const modeIndex = clampInt(body.mode_index ?? body.mode, 0, 2, 0);
      const isPrivate = Boolean(body.private ?? body.is_private ?? false);

      let exitHandled = false;
      const onExit = () => {
        if (exitHandled) return;
        exitHandled = true;
        cleanupManagedRoom(code);
      };

      const onSpawn = (killFn) => {
        if (typeof killFn !== 'function') return;
        activeKiller = killFn;
        inFlightKillers.add(killFn);
        if (closed) {
          inFlightKillers.delete(killFn);
          try {
            killFn();
          } catch {
            // ignore
          }
        }
      };

      const spawner = customSpawnRoom || defaultSpawnRoom;
      const result =
        (await spawner({
          code,
          port: allocatedPort,
          name: roomName,
          host: hostName,
          mapIndex,
          modeIndex,
          isPrivate,
          projectRoot,
          godotBin,
          spawnFn,
          onSpawn,
          onExit,
        })) || {};

      if (activeKiller) {
        inFlightKillers.delete(activeKiller);
        activeKiller = null;
      }

      const killResult = () => {
        try {
          if (typeof result.kill === 'function') result.kill();
          else if (result.child && !result.child.killed) result.child.kill();
        } catch {
          // ignore
        }
      };

      if (closed) {
        killResult();
        if (!res.headersSent && !res.writableEnded) {
          sendJson(res, 503, { error: 'Sunucu kapatılıyor.' });
        }
        return;
      }

      if (
        exitHandled ||
        (result.child && (result.child.exitCode !== null || result.child.signalCode !== null))
      ) {
        killResult();
        throw Object.assign(new Error('Spawned room already exited'), {
          statusCode: 503,
          publicMessage: 'Oda sunucusu başlatılırken kapandı.',
        });
      }

      const actualPort =
        Number.isInteger(result.port) && result.port > 0 && result.port <= 65535
          ? result.port
          : allocatedPort;
      const actualIp = normalizeIp(result.ip || '127.0.0.1');

      if (result.child && typeof result.child.once === 'function') {
        result.child.once('exit', onExit);
      }

      managed.set(code, {
        code,
        ip: actualIp,
        port: actualPort,
        isPrivate,
        child: result.child || null,
        kill: typeof result.kill === 'function' ? result.kill : null,
      });

      rooms.set(code, {
        code,
        name: roomName,
        host: hostName,
        ip: actualIp,
        port: actualPort,
        players: 0,
        max_players: 6,
        map_index: mapIndex,
        mode_index: modeIndex,
        state: 0,
        private: isPrivate,
        managed: true,
        seenAt: Date.now(),
      });

      sendJson(res, 201, {
        code,
        ws_path: `/ws/${code}`,
        port: actualPort,
      });
    } catch (err) {
      if (!res.headersSent && !res.writableEnded) {
        sendJson(res, err.statusCode || 503, {
          error: err.publicMessage || 'Oda başlatılamadı. Lütfen tekrar deneyin.',
        });
      }
    } finally {
      pendingSpawns -= 1;
      if (activeKiller) inFlightKillers.delete(activeKiller);
      if (code) inFlightCodes.delete(code);
      if (allocatedPort) inFlightPorts.delete(allocatedPort);
    }
  }

  function handleStaticRequest(req, res, urlPath) {
    let rel;
    try {
      rel = decodeURIComponent(urlPath);
    } catch {
      res.writeHead(400, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('400 Bad Request');
      return;
    }

    if (rel === '/' || rel === '') rel = '/index.html';
    const filePath = path.resolve(root, '.' + rel);
    const relativeToRoot = path.relative(root, filePath);

    if (
      relativeToRoot.startsWith('..') ||
      path.isAbsolute(relativeToRoot) ||
      !fs.existsSync(filePath) ||
      fs.statSync(filePath).isDirectory()
    ) {
      res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('404 Not Found');
      return;
    }

    const ext = path.extname(filePath).toLowerCase();
    const headers = {
      'Content-Type': MIME[ext] || 'application/octet-stream',
      'Cache-Control':
        ext === '.html' || rel.endsWith('worker.js') || ext === '.json'
          ? 'no-cache'
          : 'public, max-age=3600',
    };
    if (rel.endsWith('worker.js')) {
      headers['Service-Worker-Allowed'] = '/';
    }

    res.writeHead(200, headers);
    fs.createReadStream(filePath).pipe(res);
  }

  const server = http.createServer((req, res) => {
    const urlPath = (req.url || '/').split('?')[0];

    if (urlPath.startsWith('/api/')) {
      if (req.method === 'OPTIONS') {
        res.writeHead(204, API_CORS_HEADERS);
        res.end();
        return;
      }
      if (urlPath === '/api/health') {
        if (req.method !== 'GET') {
          sendJson(res, 405, { error: 'Bu uç nokta yalnızca GET isteği kabul eder.' });
          return;
        }
        sendJson(res, 200, {
          ok: true,
          can_create: canCreateRooms(),
          managed: managed.size,
          max_managed: maxManaged,
        });
        return;
      }
      if (urlPath === '/api/rooms') {
        if (req.method !== 'GET') {
          sendJson(res, 405, { error: 'Bu uç nokta yalnızca GET isteği kabul eder.' });
          return;
        }
        sendJson(res, 200, getPublicRoomsList());
        return;
      }
      if (urlPath === '/api/rooms/create') {
        handleCreateRoom(req, res).catch(() => {
          if (!res.headersSent) {
            sendJson(res, 500, { error: 'Beklenmeyen sunucu hatası.' });
          }
        });
        return;
      }
      sendJson(res, 404, { error: 'API uç noktası bulunamadı.' });
      return;
    }

    handleStaticRequest(req, res, urlPath);
  });

  server.on('upgrade', (req, clientSocket, head) => {
    const urlPath = (req.url || '/').split('?')[0];
    pruneRooms();

    const codeMatch = urlPath.match(/^\/ws\/([A-Za-z0-9]{2,8})\/?$/i);
    if (codeMatch) {
      const code = codeMatch[1].toUpperCase();
      const room = rooms.get(code);
      if (!room) {
        if (!clientSocket.destroyed) {
          clientSocket.write('HTTP/1.1 404 Not Found\r\n\r\n');
          clientSocket.end();
        }
        return;
      }
      proxyUpgradeSocket(req, clientSocket, head, room.ip, room.port);
      return;
    }

    if (urlPath === '/' || urlPath === '/ws' || urlPath === '/ws/') {
      const publicRooms = [...rooms.values()].filter((r) => r.private !== true);
      if (publicRooms.length === 1) {
        proxyUpgradeSocket(req, clientSocket, head, publicRooms[0].ip, publicRooms[0].port);
      } else {
        proxyUpgradeSocket(req, clientSocket, head, '127.0.0.1', defaultWsPort);
      }
      return;
    }

    if (!clientSocket.destroyed) {
      clientSocket.write('HTTP/1.1 404 Not Found\r\n\r\n');
      clientSocket.end();
    }
  });

  async function start() {
    await new Promise((resolve, reject) => {
      const onError = (err) => {
        server.off('listening', onListening);
        reject(err);
      };
      const onListening = () => {
        server.off('error', onError);
        const addr = server.address();
        boundHttpPort = typeof addr === 'object' && addr ? addr.port : port;
        resolve();
      };
      server.once('error', onError);
      server.once('listening', onListening);
      server.listen(port, host);
    });

    if (udpPort !== null && udpPort !== false) {
      const targetUdpPort = Number(udpPort);
      const sock = dgram.createSocket({ type: 'udp4', reuseAddr: true });
      sock.on('message', (msg, rinfo) => {
        ingestBeacon(msg.toString('utf8'), rinfo.address);
      });
      try {
        await new Promise((resolve, reject) => {
          const onErr = (err) => {
            sock.off('listening', onBind);
            try {
              sock.close();
            } catch {
              // ignore
            }
            reject(err);
          };
          const onBind = () => {
            sock.off('error', onErr);
            sock.on('error', () => {
              // keep server alive on transient UDP errors
            });
            boundUdpPort = sock.address().port;
            udpSocket = sock;
            resolve();
          };
          sock.once('error', onErr);
          sock.once('listening', onBind);
          sock.bind(targetUdpPort);
        });
      } catch (err) {
        try {
          sock.close();
        } catch {
          // ignore
        }
        udpSocket = null;
        boundUdpPort = null;
        if (err && (err.code === 'EADDRINUSE' || err.code === 'EACCES')) {
          console.warn(
            `UDP ${targetUdpPort} dinlenemedi — yalnizca sunucudan acilan odalar listelenecek.`,
          );
        } else {
          await close();
          throw err;
        }
      }
    }

    pruneTimer = setInterval(() => pruneRooms(), Math.max(1000, Math.floor(roomTtlMs / 2)));
    if (typeof pruneTimer.unref === 'function') pruneTimer.unref();

    return { port: boundHttpPort, udpPort: boundUdpPort };
  }

  async function close() {
    closed = true;
    if (pruneTimer) {
      clearInterval(pruneTimer);
      pruneTimer = null;
    }
    stopAllManaged();
    if (udpSocket) {
      const sock = udpSocket;
      udpSocket = null;
      boundUdpPort = null;
      await new Promise((resolve) => {
        try {
          sock.close(() => resolve());
        } catch {
          resolve();
        }
      });
    }
    if (server.listening) {
      await new Promise((resolve) => {
        server.close(() => resolve());
        if (typeof server.closeAllConnections === 'function') {
          server.closeAllConnections();
        }
      });
    }
  }

  return {
    server,
    rooms,
    managed,
    start,
    close,
    stopAllManaged,
    ingestBeacon,
    get udpSocket() {
      return udpSocket;
    },
    get boundUdpPort() {
      return boundUdpPort;
    },
  };
}

function isDirectCliRun() {
  if (!process.argv[1]) return false;
  const a = path.resolve(process.argv[1]);
  const b = path.resolve(__filename);
  return process.platform === 'win32' ? a.toLowerCase() === b.toLowerCase() : a === b;
}

if (isDirectCliRun()) {
  const root = path.resolve(process.argv[2] || 'build/web');
  const port = Number(process.argv[3] || 8080);
  const defaultWsPort = Number(process.argv[4] || 7777);
  const udpPort = Number(process.env.KAOS_UDP_PORT || DEFAULT_UDP_PORT);

  const pwa = createPwaServer({ root, port, defaultWsPort, udpPort });

  let shuttingDown = false;
  const shutdown = async () => {
    if (shuttingDown) return;
    shuttingDown = true;
    await pwa.close();
    process.exit(0);
  };
  process.on('SIGINT', shutdown);
  process.on('SIGTERM', shutdown);

  pwa
    .start()
    .then(({ port: httpPort, udpPort: listeningUdp }) => {
      console.log('KAOS ARENA PWA + Cok Odali WebSocket Koprusu hazir!');
      console.log(`  PC (tarayicida ac) : http://localhost:${httpPort}`);
      console.log(`  Oda dizini API     : http://localhost:${httpPort}/api/rooms`);
      console.log(
        `  UDP oda dinleyici  : ${listeningUdp !== null ? `0.0.0.0:${listeningUdp}` : 'kapali (port mesgul)'}`,
      );
      console.log(`  Varsayilan WS hedef: 127.0.0.1:${defaultWsPort}`);
      console.log('  Telefondan baglanmak icin pwa_telefon_baslat.bat kullanin.');
      console.log('Durdurmak icin Ctrl+C basin.');
    })
    .catch((err) => {
      console.error('Sunucu baslatilamadi:', err.message || err);
      process.exit(1);
    });
}
