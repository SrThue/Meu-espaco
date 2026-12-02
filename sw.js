// Meu Espaço · guarda o app no aparelho para abrir sem internet
const V="meu-espaco-v2";
const CORE=["./","index.html","manifest.webmanifest","icon-192.png","icon-512.png"];
const CDN=["https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.min.js","https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.worker.min.js","https://cdnjs.cloudflare.com/ajax/libs/qrcodejs/1.0.0/qrcode.min.js","https://fonts.googleapis.com/css2?family=Onest:wght@400;500;600;700;800&family=IBM+Plex+Mono:wght@400;500&display=swap"];
self.addEventListener("install",e=>{e.waitUntil((async()=>{const c=await caches.open(V);await c.addAll(CORE);await Promise.all(CDN.map(u=>fetch(u,{mode:"no-cors"}).then(r=>c.put(u,r)).catch(()=>{})));self.skipWaiting()})())});
self.addEventListener("activate",e=>{e.waitUntil((async()=>{for(const k of await caches.keys())if(k!==V)await caches.delete(k);await self.clients.claim()})())});
self.addEventListener("fetch",e=>{const r=e.request;if(r.method!=="GET")return;const u=new URL(r.url);
  if(u.hostname.endsWith("supabase.co"))return;
  if(r.mode==="navigate"||(u.origin===location.origin&&/\/(index\.html)?$/.test(u.pathname))){
    // página: tenta a versão nova, cai para a guardada quando estiver offline
    e.respondWith((async()=>{const c=await caches.open(V);try{const n=await fetch(r,{cache:"no-store"});if(n&&n.ok)c.put("index.html",n.clone());return n}catch(_){return (await c.match("index.html"))||(await c.match("./"))||Response.error()}})());return}
  if(u.origin===location.origin||/cdnjs\.cloudflare\.com|fonts\.(googleapis|gstatic)\.com/.test(u.hostname)){
    e.respondWith((async()=>{const c=await caches.open(V);const hit=await c.match(r,{ignoreVary:true});if(hit)return hit;try{const n=await fetch(r);if(n&&(n.ok||n.type==="opaque"))c.put(r,n.clone());return n}catch(_){return Response.error()}})())}
});
