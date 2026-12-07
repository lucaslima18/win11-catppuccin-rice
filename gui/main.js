// ============================================================
//  win11-catppuccin.exe - graphical installer (Electron main process)
//  Runs install.ps1 / uninstall.ps1 from the repo folder in Windows
//  PowerShell 5.1, streams their output to the window and answers
//  their prompts (Read-Host) through stdin.
//  The .exe asks for administrator rights (see package.json > build),
//  so the scripts run elevated, like with win11-catppuccin-tui.exe.
// ============================================================
const { app, BrowserWindow, ipcMain, shell, clipboard } = require('electron');
const { spawn } = require('child_process');
const fs = require('fs');
const path = require('path');

// The portable .exe unpacks itself to a temp folder; PORTABLE_EXECUTABLE_DIR is
// where the .exe really is (the repo root). In development (npm start) the repo
// root is the parent of the gui folder.
const ROOT = process.env.PORTABLE_EXECUTABLE_DIR || path.resolve(__dirname, '..');
const POWERSHELL = path.join(process.env.SystemRoot || 'C:\\Windows',
  'System32', 'WindowsPowerShell', 'v1.0', 'powershell.exe');

let win = null;
let child = null;

function createWindow() {
  const icon = path.join(ROOT, 'launcher', 'icon.ico');
  win = new BrowserWindow({
    width: 1040,
    height: 720,
    minWidth: 860,
    minHeight: 600,
    backgroundColor: '#1e1e2e',
    title: 'Win11 Catppuccin',
    icon: fs.existsSync(icon) ? icon : undefined,
    titleBarStyle: 'hidden',
    titleBarOverlay: { color: '#181825', symbolColor: '#cdd6f4', height: 38 },
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      contextIsolation: true,
      nodeIntegration: false,
      sandbox: true,
    },
  });
  win.setMenu(null);
  win.loadFile(path.join(__dirname, 'renderer', 'index.html'));
}

function send(channel, data) {
  if (win && !win.isDestroyed()) win.webContents.send(channel, data);
}

// What install.ps1 recorded in state.json (null when the rice is not installed)
function readState() {
  try {
    return JSON.parse(fs.readFileSync(path.join(ROOT, 'state.json'), 'utf8'));
  } catch {
    return null;
  }
}

ipcMain.handle('info', () => ({
  root: ROOT,
  scriptsFound: fs.existsSync(path.join(ROOT, 'install.ps1')) && fs.existsSync(path.join(ROOT, 'uninstall.ps1')),
  state: readState(),
  version: app.getVersion(),
}));

ipcMain.handle('run', (_event, { script, args = [] }) => {
  if (child) return { ok: false, error: 'Something is already running.' };
  if (!['install.ps1', 'uninstall.ps1'].includes(script)) return { ok: false, error: 'Unknown script.' };
  const allowed = ['-KeepPackages', '-AllPackages', '-Force'];
  const safeArgs = args.filter((a) => allowed.includes(a));

  // UTF-8 output so the logo, emojis and accents arrive intact;
  // RICE_UI tells the scripts the window draws its own logo.
  const file = path.join(ROOT, script).replace(/'/g, "''");
  const command = `[Console]::OutputEncoding = [System.Text.Encoding]::UTF8; ` +
    `& '${file}' ${safeArgs.join(' ')}; exit $LASTEXITCODE`;
  child = spawn(POWERSHELL, ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', command], {
    cwd: ROOT,
    env: { ...process.env, RICE_UI: '1' },
    windowsHide: true,
  });

  // Number of steps ("Step '...'" lines) for the progress bar; some are skipped at
  // run time, so the window treats it as an upper bound
  let steps = 0;
  try {
    steps = fs.readFileSync(path.join(ROOT, script), 'utf8').split('\n')
      .filter((line) => /^\s*Step\s/.test(line)).length;
  } catch { /* no progress estimate */ }

  child.stdout.setEncoding('utf8');
  child.stderr.setEncoding('utf8');
  child.stdout.on('data', (text) => send('output', { text }));
  child.stderr.on('data', (text) => send('output', { text, error: true }));
  child.on('error', (err) => {
    send('output', { text: `\nCould not start PowerShell: ${err.message}\n`, error: true });
  });
  child.on('close', (code) => {
    child = null;
    send('done', { code, state: readState() });
  });
  return { ok: true, steps };
});

ipcMain.handle('copy', (_event, text) => {
  clipboard.writeText(String(text));
  return true;
});

// Answers a Read-Host prompt
ipcMain.handle('answer', (_event, text) => {
  if (!child) return false;
  child.stdin.write(`${text}\r\n`);
  return true;
});

ipcMain.handle('stop', () => {
  if (!child) return false;
  // Kill the whole tree: choco and its installers run as child processes
  spawn('taskkill', ['/pid', String(child.pid), '/T', '/F'], { windowsHide: true });
  return true;
});

ipcMain.handle('open', (_event, what) => {
  const targets = {
    logs: path.join(ROOT, 'logs'),
    folder: ROOT,
    readme: 'https://github.com/lucaslima18/win11-catppuccin-rice#readme',
  };
  const target = targets[what];
  if (!target) return;
  if (target.startsWith('https://')) shell.openExternal(target);
  else shell.openPath(target);
});

app.whenReady().then(createWindow);
app.on('window-all-closed', () => {
  if (child) spawn('taskkill', ['/pid', String(child.pid), '/T', '/F'], { windowsHide: true });
  app.quit();
});
