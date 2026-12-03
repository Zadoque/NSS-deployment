import fs from 'node:fs';
import path from 'node:path';
const root = path.dirname(new URL(import.meta.url).pathname);
const modules = ['data.js','ui.js','pages-public.js','pages-private.js','main.js'];
const code = modules.map(name=>{
 let source=fs.readFileSync(path.join(root,'js',name),'utf8');
 source=source.replace(/^import\s+.*?;\s*$/gm,'').replace(/^export\s+/gm,'');
 return `\n// SOURCE: js/${name}\n${source}`;
}).join('\n');
const out=`/* Generated from the original source files; edit js/*.js and run npm run build. */\n(()=>{'use strict';${code}\n})();\n`;
fs.writeFileSync(path.join(root,'js','app.bundle.js'),out);
console.log(`Gerado js/app.bundle.js (${out.length} caracteres)`);
