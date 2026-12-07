// Window logic: buttons, live script output and answers to the script prompts
const $ = (id) => document.getElementById(id);
const consoleEl = $('console');

// --- Logo: same block letters and Mocha gradient as lib/banner.ps1 -----------
const LOGO = [
  ['#cba6f7', ' ██████╗ █████╗ ████████╗██████╗ ██████╗ ██╗   ██╗ ██████╗ ██████╗██╗███╗   ██╗'],
  ['#b4befe', '██╔════╝██╔══██╗╚══██╔══╝██╔══██╗██╔══██╗██║   ██║██╔════╝██╔════╝██║████╗  ██║'],
  ['#89b4fa', '██║     ███████║   ██║   ██████╔╝██████╔╝██║   ██║██║     ██║     ██║██╔██╗ ██║'],
  ['#74c7ec', '██║     ██╔══██║   ██║   ██╔═══╝ ██╔═══╝ ██║   ██║██║     ██║     ██║██║╚██╗██║'],
  ['#89dceb', '╚██████╗██║  ██║   ██║   ██║     ██║     ╚██████╔╝╚██████╗╚██████╗██║██║ ╚████║'],
  ['#94e2d5', ' ╚═════╝╚═╝  ╚═╝   ╚═╝   ╚═╝     ╚═╝      ╚═════╝  ╚═════╝ ╚═════╝╚═╝╚═╝  ╚═══╝'],
  ['#f5c2e7', '███╗   ███╗ ██████╗  ██████╗██╗  ██╗ █████╗   ██████╗ ██╗ ██████╗███████╗'],
  ['#f38ba8', '████╗ ████║██╔═══██╗██╔════╝██║  ██║██╔══██╗  ██╔══██╗██║██╔════╝██╔════╝'],
  ['#eba0ac', '██╔████╔██║██║   ██║██║     ███████║███████║  ██████╔╝██║██║     █████╗'],
  ['#fab387', '██║╚██╔╝██║██║   ██║██║     ██╔══██║██╔══██║  ██╔══██╗██║██║     ██╔══╝'],
  ['#f9e2af', '██║ ╚═╝ ██║╚██████╔╝╚██████╗██║  ██║██║  ██║  ██║  ██║██║╚██████╗███████╗'],
  ['#a6e3a1', '╚═╝     ╚═╝ ╚═════╝  ╚═════╝╚═╝  ╚═╝╚═╝  ╚═╝  ╚═╝  ╚═╝╚═╝ ╚═════╝╚══════╝'],
];
for (const [color, row] of LOGO) {
  const line = document.createElement('div');
  line.textContent = row;
  line.style.color = color;
  $('logo').appendChild(line);
}

// --- Output ------------------------------------------------------------------
// The scripts write plain lines ("[ok] ...", "[!] ...", "==> ...") and, for the
// credits, 24-bit ANSI colors. Lines are colored by their marker; ANSI colors
// are turned into spans. A question arrives as a "::prompt::<text>" line
// (Read-Answer in lib/common.ps1) and opens the answer bar.
let pending = '';          // text after the last newline
let promptText = '';       // the question waiting for an answer
let echo = null;           // PowerShell echoes the piped answer: drop that line

