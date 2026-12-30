// node tool/web/load.cjs BUILD [WxH] [SCALE] [localStorage JSON]: how hard each
// screen works (see docs/DEVELOPMENT.md). The page is in a frame of another
// site, so all its drawing happens where it can be counted.
const http=require('http'),fs=require('fs'),path=require('path'),{chromium}=require('playwright'),{execSync}=require('child_process');
const [dir,size='720x450',scale='1',seed='']=process.argv.slice(2),[width,height]=size.split('x').map(Number);
const T={'.html':'text/html','.js':'text/javascript','.mjs':'text/javascript','.wasm':'application/wasm','.json':'application/json','.webp':'image/webp','.png':'image/png'};
const s=http.createServer((q,r)=>{if(q.url==='/outer'){r.writeHead(200,{'content-type':'text/html'});return r.end(`<body style="margin:0"><iframe style="position:fixed;inset:0;width:100%;height:100%;border:0" src="http://localhost:${s.address().port}/"></iframe>`)}
 let p=path.join(dir,decodeURIComponent(q.url.split('?')[0]));if(q.url==='/')p=path.join(dir,'index.html');if(!fs.existsSync(p)||fs.statSync(p).isDirectory()){r.writeHead(404);return r.end()}let b=fs.readFileSync(p);if(q.url==='/flutter_bootstrap.js')b=Buffer.from(b.toString().replace('_flutter.loader.load({','_flutter.loader.load({config:{canvasKitBaseUrl:"/canvaskit/"},'));r.writeHead(200,{'content-type':T[path.extname(p)]||'application/octet-stream','cross-origin-resource-policy':'cross-origin'});r.end(b)}).listen(0,async()=>{
 const tag='load'+process.pid,b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--'+tag]});
 const cpu=()=>{let t=0;const kids={},st={};for(const d of fs.readdirSync('/proc')){if(!/^\d+$/.test(d))continue;try{const x=fs.readFileSync(`/proc/${d}/stat`,'utf8'),a=x.slice(x.lastIndexOf(')')+2).split(' ');(kids[a[1]]??=[]).push(d);st[d]=+a[11]+ +a[12]}catch{}}const w=[String(process.pid)];while(w.length){const d=w.pop();for(const k of kids[d]||[]){t+=st[k]||0;w.push(k)}}return t/100};
 const c=await b.newContext({viewport:{width,height},deviceScaleFactor:+scale}),p=await c.newPage();p.on('pageerror',e=>console.log('PAGEERROR',e.message.slice(0,200)));
 await p.addInitScript(sd=>{if(sd)for(const [k,v] of Object.entries(JSON.parse(sd)))try{localStorage.setItem(k,v)}catch{};window.F=0;window.D=0;const o=OffscreenCanvas.prototype.transferToImageBitmap;OffscreenCanvas.prototype.transferToImageBitmap=function(){F++;return o.call(this)};const g=WebGL2RenderingContext.prototype;for(const k of ['drawArrays','drawElements','drawArraysInstanced','drawElementsInstanced','drawRangeElements']){const f=g[k];g[k]=function(...a){D++;return f.apply(this,a)}}},seed);
 await p.goto(`http://127.0.0.1:${s.address().port}/outer`);await p.waitForTimeout(11000);const f=p.frames()[1];
 const m=async(n,ms=6000)=>{const a=await f.evaluate(()=>[F,D,performance.now()]),x=cpu();await p.waitForTimeout(ms);const e=await f.evaluate(()=>[F,D,performance.now()]),y=cpu(),sec=(e[2]-a[2])/1000,fr=e[0]-a[0];console.log(`${n.padEnd(8)} ${(fr/sec).toFixed(1).padStart(5)} fps  ${((y-x)/sec*100).toFixed(0).padStart(4)}% cpu  ${((y-x)/Math.max(fr,1)*1000).toFixed(0).padStart(4)} ms/frame  ${((e[1]-a[1])/Math.max(fr,1)).toFixed(0).padStart(4)} draws`)};
 await m('home');
 await p.mouse.click(width/2,height*(height<600?0.8:0.945));await p.waitForTimeout(6000);await m('climb');
 await p.mouse.click(width/2+152,height-80);await p.waitForTimeout(5000);await m('valley');
 process.exit(0)});
