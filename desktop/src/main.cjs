const { app, BrowserWindow, Menu, shell, globalShortcut } = require('electron');
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');

const MIME_TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.mjs': 'application/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.webp': 'image/webp',
  '.mp3': 'audio/mpeg',
  '.glb': 'model/gltf-binary',
  '.gltf': 'model/gltf+json',
  '.fbx': 'application/octet-stream',
};

let server = null;
let mainWindow = null;

function resolveDistDir() {
  const candidates = [
    path.join(process.resourcesPath || '', 'app-dist'),
    path.join(__dirname, '..', 'app-dist'),
    path.resolve(__dirname, '..', '..', 'game', 'dist'),
  ];
  for (const dir of candidates) {
    if (fs.existsSync(path.join(dir, 'index.html'))) {
      return dir;
    }
  }
  throw new Error('Could not find SVL app-dist bundle');
}

function startStaticServer(distDir) {
  const rootReal = path.resolve(distDir);
  return new Promise((resolve, reject) => {
    const srv = http.createServer((req, res) => {
      const urlPath = decodeURIComponent((req.url || '/').split('?')[0]);
      const rel = urlPath === '/' ? 'index.html' : urlPath.replace(/^\/+/, '');
      let full = path.resolve(rootReal, rel);

      if (!full.startsWith(rootReal)) {
        res.statusCode = 403;
        res.end('Forbidden');
        return;
      }

      if (!fs.existsSync(full) || fs.statSync(full).isDirectory()) {
        full = path.join(rootReal, 'index.html');
      }

      const ext = path.extname(full).toLowerCase();
      const mime = MIME_TYPES[ext] || 'application/octet-stream';
      const stat = fs.statSync(full);
      const total = stat.size;
      const range = req.headers.range;

      res.setHeader('Content-Type', mime);
      res.setHeader('Accept-Ranges', 'bytes');

      if (range) {
        const match = /^bytes=(\d*)-(\d*)$/.exec(range);
        if (match) {
          const start = match[1] ? parseInt(match[1], 10) : 0;
          const end = match[2] ? Math.min(total - 1, parseInt(match[2], 10)) : total - 1;
          if (start < total && end >= start) {
            res.statusCode = 206;
            res.setHeader('Content-Range', `bytes ${start}-${end}/${total}`);
            res.setHeader('Content-Length', end - start + 1);
            if (req.method === 'HEAD') {
              res.end();
              return;
            }
            fs.createReadStream(full, { start, end }).pipe(res);
            return;
          }
        }
      }

      res.statusCode = 200;
      res.setHeader('Content-Length', total);
      if (req.method === 'HEAD') {
        res.end();
        return;
      }
      fs.createReadStream(full).pipe(res);
    });

    srv.on('error', reject);
    srv.listen(0, '127.0.0.1', () => {
      const addr = srv.address();
      resolve({ server: srv, port: addr.port });
    });
  });
}

const gotLock = app.requestSingleInstanceLock();
if (!gotLock) {
  app.quit();
} else {
  app.on('second-instance', () => {
    if (mainWindow) {
      if (mainWindow.isMinimized()) mainWindow.restore();
      mainWindow.focus();
    }
  });

  const diagArg = process.argv.find((a) => a.startsWith('--svl-diag='));
  const diagDir = diagArg ? diagArg.slice('--svl-diag='.length) : null;
  function writeDiag(line) {
    if (!diagDir) return;
    try {
      fs.mkdirSync(diagDir, { recursive: true });
      fs.appendFileSync(path.join(diagDir, 'diag.log'), `[${new Date().toISOString()}] ${line}\n`);
    } catch {}
  }

  let serverBaseUrl = '';

  async function createMainWindow() {
    const distDir = resolveDistDir();
    writeDiag(`distDir=${distDir}`);
    if (!server) {
      const started = await startStaticServer(distDir);
      server = started.server;
      serverBaseUrl = `http://127.0.0.1:${started.port}/`;
    }
    const baseUrl = serverBaseUrl;
    writeDiag(`baseUrl=${baseUrl}`);

    const iconCandidates = [
      path.join(process.resourcesPath || '', 'icon.png'),
      path.join(__dirname, '..', 'build', 'icon.png'),
    ];
    const iconPath = iconCandidates.find((p) => fs.existsSync(p));
    const winOpts = {
      width: 1360,
      height: 840,
      minWidth: 960,
      minHeight: 620,
      show: false,
      backgroundColor: '#05060b',
      title: 'SVL // 秩序外叛逃 Out of Order Renegades',
      webPreferences: {
        contextIsolation: true,
        nodeIntegration: false,
        sandbox: true,
      },
    };
    if (iconPath) winOpts.icon = iconPath;
    mainWindow = new BrowserWindow(winOpts);

    mainWindow.webContents.on('console-message', (_e, level, message, line, sourceId) => {
      writeDiag(`console[${level}] ${sourceId}:${line} ${message}`);
    });
    mainWindow.webContents.on('did-fail-load', (_e, errorCode, errorDesc, validatedURL) => {
      writeDiag(`did-fail-load ${errorCode} ${errorDesc} ${validatedURL}`);
    });
    mainWindow.webContents.on('render-process-gone', (_e, details) => {
      writeDiag(`render-process-gone ${JSON.stringify(details)}`);
    });
    mainWindow.webContents.on('did-finish-load', async () => {
      writeDiag(`did-finish-load title="${mainWindow.getTitle()}"`);
      if (diagDir) {
        setTimeout(async () => {
          try {
            if (!mainWindow || mainWindow.isDestroyed()) return;
            const img = await mainWindow.webContents.capturePage();
            fs.writeFileSync(path.join(diagDir, 'capture.png'), img.toPNG());
            writeDiag(`captured screenshot bytes=${img.toPNG().length}`);
          } catch (err) {
            writeDiag(`capture err=${err?.message}`);
          }
        }, 1200);
      }
    });

    mainWindow.webContents.setWindowOpenHandler(({ url }) => {
      if (/^https?:\/\//i.test(url) && !url.startsWith(baseUrl)) {
        shell.openExternal(url).catch(() => {});
      }
      return { action: 'deny' };
    });

    mainWindow.webContents.on('will-navigate', (event, url) => {
      if (!url.startsWith(baseUrl)) {
        event.preventDefault();
        if (/^https?:\/\//i.test(url)) {
          shell.openExternal(url).catch(() => {});
        }
      }
    });

    mainWindow.once('ready-to-show', () => {
      writeDiag('ready-to-show');
      mainWindow.show();
    });

    mainWindow.on('closed', () => {
      mainWindow = null;
    });

    await mainWindow.loadURL(baseUrl);
  }

  app.on('child-process-gone', (_e, details) => {
    writeDiag(`child-process-gone ${JSON.stringify(details)}`);
  });

  app.whenReady().then(async () => {
    Menu.setApplicationMenu(null);
    await createMainWindow();

    app.on('activate', () => {
      if (BrowserWindow.getAllWindows().length === 0) {
        createMainWindow().catch(() => {});
      }
    });
  });

  app.on('browser-window-focus', () => {
    globalShortcut.register('F11', () => {
      if (mainWindow) mainWindow.setFullScreen(!mainWindow.isFullScreen());
    });
  });

  app.on('browser-window-blur', () => {
    globalShortcut.unregisterAll();
  });

  app.on('window-all-closed', () => {
    if (server) {
      try { server.close(); } catch {}
      server = null;
    }
    if (process.platform !== 'darwin') {
      app.quit();
    }
  });
}
