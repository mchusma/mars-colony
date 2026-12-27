import assert from 'node:assert/strict';
import {createServer} from 'node:http';
import {readFileSync} from 'node:fs';
import {chromium} from 'playwright-core';

// Test the static site on loopback without depending on a production deployment.
const pages=new Map([
  ['/', ['Colony/City.html','text/html']],
  ['/colony.webmanifest', ['CitySite/colony.webmanifest','application/manifest+json']],
  ['/offline.js', ['CitySite/offline.js','text/javascript']],
  ...['icon-192.png','icon-512.png','apple-touch-icon.png'].map(icon=>['/'+icon,['CitySite/'+icon,'image/png']])
]);
const server=createServer((req,res)=>{
  const entry=pages.get(req.url);
  if(!entry){res.writeHead(404).end();return}
  res.writeHead(200,{'Content-Type':entry[1]}).end(readFileSync(entry[0]));
});
const browser=await chromium.launch({channel:'chrome'});
try{
  await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
  const url='http://127.0.0.1:'+server.address().port+'/';
  const page=await browser.newPage({viewport:{width:375,height:667},isMobile:true,hasTouch:true});
  const errors=[];
  page.on('pageerror',error=>errors.push(error.message));
  page.setDefaultTimeout(8000);
  await page.goto(url);
  await page.waitForFunction(()=>!!navigator.serviceWorker.controller);
  assert.equal(await page.locator('link[rel=manifest]').getAttribute('href'),'colony.webmanifest');
  await page.tap('#bury');
  await page.tap('[data-tool=station]');
  await page.touchscreen.tap(...await page.evaluate(()=>project(-.4,2.1)));
  await page.waitForFunction(()=>activeTunnels.length===1);
  const city=()=>page.evaluate(()=>[c.alloy,c.buildings[1]?.k,roads.length,activeTunnels.length]);
  assert.deepEqual(await city(),[72,'station',1,1]);
  await page.context().setOffline(true);
  const response=await page.reload();
  assert(response.fromServiceWorker());
  assert.deepEqual(await city(),[72,'station',1,1]);
  await page.waitForFunction(()=>!moved&&!changed&&sheets.length===5);
  assert(await page.evaluate(()=>[...sheets,$('regolith'),$('skies')].every(image=>image.naturalWidth>0)));
  await page.screenshot({path:'gallery/offline.png'});
  assert.deepEqual(errors,[]);
  console.log('Offline launch, local save, station and artwork passed');
}finally{
  await browser.close();
  server.close();
}
