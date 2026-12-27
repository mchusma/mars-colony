// Only the game is required for offline play. Site saves stay in localStorage.
const gameCache='colony-city-v1';
const images=['/icon-192.png','/icon-512.png','/apple-touch-icon.png','/colony.webmanifest'];
async function refresh(cache,previous){
  const etag=previous?.headers.get('etag');
  const response=await fetch('/',{
    cache:'no-cache',redirect:'error',headers:etag?{'If-None-Match':etag}:{}
  });
  if(previous&&response.status===304)return;
  if(response.status!==200||!response.headers.get('content-type')?.includes('text/html')){
    throw Error('Game unavailable');
  }
  // Only the cache consumes this stream. A failed download leaves the
  // last complete version intact, even on a slow or intermittent link.
  await cache.put('/',response);
}
self.addEventListener('install',event=>{
  event.waitUntil((async()=>{
    const cache=await caches.open(gameCache);
    await refresh(cache,await cache.match('/'));
    await Promise.allSettled(images.map(src=>cache.add(src)));
    await self.skipWaiting();
  })());
});
self.addEventListener('activate',event=>event.waitUntil(self.clients.claim()));
self.addEventListener('fetch',event=>{
  const request=event.request,url=new URL(request.url);
  if(request.method!=='GET'||url.origin!==location.origin)return;
  if(request.mode==='navigate'&&url.pathname==='/'){
    // Launch immediately. Download an update for the following visit
    // without interrupting a running city or waiting for the network.
    const cache=caches.open(gameCache);
    const saved=cache.then(store=>store.match('/'));
    const update=saved.then(async previous=>refresh(await cache,previous));
    event.waitUntil(update.catch(()=>{}));
    event.respondWith(saved.then(async game=>{
      if(game)return game;
      await update;
      return await (await cache).match('/')||fetch(request);
    }).catch(()=>fetch(request)));
  }else if(images.includes(url.pathname)){
    event.respondWith(caches.open(gameCache).then(async cache=>await cache.match(url.pathname)||fetch(request)));
  }
});
