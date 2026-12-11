'use strict';
// Do not cache authenticated requests, API responses, or financial records.
const CACHE='chi-tieu-pwa-static-v1';
const OFFLINE=new URL('offline.html',self.registration.scope).href;
self.addEventListener('install',event=>{event.waitUntil(caches.open(CACHE).then(cache=>cache.add(OFFLINE)).then(()=>self.skipWaiting()))});
self.addEventListener('activate',event=>{event.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(k=>k.startsWith('chi-tieu-pwa-static-')&&k!==CACHE).map(k=>caches.delete(k)))).then(()=>self.clients.claim()))});
self.addEventListener('fetch',event=>{
 const r=event.request;
 if(r.method!=='GET'||r.mode!=='navigate'||!r.url.startsWith(self.registration.scope))return;
 event.respondWith(fetch(r,{cache:'no-store'}).catch(async()=>{const cached=await caches.match(OFFLINE);return cached||new Response('Không có kết nối Internet.',{headers:{'Content-Type':'text/plain; charset=utf-8'}})}));
});
