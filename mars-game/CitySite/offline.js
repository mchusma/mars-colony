// One offline copy per origin. Site saves remain in localStorage.
const name='colony-city-v1';
const images=['/icon-192.png','/icon-512.png','/apple-touch-icon.png','/colony.webmanifest'];
self.addEventListener('install',event=>{
  event.waitUntil((async()=>{
    const cache=await caches.open(name);
    await cache.addAll([new Request('/',{cache:'force-cache'}),...images]);
    await self.skipWaiting();
  })());
});
self.addEventListener('activate',event=>event.waitUntil(self.clients.claim()));
self.addEventListener('fetch',event=>{
  const request=event.request,url=new URL(request.url);
  if(request.method!=='GET'||url.origin!==location.origin)return;
  if(request.mode==='navigate'&&url.pathname==='/'){
    // A new release takes effect on the next visit, never mid-game.
    const fresh=fetch(request);
    event.waitUntil(fresh.then(response=>{
      if(response.ok&&response.type==='basic'&&response.headers.get('content-type')?.includes('text/html')){
        const copy=response.clone();
        return caches.open(name).then(cache=>cache.put('/',copy));
      }
    }).catch(()=>{}));
    event.respondWith(fresh.catch(async()=>{
      const cache=await caches.open(name);
      return await cache.match('/')||Response.error();
    }));
  }else if(images.includes(url.pathname)){
    event.respondWith(caches.open(name).then(async cache=>await cache.match(url.pathname)||fetch(request)));
  }
});
