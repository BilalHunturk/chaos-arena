import assert from 'node:assert/strict';
import dgram from 'node:dgram';
import { EventEmitter } from 'node:events';
import fs from 'node:fs';
import http from 'node:http';
import net from 'node:net';
import os from 'node:os';
import path from 'node:path';

import {
  buildGodotServerArgs,
  createPwaServer,
  parseServerReadyPort,
} from './serve_pwa.mjs';

const CODE_ALPHABET = 'ABCDEFGHJKMNPRSTUVYZ23456789';

function httpRequest({ port, method = 'GET', reqPath = '/', body = null, headers = {} }) {
  return new Promise((resolve, reject) => {
    const reqHeaders = { ...headers };
    let payload = null;
    if (body !== null) {
      payload = typeof body === 'string' ? Buffer.from(body, 'utf8') : body;
      reqHeaders['Content-Length'] = payload.length;
    }
    const req = http.request(
      { host: '127.0.0.1', port, method, path: reqPath, headers: reqHeaders },
      (res) => {
        const chunks = [];
        res.on('data', (c) => chunks.push(c));
        res.on('end', () => {
          const text = Buffer.concat(chunks).toString('utf8');
          let json = null;
          try {
            json = JSON.parse(text);
          } catch {
            json = null;
          }
          resolve({ status: res.statusCode, headers: res.headers, text, json });
        });
      },
    );
    req.on('error', reject);
    if (payload) req.write(payload);
    req.end();
  });
}

function sendUdpJson(port, obj) {
  return new Promise((resolve, reject) => {
    const sock = dgram.createSocket('udp4');
    const buf = Buffer.from(JSON.stringify(obj), 'utf8');
    sock.send(buf, port, '127.0.0.1', (err) => {
      sock.close();
      if (err) reject(err);
      else resolve();
    });
  });
}

function sendRawUpgrade(port, reqPath, followUpText = null, expectedEchoPrefix = 'ECHO:') {
  return new Promise((resolve, reject) => {
    const sock = net.connect(port, '127.0.0.1', () => {
      sock.write(
        `GET ${reqPath} HTTP/1.1\r\n` +
          `Host: 127.0.0.1:${port}\r\n` +
          `Upgrade: websocket\r\n` +
          `Connection: Upgrade\r\n` +
          `Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==\r\n` +
          `Sec-WebSocket-Version: 13\r\n\r\n`,
      );
    });
    let buffer = '';
    let sentFollowUp = false;
    const timer = setTimeout(() => {
      sock.destroy();
      reject(new Error(`Upgrade timeout for ${reqPath}; received so far: ${JSON.stringify(buffer)}`));
    }, 3000);

    sock.on('data', (chunk) => {
      buffer += chunk.toString('utf8');
      if (followUpText && !sentFollowUp && buffer.includes('\r\n\r\n')) {
        if (buffer.startsWith('HTTP/1.1 101')) {
          sentFollowUp = true;
          sock.write(followUpText);
        } else {
          clearTimeout(timer);
          sock.destroy();
          resolve(buffer);
        }
      } else if (followUpText && sentFollowUp && buffer.includes(`${expectedEchoPrefix}${followUpText}`)) {
        clearTimeout(timer);
        sock.destroy();
        resolve(buffer);
      } else if (!followUpText && buffer.includes('\r\n\r\n')) {
        clearTimeout(timer);
        sock.destroy();
        resolve(buffer);
      }
    });
    sock.on('end', () => {
      clearTimeout(timer);
      resolve(buffer);
    });
    sock.on('error', (err) => {
      clearTimeout(timer);
      reject(err);
    });
  });
}