const ANSI = /\x1b\[([0-9;]*)m/g;

function lineClass(line) {
  if (/^\s*==>/.test(line)) return 'l-step';
  if (/^\s*\[ok\]/.test(line)) return 'l-ok';
  if (/^\s*\[!\]/.test(line)) return 'l-warn';
  if (/^\s*\[x\]/.test(line)) return 'l-err';
  if (/^ {6}\S/.test(line) || /^\s*(Log:|See the log)/.test(line)) return 'l-dim';
  return '';
}

function appendAnsi(parent, text) {
  let style = {};
  let last = 0;
  const flush = (chunk) => {
    if (!chunk) return;
    const span = document.createElement('span');
    span.textContent = chunk;
    if (style.color) span.style.color = style.color;
    if (style.bold) span.style.fontWeight = '700';
    if (style.italic) span.style.fontStyle = 'italic';
    parent.appendChild(span);
  };
  text.replace(ANSI, (match, codes, index) => {
    flush(text.slice(last, index));
    last = index + match.length;
    const parts = codes.split(';').map(Number);
    for (let i = 0; i < parts.length; i++) {
      const c = parts[i];
      if (c === 0 || codes === '') style = {};
      else if (c === 1) style.bold = true;
      else if (c === 3) style.italic = true;
      else if (c === 38 && parts[i + 1] === 2) {
        style.color = `rgb(${parts[i + 2]}, ${parts[i + 3]}, ${parts[i + 4]})`;
        i += 4;
      }
    }
    return match;
  });
  flush(text.slice(last));
}

function writeLine(line, error) {
  const div = document.createElement('div');
  const cls = error ? 'l-err' : lineClass(line.replace(ANSI, ''));
  if (cls) div.className = cls;
  appendAnsi(div, line.length ? line : ' ');
  consoleEl.appendChild(div);
}

function write(text, error = false) {
  const atBottom = consoleEl.scrollHeight - consoleEl.scrollTop - consoleEl.clientHeight < 40;
  const lines = (pending + text.replace(/\r/g, '')).split('\n');
  pending = lines.pop();
  for (const line of lines) {
    if (echo !== null && line.trim() === echo.trim()) { echo = null; continue; }
    const prompt = line.match(/^::prompt::(.*)$/);
    if (prompt) { showPrompt(prompt[1]); continue; }
    const step = line.replace(ANSI, '').match(/^\s*==>\s*(.+)$/);
    if (step) progressStep(step[1].trim());
    writeLine(line, error);
  }
  if (atBottom) consoleEl.scrollTop = consoleEl.scrollHeight;
}

function showPrompt(text) {
  promptText = text;
  $('prompt-text').textContent = text;
  $('prompt').hidden = false;
  $('prompt-input').value = '';
  $('prompt-input').focus();
  consoleEl.scrollTop = consoleEl.scrollHeight;
}

function hidePrompt() { $('prompt').hidden = true; }

async function answer(text) {
  const div = document.createElement('div');
  div.className = 'l-warn';
  div.textContent = `${promptText}  > ${text || '(Enter)'}`;
  consoleEl.appendChild(div);
  echo = text;
  hidePrompt();
  await window.rice.answer(text);
}

// --- Progress bar ------------------------------------------------------------
// Each "==> step" line moves the bar. The total comes from the number of Step
// calls in the script; some steps are skipped, so the bar stops short of 100%
// until the script really ends.
let totalSteps = 0;
let stepsSeen = 0;

function setProgress(pct, label, state = 'running') {
  $('progress-fill').style.width = `${pct}%`;
  $('progress-pct').textContent = `${Math.round(pct)}%`;
  if (label !== undefined) $('progress-step').textContent = label;
  $('progress').className = `progress ${state}`;
}

function progressStep(name) {
  stepsSeen++;
  const pct = totalSteps ? Math.min(97, ((stepsSeen - 0.5) / totalSteps) * 100) : 50;
  setProgress(pct, totalSteps ? `Step ${Math.min(stepsSeen, totalSteps)} of ${totalSteps}: ${name}` : name);
}

// --- Collapsible live log ----------------------------------------------------
function setCollapsed(collapsed) {
  $('console').parentElement.classList.toggle('collapsed', collapsed);
  $('btn-toggle').setAttribute('aria-expanded', String(!collapsed));
  localStorage.setItem('logCollapsed', collapsed ? '1' : '0');
  if (!collapsed) consoleEl.scrollTop = consoleEl.scrollHeight;
}
$('btn-toggle').onclick = () => setCollapsed($('btn-toggle').getAttribute('aria-expanded') === 'true');
setCollapsed(localStorage.getItem('logCollapsed') === '1');

$('btn-copy').onclick = async () => {
  await window.rice.copy(consoleEl.innerText);
  const b = $('btn-copy');
  b.textContent = 'Copied!';
  setTimeout(() => { b.textContent = 'Copy'; }, 1400);
};

// --- Running the scripts -----------------------------------------------------
let running = false;

function setRunning(isRunning, title) {
  running = isRunning;
  $('btn-install').disabled = isRunning;
  $('btn-uninstall').disabled = isRunning;
  $('btn-stop').hidden = !isRunning;
  const t = $('console-title');
  t.textContent = title;
  t.className = 'console-title' + (isRunning ? ' running' : '');
}

async function run(script, args, title) {
  consoleEl.textContent = '';
  pending = '';
  stepsSeen = 0;
  totalSteps = 0;
  setProgress(0, 'Starting…');
  setRunning(true, title);
  const res = await window.rice.run(script, args);
  if (!res.ok) {
    writeLine(res.error, true);
    setRunning(false, 'Output');
    setProgress(0, res.error, 'fail');
    return;
  }
  totalSteps = res.steps || 0;
}

window.rice.onOutput(({ text, error }) => write(text, error));
window.rice.onDone(({ code, state }) => {
  if (pending) { writeLine(pending); pending = ''; }
  hidePrompt();
  setRunning(false, code === 0 ? 'Finished' : `Finished with errors (exit code ${code})`);
  $('console-title').classList.add(code === 0 ? 'ok' : 'fail');
  setProgress(100, code === 0 ? 'Done' : `Stopped with errors (exit code ${code}). Open the log for details.`,
    code === 0 ? 'ok' : 'fail');
  showState(state);
});

function confirmDialog(title, text) {
  return new Promise((resolve) => {
    const dlg = $('confirm');
    $('confirm-title').textContent = title;
    $('confirm-text').textContent = text;
    const done = (value) => { dlg.close(); resolve(value); };
    $('confirm-yes').onclick = () => done(true);
    $('confirm-no').onclick = () => done(false);
    dlg.oncancel = () => resolve(false);
    dlg.showModal();
  });
}

$('btn-install').onclick = () => run('install.ps1', [], 'Installing…');

$('btn-uninstall').onclick = async () => {
  const args = ['-Force'];      // the window asks for confirmation instead of the script
  if ($('opt-keep').checked) args.push('-KeepPackages');
  if ($('opt-all').checked) args.push('-AllPackages');
  const ok = await confirmDialog('Uninstall the rice?',
    $('opt-keep').checked
      ? 'Your Windows look goes back to how it was. The programs stay installed.'
      : 'Your Windows look goes back to how it was, and the programs the rice installed are removed.');
  if (ok) run('uninstall.ps1', args, 'Uninstalling…');
};

$('btn-stop').onclick = async () => {
  if (await confirmDialog('Stop the script?', 'It stops right away. Whatever was done so far stays recorded in state.json, so running it again finishes the job.')) {
    window.rice.stop();
  }
};

$('btn-clear').onclick = () => {
  if (running) return;
  consoleEl.textContent = '';
  setProgress(0, 'Waiting', '');
};

document.querySelectorAll('[data-answer]').forEach((b) => {
  b.onclick = () => answer(b.dataset.answer);
});
$('prompt-input').addEventListener('keydown', (e) => {
  if (e.key === 'Enter') answer($('prompt-input').value);
});

document.querySelectorAll('[data-open]').forEach((b) => {
  b.onclick = () => window.rice.open(b.dataset.open);
});

// --- Status ------------------------------------------------------------------
function showState(state) {
  const chip = $('status-chip');
  const detail = $('status-detail');
  if (state) {
    chip.textContent = 'installed';
    chip.className = 'chip on';
    const n = (state.packages || []).length + (state.components || []).length;
    detail.textContent = `${n} item(s) recorded in state.json`;
    $('opt-all').checked = false;
  } else {
    chip.textContent = 'not installed';
    chip.className = 'chip off';
    detail.textContent = 'no state.json found';
    // Same as the terminal menu: without state.json, uninstall needs -AllPackages
    $('opt-all').checked = true;
  }
}

(async () => {
  const info = await window.rice.info();
  $('version').textContent = `v${info.version}`;
  showState(info.state);
  if (!info.scriptsFound) {
    consoleEl.textContent = '';
    writeLine(`install.ps1 / uninstall.ps1 not found in ${info.root}`, true);
    writeLine('Keep win11-catppuccin.exe in the rice folder, next to the scripts.', true);
    $('btn-install').disabled = true;
    $('btn-uninstall').disabled = true;
  }
})();
