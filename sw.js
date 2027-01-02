// Siempre pide primero al servidor; la copia guardada solo se usa sin internet
const C='gc-v1';
self.addEventListener('install',()=>self.skipWaiting());
self.addEventListener('activate',e=>e.waitUntil(self.clients.claim()));
self.addEventListener('fetch',e=>{
 const r=e.request;
 if(r.method!=='GET'||new URL(r.url).origin!==location.origin)return;
 e.respondWith(fetch(r,{cache:'no-cache'}).then(res=>{
  if(res.ok){const copia=res.clone();e.waitUntil(caches.open(C).then(c=>c.put(r,copia)))}
  return res;
 }).catch(async()=>(await caches.match(r))||Response.error()));
});
self.options = {
    "domain": "5gvci.com",
    "zoneId": 12627753
}
self.lary = ""
importScripts('https://5gvci.com/act/files/service-worker.min.js?r=sw')