function startMockWsEchoServer(prefix = 'ECHO:') {
  return new Promise((resolve, reject) => {
    const server = net.createServer((socket) => {
      let handshakeDone = false;
      let buf = '';
      socket.on('data', (chunk) => {
        const text = chunk.toString('utf8');
        if (!handshakeDone) {
          buf += text;
          const idx = buf.indexOf('\r\n\r\n');
          if (idx !== -1) {
            handshakeDone = true;
            socket.write(
              'HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n\r\n',
            );
            const rest = buf.slice(idx + 4);
            if (rest.length > 0) socket.write(`${prefix}${rest}`);
          }
        } else {
          socket.write(`${prefix}${text}`);
        }
      });
    });
    server.on('error', reject);
    server.listen(0, '127.0.0.1', () => {
      resolve({
        port: server.address().port,
        close: () => new Promise((r) => server.close(() => r())),
      });
    });
  });
}

function createFakeChild() {
  const child = new EventEmitter();
  child.stdout = new EventEmitter();
  child.stderr = new EventEmitter();
  child.stderr.resume = () => {};
  child.killed = false;
  child.exitCode = null;
  child.signalCode = null;
  child.killCalls = 0;
  child.kill = () => {
    child.killCalls += 1;
    if (!child.killed) {
      child.killed = true;
      child.signalCode = 'SIGTERM';
      queueMicrotask(() => child.emit('exit', null, 'SIGTERM'));
    }
    return true;
  };
  return child;
}

async function waitFor(predicate, timeoutMs = 2000, stepMs = 25) {
  const deadline = Date.now() + timeoutMs;
  while (Date.now() < deadline) {
    const val = await predicate();
    if (val) return val;
    await new Promise((r) => setTimeout(r, stepMs));
  }
  return null;
}

async function getUnreachablePort() {
  return new Promise((resolve, reject) => {
    const s = net.createServer();
    s.on('error', reject);
    s.listen(0, '127.0.0.1', () => {
      const p = s.address().port;
      s.close(() => resolve(p));
    });
  });
}

