import http from 'node:http';
import net from 'node:net';
import fs from 'node:fs';
import path from 'node:path';

const root = path.resolve(process.argv[2] || 'build/web');
const port = Number(process.argv[3] || 8080);
const wsTargetPort = Number(process.argv[4] || 7777);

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

const server = http.createServer((req, res) => {
  const urlPath = (req.url || '/').split('?')[0];
  let rel = decodeURIComponent(urlPath);
  if (rel === '/' || rel === '') rel = '/index.html';
  const filePath = path.resolve(root, '.' + rel);

  if (!filePath.startsWith(root) || !fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) {
    res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('404 Not Found');
    return;
  }

  const ext = path.extname(filePath).toLowerCase();
  const headers = {
    'Content-Type': MIME[ext] || 'application/octet-stream',
    'Cache-Control': ext === '.html' || rel.endsWith('worker.js') || ext === '.json'
      ? 'no-cache'
      : 'public, max-age=3600',
  };
  if (rel.endsWith('worker.js')) {
    headers['Service-Worker-Allowed'] = '/';
  }

  res.writeHead(200, headers);
  fs.createReadStream(filePath).pipe(res);
});

// Tek tünelde hem PWA (HTTPS) hem Oyun Sunucusu (WSS -> 127.0.0.1:7777) köprüsü!
server.on('upgrade', (req, clientSocket, head) => {
  const upstream = net.connect(wsTargetPort, '127.0.0.1', () => {
    let rawReq = `${req.method} ${req.url || '/'} HTTP/${req.httpVersion}\r\n`;
    for (let i = 0; i < req.rawHeaders.length; i += 2) {
      const k = req.rawHeaders[i];
      const v = k.toLowerCase() === 'host' ? `127.0.0.1:${wsTargetPort}` : req.rawHeaders[i + 1];
      rawReq += `${k}: ${v}\r\n`;
    }
    rawReq += '\r\n';
    upstream.write(rawReq);
    if (head && head.length) upstream.write(head);
    upstream.pipe(clientSocket);
    clientSocket.pipe(upstream);
  });
  const cleanup = () => {
    if (!clientSocket.destroyed) clientSocket.destroy();
    if (!upstream.destroyed) upstream.destroy();
  };
  upstream.on('error', () => {
    if (!clientSocket.destroyed) clientSocket.write('HTTP/1.1 502 Bad Gateway\r\n\r\n');
    cleanup();
  });
  clientSocket.on('error', cleanup);
});

server.listen(port, '0.0.0.0', () => {
  console.log(`KAOS ARENA PWA + WebSocket Koprusu hazir!`);
  console.log(`  PC (tarayicida ac): http://localhost:${port}`);
  console.log(`  WebSocket koprusu : wss://<tunel-adresi>  -->  127.0.0.1:${wsTargetPort}`);
  console.log(`  Telefondan baglanmak icin pwa_telefon_baslat.bat kullanin.`);
  console.log('Durdurmak icin Ctrl+C basin.');
});
