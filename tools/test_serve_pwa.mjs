import assert from 'node:assert/strict';
import dgram from 'node:dgram';
import fs from 'node:fs';
import http from 'node:http';
import net from 'node:net';
import os from 'node:os';
import path from 'node:path';

import { createPwaServer } from './serve_pwa.mjs';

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

function sendRawUpgrade(port, reqPath, followUpText = null) {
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
      } else if (followUpText && sentFollowUp && buffer.includes(`ECHO:${followUpText}`)) {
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

function startMockWsEchoServer() {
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
            if (rest.length > 0) socket.write(`ECHO:${rest}`);
          }
        } else {
          socket.write(`ECHO:${text}`);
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

async function waitFor(predicate, timeoutMs = 2000, stepMs = 25) {
  const deadline = Date.now() + timeoutMs;
  while (Date.now() < deadline) {
    const val = await predicate();
    if (val) return val;
    await new Promise((r) => setTimeout(r, stepMs));
  }
  return null;
}

async function runTests() {
  const tmpRoot = fs.mkdtempSync(path.join(os.tmpdir(), 'kaos-pwa-test-'));
  fs.writeFileSync(path.join(tmpRoot, 'index.html'), '<!doctype html><title>Kaos</title>');
  fs.writeFileSync(path.join(tmpRoot, 'index.service.worker.js'), '// sw');

  const mockEcho = await startMockWsEchoServer();
  const spawnedExits = new Map();
  let nextStubPort = 19100;

  const pwa = createPwaServer({
    root: tmpRoot,
    host: '127.0.0.1',
    port: 0,
    udpPort: 0,
    defaultWsPort: mockEcho.port,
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

    // 3. UDP public + private beacons, /api/rooms exclusion, and /ws/<CODE> proxy
    {
      await sendUdpJson(udpPort, {
        proto: 'kaos_room_v1',
        code: 'PUB1',
        name: 'Açık Meydan',
        host: 'Ali',
        port: mockEcho.port,
        players: 2,
        max_players: 6,
        map_index: 1,
        mode_index: 0,
        state: 0,
        private: false,
      });
      await sendUdpJson(udpPort, {
        proto: 'kaos_room_v1',
        code: 'PRV2',
        name: 'Gizli Oda',
        host: 'Veli',
        port: mockEcho.port,
        players: 1,
        max_players: 6,
        map_index: 0,
        mode_index: 1,
        state: 0,
        private: true,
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

      // Upgrade to private room /ws/PRV2 succeeds and tunnels TCP
      const prvResp = await sendRawUpgrade(port, '/ws/PRV2', 'gizli-mesaj');
      assert.ok(prvResp.startsWith('HTTP/1.1 101 Switching Protocols'), `Expected 101 for /ws/PRV2, got: ${prvResp}`);
      assert.ok(prvResp.includes('ECHO:gizli-mesaj'), `Expected echoed TCP payload, got: ${prvResp}`);

      // Case-insensitive lookup /ws/prv2 also routes
      const prvLower = await sendRawUpgrade(port, '/ws/prv2', 'kucuk-harf');
      assert.ok(prvLower.startsWith('HTTP/1.1 101 Switching Protocols'));
      assert.ok(prvLower.includes('ECHO:kucuk-harf'));

      // Unknown room /ws/NOPE receives 404
      const nopeResp = await sendRawUpgrade(port, '/ws/NOPE');
      assert.ok(nopeResp.startsWith('HTTP/1.1 404'), `Expected 404 for /ws/NOPE, got: ${nopeResp}`);

      // Fallback / routes to sole active public room
      const rootUpgrade = await sendRawUpgrade(port, '/', 'fallback-test');
      assert.ok(rootUpgrade.startsWith('HTTP/1.1 101 Switching Protocols'));
      assert.ok(rootUpgrade.includes('ECHO:fallback-test'));
      console.log('  PASS: UDP beacon filtering & /ws/<CODE> TCP upgrade proxy');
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

      // 4th room was private -> must NOT appear in /api/rooms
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

      // Simulate child exit -> managed count drops and creation succeeds again
      const firstCode = [...createdCodes][0];
      spawnedExits.get(firstCode)();
      const healthAfterExit = await httpRequest({ port, reqPath: '/api/health' });
      assert.equal(healthAfterExit.json.managed, 3);
      console.log('  PASS: POST /api/rooms/create validation, uniqueness, privacy & 429 cap');
    }
  } finally {
    await pwa.close();
    await mockEcho.close();
    fs.rmSync(tmpRoot, { recursive: true, force: true });
  }

  // 5. Beacon TTL expiry & malformed private flag rejection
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
    // Malformed private flag (non-boolean) must be ignored fail-closed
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

  // 6. Unavailable Godot binary -> can_create: false & POST /api/rooms/create returns 503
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

  console.log('ALL SERVE_PWA TESTS PASSED');
}

runTests().catch((err) => {
  console.error('TEST FAILED:', err);
  process.exit(1);
});