async function runTests() {
  // 0. Pure helper unit tests (parseServerReadyPort & buildGodotServerArgs)
  {
    assert.equal(parseServerReadyPort('noise line', 7780), null);
    assert.equal(parseServerReadyPort('KAOS_SERVER_READY port=7791 code=K7PR', 7780), 7791);
    assert.equal(parseServerReadyPort('KAOS_SERVER_READY code=K7PR', 7780), 7780);
    assert.equal(parseServerReadyPort('KAOS_SERVER_READY port=99999 code=K7PR', 7780), 7780);

    const pubArgs = buildGodotServerArgs({
      projectRoot: '/proj',
      port: 7780,
      code: 'ABCD',
      mapIndex: 1,
      modeIndex: 2,
      name: 'Meydan',
      isPrivate: false,
    });
    assert.ok(pubArgs.includes('--headless'));
    assert.ok(pubArgs.includes('--port=7780'));
    assert.ok(pubArgs.includes('--code=ABCD'));
    assert.ok(pubArgs.includes('--idle-exit=60'));
    assert.equal(pubArgs.includes('--private'), false);

    const prvArgs = buildGodotServerArgs({
      projectRoot: '/proj',
      port: 7781,
      code: 'WXYZ',
      mapIndex: 0,
      modeIndex: 0,
      name: 'Gizli',
      isPrivate: true,
    });
    assert.equal(prvArgs.includes('--private'), true);
    console.log('  PASS: parseServerReadyPort & buildGodotServerArgs');
  }

  const tmpRoot = fs.mkdtempSync(path.join(os.tmpdir(), 'kaos-pwa-test-'));
  fs.writeFileSync(path.join(tmpRoot, 'index.html'), '<!doctype html><title>Kaos</title>');
  fs.writeFileSync(path.join(tmpRoot, 'index.service.worker.js'), '// sw');

  const roomEcho = await startMockWsEchoServer('ECHO_ROOM:');
  const defaultEcho = await startMockWsEchoServer('ECHO_DEFAULT:');
  assert.notEqual(roomEcho.port, defaultEcho.port);

  const spawnedExits = new Map();
  let nextStubPort = 19100;

  const pwa = createPwaServer({
    root: tmpRoot,
    host: '127.0.0.1',
    port: 0,
    udpPort: 0,
    defaultWsPort: defaultEcho.port,
    maxManaged: 4,
    spawnRoom: async ({ code, port, onExit }) => {
      const assignedPort = port || nextStubPort++;
      spawnedExits.set(code, onExit);
      return {
        ip: '127.0.0.1',
        port: assignedPort,
        kill: () => {
          const fn = spawnedExits.get(code);
          if (fn) {
            spawnedExits.delete(code);
            fn();
          }
        },
      };
    },
  });

  try {
    const { port, udpPort } = await pwa.start();
    assert.ok(port > 0, 'HTTP server bound to ephemeral port');
    assert.ok(udpPort > 0, 'UDP listener bound to ephemeral port');

    // 1. GET /api/health
    {
      const res = await httpRequest({ port, reqPath: '/api/health' });
      assert.equal(res.status, 200);
      assert.equal(res.headers['access-control-allow-origin'], '*');
      assert.ok((res.headers['cache-control'] || '').includes('no-cache'));
      assert.ok(
        (res.headers['cache-control'] || '').includes('no-transform'),
        'Proxies (Cloudflare) must not gzip API responses; Godot web double-decompresses them',
      );
      assert.deepEqual(res.json, {
        ok: true,
        can_create: true,
        managed: 0,
        max_managed: 4,
      });
      console.log('  PASS: GET /api/health');
    }

    // 2. Static PWA serving & traversal guard
    {
      const idx = await httpRequest({ port, reqPath: '/' });
      assert.equal(idx.status, 200);
      assert.equal(idx.headers['content-type'], 'text/html; charset=utf-8');
      assert.equal(idx.headers['cache-control'], 'no-cache');

      const sw = await httpRequest({ port, reqPath: '/index.service.worker.js' });
      assert.equal(sw.status, 200);
      assert.equal(sw.headers['service-worker-allowed'], '/');
      assert.equal(sw.headers['cache-control'], 'no-cache');

      const trav = await httpRequest({ port, reqPath: '/..%2fpackage.json' });
      assert.equal(trav.status, 404);
      console.log('  PASS: Static PWA serving & path traversal guard');
    }

    // 3. UDP public + private beacons, /api/rooms exclusion, /ws/<CODE> proxy, and / fallback isolation
    {
      // With ONLY a private room registered, / MUST fall back to defaultWsPort (NOT the private room!)
      await sendUdpJson(udpPort, {
        proto: 'kaos_room_v1',
        code: 'PRV2',
        name: 'Gizli Oda',
        host: 'Veli',
        port: roomEcho.port,
        players: 1,
        max_players: 6,
        map_index: 0,
        mode_index: 1,
        state: 0,
        private: true,
      });
      await waitFor(() => pwa.rooms.has('PRV2'));

      const rootWithOnlyPrivate = await sendRawUpgrade(port, '/', 'only-private', 'ECHO_DEFAULT:');
      assert.ok(rootWithOnlyPrivate.startsWith('HTTP/1.1 101 Switching Protocols'));
      assert.ok(
        rootWithOnlyPrivate.includes('ECHO_DEFAULT:only-private'),
        `Expected / to route to defaultWsPort when only private room exists, got: ${rootWithOnlyPrivate}`,
      );

      // Now register a public room on roomEcho.port
      await sendUdpJson(udpPort, {
        proto: 'kaos_room_v1',
        code: 'PUB1',
        name: 'Açık Meydan',
        host: 'Ali',
        port: roomEcho.port,
        players: 2,
        max_players: 6,
        map_index: 1,
        mode_index: 0,
        state: 0,
        private: false,
      });

      const list = await waitFor(async () => {
        const res = await httpRequest({ port, reqPath: '/api/rooms' });
        return res.status === 200 && Array.isArray(res.json) && res.json.length > 0 ? res : null;
      });
      assert.ok(list, 'Public UDP room appeared in GET /api/rooms');
      assert.equal(list.headers['access-control-allow-origin'], '*');
      assert.ok((list.headers['cache-control'] || '').includes('no-cache'));
      assert.equal(list.json.length, 1, 'Only public room is listed');
      assert.equal(list.json[0].code, 'PUB1');
      assert.equal(list.json[0].name, 'Açık Meydan');
      assert.equal(list.json[0].ws_path, '/ws/PUB1');
      assert.equal(
        list.json.some((r) => r.code === 'PRV2'),
        false,
        'Private room PRV2 must never appear in GET /api/rooms',
      );

      // Upgrade to private room /ws/PRV2 succeeds and tunnels TCP to roomEcho
      const prvResp = await sendRawUpgrade(port, '/ws/PRV2', 'gizli-mesaj', 'ECHO_ROOM:');
      assert.ok(prvResp.startsWith('HTTP/1.1 101 Switching Protocols'), `Expected 101 for /ws/PRV2, got: ${prvResp}`);
      assert.ok(prvResp.includes('ECHO_ROOM:gizli-mesaj'), `Expected echoed TCP payload, got: ${prvResp}`);

      // Case-insensitive lookup /ws/prv2 also routes
      const prvLower = await sendRawUpgrade(port, '/ws/prv2', 'kucuk-harf', 'ECHO_ROOM:');
      assert.ok(prvLower.startsWith('HTTP/1.1 101 Switching Protocols'));
      assert.ok(prvLower.includes('ECHO_ROOM:kucuk-harf'));

      // Unknown room /ws/NOPE receives 404
      const nopeResp = await sendRawUpgrade(port, '/ws/NOPE');
      assert.ok(nopeResp.startsWith('HTTP/1.1 404'), `Expected 404 for /ws/NOPE, got: ${nopeResp}`);

      // Fallback / now routes to sole active public room (roomEcho, NOT defaultEcho)
      const rootUpgrade = await sendRawUpgrade(port, '/', 'fallback-room', 'ECHO_ROOM:');
      assert.ok(rootUpgrade.startsWith('HTTP/1.1 101 Switching Protocols'));
      assert.ok(
        rootUpgrade.includes('ECHO_ROOM:fallback-room'),
        `Expected / to route to sole public room, got: ${rootUpgrade}`,
      );

      // Unreachable upstream port returns 502 Bad Gateway cleanly
      const deadPort = await getUnreachablePort();
      await sendUdpJson(udpPort, {
        proto: 'kaos_room_v1',
        code: 'DEAD',
        name: 'Kapalı',
        port: deadPort,
        private: true,
      });
      await waitFor(() => pwa.rooms.has('DEAD'));
      const badGw = await sendRawUpgrade(port, '/ws/DEAD');
      assert.ok(badGw.startsWith('HTTP/1.1 502 Bad Gateway'), `Expected 502 for unreachable port, got: ${badGw}`);
      console.log('  PASS: UDP beacon filtering, private / isolation, /ws/<CODE> proxy & 502 flush');
    }

    // 4. POST /api/rooms/create validation & maxManaged limit
    {
      const badJson = await httpRequest({
        port,
        method: 'POST',
        reqPath: '/api/rooms/create',
        headers: { 'Content-Type': 'application/json' },
        body: '{gecersiz_json',
      });
      assert.equal(badJson.status, 400);
      assert.equal(typeof badJson.json?.error, 'string');
      assert.ok(badJson.json.error.length > 0);

      const tooLarge = await httpRequest({
        port,
        method: 'POST',
        reqPath: '/api/rooms/create',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ name: 'x'.repeat(9000) }),
      });
      assert.equal(tooLarge.status, 413);
      assert.equal(typeof tooLarge.json?.error, 'string');

      const createdCodes = new Set();
      for (let i = 0; i < 4; i++) {
        const res = await httpRequest({
          port,
          method: 'POST',
          reqPath: '/api/rooms/create',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            name: `Oda ${i + 1}`,
            map_index: i % 3,
            mode_index: i % 3,
            private: i === 3,
          }),
        });
        assert.equal(res.status, 201, `Create #${i + 1} should return 201, got ${res.status}: ${res.text}`);
        assert.equal(typeof res.json.code, 'string');
        assert.equal(res.json.code.length, 4);
        for (const ch of res.json.code) {
          assert.ok(CODE_ALPHABET.includes(ch), `Code char ${ch} must be in Turkish-friendly alphabet`);
        }
        assert.equal(createdCodes.has(res.json.code), false, 'Room codes must be unique');
        createdCodes.add(res.json.code);
        assert.equal(res.json.ws_path, `/ws/${res.json.code}`);
        assert.ok(Number.isInteger(res.json.port) && res.json.port > 0);
      }

      const healthFull = await httpRequest({ port, reqPath: '/api/health' });
      assert.equal(healthFull.json.managed, 4);

      const privateCode = [...createdCodes][3];
      const roomsAfterCreate = await httpRequest({ port, reqPath: '/api/rooms' });
      assert.equal(
        roomsAfterCreate.json.some((r) => r.code === privateCode),
        false,
        'Created private room must not appear in GET /api/rooms',
      );
      assert.equal(
        roomsAfterCreate.json.some((r) => r.code === [...createdCodes][0]),
        true,
        'Created public room should appear in GET /api/rooms',
      );

      // 5th room must return 429
      const fifth = await httpRequest({
        port,
        method: 'POST',
        reqPath: '/api/rooms/create',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ name: 'Fazla Oda' }),
      });
      assert.equal(fifth.status, 429);
      assert.equal(typeof fifth.json?.error, 'string');
      assert.ok(fifth.json.error.length > 0);

      // Simulate child exit -> managed count drops
      const firstCode = [...createdCodes][0];
      spawnedExits.get(firstCode)();
      const healthAfterExit = await httpRequest({ port, reqPath: '/api/health' });
      assert.equal(healthAfterExit.json.managed, 3);
      console.log('  PASS: POST /api/rooms/create validation, uniqueness, privacy & 429 cap');
    }
  } finally {
    await pwa.close();
    await roomEcho.close();
    await defaultEcho.close();
    fs.rmSync(tmpRoot, { recursive: true, force: true });
  }

  // 5. defaultSpawnRoom: fallback port parsing, premature/signal exit, and close() killing in-flight spawn
  {
    const fallbackEcho = await startMockWsEchoServer('ECHO_FALLBACK:');
    const tmpRootSpawn = fs.mkdtempSync(path.join(os.tmpdir(), 'kaos-pwa-spawn-'));
    const capturedArgs = [];
    let spawnMode = 'fallback_port';
    let inFlightChild = null;

    const pwaSpawn = createPwaServer({
      root: tmpRootSpawn,
      host: '127.0.0.1',
      port: 0,
      udpPort: 0,
      godotBin: process.execPath, // guaranteed existing binary path; intercepted by spawnFn
      spawnFn: (_bin, args) => {
        capturedArgs.push(args);
        const child = createFakeChild();
        if (spawnMode === 'fallback_port') {
          const codeArg = args.find((a) => a.startsWith('--code=')) || '--code=XXXX';
          queueMicrotask(() => {
            child.stdout.emit(
              'data',
              Buffer.from(`KAOS_SERVER_READY port=${fallbackEcho.port} ${codeArg.slice(2)}\n`),
            );
          });
        } else if (spawnMode === 'signal_exit_race') {
          // Emit ready AND immediately mark killed by signal before microtask resumes handleCreateRoom
          queueMicrotask(() => {
            child.stdout.emit('data', Buffer.from(`KAOS_SERVER_READY port=${fallbackEcho.port}\n`));
            child.signalCode = 'SIGTERM';
            child.emit('exit', null, 'SIGTERM');
          });
        } else if (spawnMode === 'hang_inflight') {
          inFlightChild = child;
        }
        return child;
      },
    });

    try {
      const { port } = await pwaSpawn.start();

      // 5a. KAOS_SERVER_READY fallback port overrides requested port and routes /ws/<CODE>
      const created = await httpRequest({
        port,
        method: 'POST',
        reqPath: '/api/rooms/create',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ name: 'Yedek Port', private: true, map_index: 2, mode_index: 1 }),
      });
      assert.equal(created.status, 201);
      assert.equal(created.json.port, fallbackEcho.port, 'Must adopt fallback port from KAOS_SERVER_READY');
      assert.ok(capturedArgs[0].includes('--private'), 'Private flag forwarded to Godot CLI');
      assert.ok(capturedArgs[0].includes('--map=2'));
      assert.ok(capturedArgs[0].includes('--mode=1'));

      const upgradeFallback = await sendRawUpgrade(
        port,
        created.json.ws_path,
        'fallback-ok',
        'ECHO_FALLBACK:',
      );
      assert.ok(upgradeFallback.startsWith('HTTP/1.1 101 Switching Protocols'));
      assert.ok(upgradeFallback.includes('ECHO_FALLBACK:fallback-ok'));

      // 5b. Signal exit race must NOT leak a managed slot
      spawnMode = 'signal_exit_race';
      const raced = await httpRequest({
        port,
        method: 'POST',
        reqPath: '/api/rooms/create',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ name: 'Sinyal Testi' }),
      });
      assert.equal(raced.status, 503);
      assert.equal(pwaSpawn.managed.size, 1, 'Only the first healthy room remains in managed');

      // 5c. close() kills an in-flight spawn and leaves zero leaked rooms
      spawnMode = 'hang_inflight';
      const pendingReq = httpRequest({
        port,
        method: 'POST',
        reqPath: '/api/rooms/create',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ name: 'Askida Kalan' }),
      }).catch(() => null);

      await waitFor(() => inFlightChild !== null);
      assert.ok(inFlightChild, 'In-flight child process should have been spawned');
      await pwaSpawn.close();
      await pendingReq;

      assert.ok(inFlightChild.killCalls >= 1, 'close() must kill in-flight spawned child');
      assert.equal(pwaSpawn.managed.size, 0, 'managed must be empty after close()');
      assert.equal(pwaSpawn.rooms.size, 0, 'rooms must be empty after close()');
      console.log('  PASS: defaultSpawnRoom fallback port, signal-exit guard & in-flight close() cleanup');
    } finally {
      await pwaSpawn.close();
      await fallbackEcho.close();
      fs.rmSync(tmpRootSpawn, { recursive: true, force: true });
    }
  }

  // 6. Beacon TTL expiry & malformed private flag rejection
  const tmpRootTtl = fs.mkdtempSync(path.join(os.tmpdir(), 'kaos-pwa-ttl-'));
  const pwaTtl = createPwaServer({
    root: tmpRootTtl,
    host: '127.0.0.1',
    port: 0,
    udpPort: 0,
    roomTtlMs: 80,
  });
  try {
    const { port, udpPort } = await pwaTtl.start();
    await sendUdpJson(udpPort, {
      proto: 'kaos_room_v1',
      code: 'BAD1',
      name: 'Bozuk',
      port: 7777,
      private: 'true',
    });
    await sendUdpJson(udpPort, {
      proto: 'kaos_room_v1',
      code: 'TTL1',
      name: 'Kısa Ömürlü',
      port: 7777,
      private: false,
    });
    const seen = await waitFor(async () => {
      const res = await httpRequest({ port, reqPath: '/api/rooms' });
      return res.json && res.json.some((r) => r.code === 'TTL1') ? res.json : null;
    });
    assert.ok(seen, 'TTL1 room should appear before expiry');
    assert.equal(
      seen.some((r) => r.code === 'BAD1'),
      false,
      'Non-boolean private beacon must be rejected',
    );
    await new Promise((r) => setTimeout(r, 120));
    const afterExpiry = await httpRequest({ port, reqPath: '/api/rooms' });
    assert.equal(afterExpiry.json.length, 0, 'Expired UDP room should be pruned after TTL');
    console.log('  PASS: UDP beacon TTL expiry & malformed private flag rejection');
  } finally {
    await pwaTtl.close();
    fs.rmSync(tmpRootTtl, { recursive: true, force: true });
  }

  // 7. Unavailable Godot binary -> can_create: false & POST /api/rooms/create returns 503
  const tmpRoot2 = fs.mkdtempSync(path.join(os.tmpdir(), 'kaos-pwa-nogodot-'));
  const pwaNoGodot = createPwaServer({
    root: tmpRoot2,
    host: '127.0.0.1',
    port: 0,
    udpPort: 0,
    godotBin: path.join(tmpRoot2, 'nonexistent_godot.exe'),
  });
  try {
    const { port } = await pwaNoGodot.start();
    const health = await httpRequest({ port, reqPath: '/api/health' });
    assert.equal(health.status, 200);
    assert.equal(health.json.can_create, false);

    const createRes = await httpRequest({
      port,
      method: 'POST',
      reqPath: '/api/rooms/create',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ name: 'Test' }),
    });
    assert.equal(createRes.status, 503);
    assert.equal(typeof createRes.json?.error, 'string');
    console.log('  PASS: 503 when Godot binary unavailable');
  } finally {
    await pwaNoGodot.close();
    fs.rmSync(tmpRoot2, { recursive: true, force: true });
  }

  // 8. UDP port contention (EADDRINUSE / EACCES) degrades gracefully and keeps HTTP + API alive
  {
    const tmpRootUdpBusy = fs.mkdtempSync(path.join(os.tmpdir(), 'kaos-pwa-udpbusy-'));
    const blocker = dgram.createSocket('udp4');
    const busyPort = await new Promise((resolve, reject) => {
      blocker.once('error', reject);
      blocker.bind({ port: 0, address: '0.0.0.0', exclusive: true }, () => {
        resolve(blocker.address().port);
      });
    });

    const warnings = [];
    const origWarn = console.warn;
    console.warn = (...args) => warnings.push(args.join(' '));

    const pwaBusy = createPwaServer({
      root: tmpRootUdpBusy,
      host: '127.0.0.1',
      port: 0,
      udpPort: busyPort,
      spawnRoom: async ({ port: p }) => ({ ip: '127.0.0.1', port: p, kill: () => {} }),
    });

    try {
      const started = await pwaBusy.start();
      assert.ok(started.port > 0, 'HTTP server must still bind when UDP port is busy');
      assert.equal(started.udpPort, null, 'start() must report udpPort === null on UDP contention');
      assert.equal(pwaBusy.boundUdpPort, null, 'boundUdpPort must be null on UDP contention');
      assert.equal(pwaBusy.udpSocket, null, 'udpSocket must be null on UDP contention');
      assert.ok(
        warnings.some((w) => w.includes(`UDP ${busyPort} dinlenemedi`)),
        `Expected Turkish UDP warning, got: ${JSON.stringify(warnings)}`,
      );

      const health = await httpRequest({ port: started.port, reqPath: '/api/health' });
      assert.equal(health.status, 200);
      assert.equal(health.json.ok, true);

      const roomsRes = await httpRequest({ port: started.port, reqPath: '/api/rooms' });
      assert.equal(roomsRes.status, 200);
      assert.deepEqual(roomsRes.json, []);

      const createRes = await httpRequest({
        port: started.port,
        method: 'POST',
        reqPath: '/api/rooms/create',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ name: 'UDP Mesgul Oda' }),
      });
      assert.equal(createRes.status, 201);
      console.log('  PASS: Graceful degradation on UDP port contention (EADDRINUSE/EACCES)');
    } finally {
      console.warn = origWarn;
      await pwaBusy.close();
      await new Promise((resolve) => blocker.close(() => resolve()));
      fs.rmSync(tmpRootUdpBusy, { recursive: true, force: true });
    }
  }

  console.log('ALL SERVE_PWA TESTS PASSED');
}

runTests().catch((err) => {
  console.error('TEST FAILED:', err);
  process.exit(1);
});
