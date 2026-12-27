import assert from 'node:assert/strict';
import {once} from 'node:events';
import {createServer} from 'node:http';
import {readFileSync} from 'node:fs';
import {chromium,webkit} from 'playwright-core';

// Test the static site on loopback without depending on a production deployment.
const pages=new Map([
  ['/', ['Colony/City.html','text/html']],
  ['/colony.webmanifest', ['CitySite/colony.webmanifest','application/manifest+json']],
  ['/offline.js', ['CitySite/offline.js','text/javascript']],
  ...['icon-192.png','icon-512.png','apple-touch-icon.png'].map(icon=>['/'+icon,['CitySite/'+icon,'image/png']])
]);
let edition=1,unavailable=false;
const server=createServer((req,res)=>{
  const entry=pages.get(req.url);
  if(!entry){res.writeHead(404).end();return}
  if(req.url==='/icon-512.png'){res.writeHead(503).end();return}
  if(req.url==='/'){
    if(unavailable){
      res.writeHead(503).end('Unavailable');
      server.emit('unavailable',req.headers['if-none-match']);
      return;
    }
    const etag='"edition-'+edition+'"';
    if(req.headers['if-none-match']===etag){
      res.writeHead(304).end();
      server.emit('unchanged',etag);
      return;
    }
    res.setHeader('ETag',etag);
    res.setHeader('X-Edition',edition);
    // Only the service worker should be able to supply an offline navigation.
    res.setHeader('Cache-Control','no-store');
  }
  res.writeHead(200,{'Content-Type':entry[1]}).end(readFileSync(entry[0]));
});
const safari=process.argv[2]==='webkit';
const browser=safari?await webkit.launch():await chromium.launch({channel:'chrome'});
try{
  await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
  const url='http://127.0.0.1:'+server.address().port+'/';
  const context=await browser.newContext({viewport:{width:375,height:667},isMobile:true,hasTouch:true});
  const page=await context.newPage();
  const errors=[];
  page.on('pageerror',error=>errors.push(error.message));
  page.setDefaultTimeout(8000);
  await page.goto(url);
  await page.waitForFunction(()=>!!navigator.serviceWorker?.controller);
  assert.equal(await page.locator('link[rel=manifest]').getAttribute('href'),'colony.webmanifest');
  await page.tap('#bury');
  await page.tap('[data-tool=station]');
  await page.touchscreen.tap(...await page.evaluate(()=>project(-.4,2.1)));
  await page.waitForFunction(()=>activeTunnels.length===1);
  const city=()=>page.evaluate(()=>[c.alloy,c.buildings[1]?.k,walks.length,activeTunnels.length,c.version]);
  assert.deepEqual(await city(),[72,'station',2,1,5]);
  unavailable=true;
  const failedUpdate=once(server,'unavailable',{signal:AbortSignal.timeout(8000)});
  const cached=await page.reload();
  if(!safari)assert(cached.fromServiceWorker());
  assert.equal(cached.headers()['x-edition'],'1');
  assert.deepEqual(await city(),[72,'station',2,1,5]);
  assert.deepEqual(await failedUpdate,['"edition-1"']);
  unavailable=false;edition=2;
  const updating=await page.reload();
  assert.equal(updating.headers()['x-edition'],'1');
  // Await each CacheStorage lookup explicitly. A promise itself can
  // satisfy a synchronous wait predicate before its result is ready.
  await page.evaluate(async()=>{
    const until=performance.now()+8000;
    while(performance.now()<until){
      const copy=await caches.match('/');
      if(copy?.headers.get('x-edition')==='2')return;
      await new Promise(resolve=>setTimeout(resolve,60));
    }
    throw Error('Updated game was not stored for the next visit');
  });
  const unchanged=once(server,'unchanged',{signal:AbortSignal.timeout(8000)});
  const current=await page.reload();
  assert.equal(current.headers()['x-edition'],'2');
  assert.deepEqual(await unchanged,['"edition-2"']);
  // Shut down the origin for both engines. WebKit's simulated offline
  // mode can abort the navigation before the service worker runs.
  await new Promise(resolve=>{
    server.close(resolve);
    server.closeAllConnections();
  });
  await assert.rejects(fetch(url),{name:'TypeError'});
  if(!safari)await context.setOffline(true);
  const response=await page.reload();
  if(!safari)assert(response.fromServiceWorker());
  assert.equal(response.headers()['x-edition'],'2');
  assert.deepEqual(await city(),[72,'station',2,1,5]);
  await page.waitForFunction(()=>!moved&&!changed&&sheets.length===5);
  assert(await page.evaluate(()=>[...sheets,$('regolith'),$('skies')].every(image=>image.naturalWidth>0)));
  await page.screenshot({path:safari?'gallery/webkit-offline.png':'gallery/offline.png'});
  // Switch sites with no server available. Each one has its own save slot.
  await page.tap('#home');
  await page.tap('[data-do=site1]');
  await page.getByText('Glacier',{exact:true}).and(page.locator('#cityName')).waitFor();
  await page.waitForSelector('#bury');
  await page.tap('#bury');
  assert.deepEqual(await city(),[80,undefined,2,0,5]);
  await page.tap('#home');
  await page.tap('[data-do=site0]');
  await page.getByText('Arcadia',{exact:true}).and(page.locator('#cityName')).waitFor();
  assert.deepEqual(await city(),[72,'station',2,1,5]);
  // Two windows share one site. Navigating the older tab away must
  // never write its outdated copy over construction in the newer one.
  const second=await context.newPage();
  second.setDefaultTimeout(8000);
  second.on('pageerror',error=>errors.push(error.message));
  await second.goto(url);
  await second.tap('[data-tool=solar]');
  await second.touchscreen.tap(...await second.evaluate(()=>project(1.9,.1)));
  await second.waitForFunction(()=>c.buildings.length===3);
  await page.goto('about:blank');
  await second.reload();
  assert.deepEqual(await second.evaluate(()=>[c.alloy,c.glass,c.buildings[2]?.k]),[60,19,'solar']);
  await page.goto(url);
  await second.bringToFront();
  await second.tap('[data-tool=station]');
  await second.touchscreen.tap(...await second.evaluate(()=>project(-2,.1)));
  await second.waitForFunction(()=>activeTunnels.length===2);
  await page.bringToFront();
  await page.tap('#reopen');
  await page.waitForFunction(()=>activeTunnels.length===2&&!superseded);
  await second.goto('about:blank');
  await second.close();
  await page.reload();
  assert.deepEqual(await city(),[52,'station',2,2,5]);
  console.log(browser.browserType().name(),'Closing a stale tab and continuing in a second tab offline passed');
  assert.deepEqual(errors,[]);
  console.log(browser.browserType().name(),'Missing icon, server error, background update, offline launch, separate site saves and artwork passed');
}finally{
  await browser.close();
  if(server.listening)server.close();
}
