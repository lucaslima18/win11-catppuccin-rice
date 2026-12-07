// Exposes a small, fixed API to the window (no Node.js access in the page)
const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('rice', {
  info: () => ipcRenderer.invoke('info'),
  run: (script, args) => ipcRenderer.invoke('run', { script, args }),
  answer: (text) => ipcRenderer.invoke('answer', text),
  stop: () => ipcRenderer.invoke('stop'),
  copy: (text) => ipcRenderer.invoke('copy', text),
  open: (what) => ipcRenderer.invoke('open', what),
  onOutput: (fn) => ipcRenderer.on('output', (_e, data) => fn(data)),
  onDone: (fn) => ipcRenderer.on('done', (_e, data) => fn(data)),
});
