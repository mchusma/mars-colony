import assert from 'node:assert/strict';
import {pathToFileURL} from 'node:url';
import {webkit} from 'playwright-core';

// Check both sides of the JavaScript save bridge in the browser engine.
// The iOS UI tests separately check the actual WebKit view and UserDefaults.
const browser=await webkit.launch();
const url=pathToFileURL('Colony/City.html').href;
const errors=[];
async function openCity(saved=''){
  const page=await browser.newPage({viewport:{width:375,height:667},isMobile:true,hasTouch:true,reducedMotion:'reduce'});
  page.on('pageerror',error=>errors.push(String(error)));
  page.setDefaultTimeout(6500);
  await page.addInitScript(city=>{
    window.colonySite='AP-1';
    window.citySave=city;
    window.webkit={messageHandlers:{
      saveCity:{postMessage(data){window.saved=data}},
      cityReady:{postMessage(message){
        window.arrival=[message,!firstPaint,!changed,paintedUnit>0,getComputedStyle($('game')).visibility];
      }},
      closeCity:{postMessage(data){window.closedCity=data}}
    }};
  },saved);
  await page.goto(url);
  await page.waitForFunction(()=>window.arrival);
  assert.deepEqual(await page.evaluate(()=>window.arrival),['ready',true,true,true,'visible']);
  return page;
}
try{
  let page=await openCity();
  const tap=selector=>page.locator(selector).tap();
  const screen=(x,y)=>page.evaluate(([u,v])=>project(u,v),[x,y]);
  const at=(x,y)=>screen(x,y).then(([u,v])=>page.touchscreen.tap(u,v));
  await tap('#bury');
  assert(await page.evaluate(()=>walks.length===2&&freeHands()===10&&lesson.key==='solar'));
  await tap('#mission');
  await tap('[data-do=planhome]');
  await tap('[data-do=followhome]');
  assert(await page.evaluate(()=>c.goal==='home'&&tool==='solar'&&!$('spot').hidden));
  await tap('[data-tool=solar]');
  await tap('#quiet');
  await tap('#home');
  await tap('[data-do=guidance]');
  const stationButton=page.getByRole('button',{name:'Station',exact:true});
  const solarButton=page.getByRole('button',{name:'Solar',exact:true});
  const first=await stationButton.boundingBox(),second=await solarButton.boundingBox();
  assert(first.width>=44&&first.x+first.width<=second.x&&second.width>=44);
  // The iPhone simulator sometimes delivers a touch with no follow-up click.
  await page.evaluate(()=>{
    window.ignoreClick=e=>e.stopImmediatePropagation();
    tray.addEventListener('click',window.ignoreClick,true);
  });
  await stationButton.tap();
  assert(await page.evaluate(()=>tool==='station'));
  await page.evaluate(()=>tray.removeEventListener('click',window.ignoreClick,true));
  await at(.58,-1.93);
  assert(await page.evaluate(()=>activeTunnels.length===1&&c.blocks<48&&c.alloy<80));
  await tap('#home');await tap('[data-cam=undo]');
  assert(await page.evaluate(()=>!activeTunnels.length&&c.alloy===80));
  await tap('[data-tool=station]');
  await tap('[aria-label="Materials"]');
  assert.equal(await page.locator('.inventory').count(),5);
  await tap('.catalog');
  await page.waitForFunction(()=>factoryArt!==portraitCanvas);
  await tap('[data-do=line17]');
  assert.equal(await page.locator('.recipe i.goodsArt').count(),3);
  await tap('[data-do=prioritize]');
  await tap('[data-do=part16-2]');
  assert.equal(await page.locator('.recipe h3').innerText(),'Silicon wafers');
  await tap('[data-do=backLine]');
  await page.screenshot({path:'gallery/webkit-chips.png'});
  await tap('[data-do=close]');
  await tap('[data-tool=solar]');
  await at(1.235,.117);
  assert.equal(await page.evaluate(()=>stats.made),18);
  assert.equal((await page.getByRole('button',{name:'Power +18',exact:true}).innerText()).trim(),'+18');
  assert.equal(await page.locator('#hud small').count(),0);
  assert(await page.evaluate(()=>tool===''&&unlocked('home')&&lesson.key==='pit'));
  await page.mouse.move(...await screen(1.235,.117));
  await page.mouse.down();
  await page.mouse.move(...await screen(-1.82,-.43),{steps:6});
  await page.mouse.up();
  const placed=await page.evaluate(()=>c.buildings[1]);
  assert(Math.abs(placed.x+1.82)<.045);
  await tap('[data-tool=station]');
  const before=await page.evaluate(()=>[c.alloy,activeTunnels.length,cam.rot]);
  await page.mouse.move(...await screen(0,0));
  await page.mouse.down();
  await page.mouse.move(...await screen(-1,1.54),{steps:3});
  await page.keyboard.press('e');
  await page.evaluate(()=>window.dispatchEvent(new Event('blur')));
  await page.mouse.up();
  assert.deepEqual(await page.evaluate(()=>[c.alloy,activeTunnels.length,cam.rot]),before);
  assert(await page.evaluate(()=>pointers.size===0&&!gesture));
  await page.mouse.move(...await screen(0,0));
  await page.mouse.down();
  await page.mouse.move(...await screen(.25,1.44),{steps:7});
  await page.mouse.move(...await screen(1.73,1.25),{steps:7});
  await page.mouse.up();
  const tunnel=await page.evaluate(()=>activeTunnels.at(-1).path);
  assert(Math.abs(tunnel.at(-1).y-1.25)<.045);
  assert(await page.evaluate(()=>activeTunnels.length===1&&walks.length===2&&c.buildings[2].k==='station'));
  await tap('#home');await tap('[data-cam=turn]');
  await page.keyboard.press('=');
  await page.waitForFunction(()=>!zoomUntil&&!moved&&!changed);
  assert(await page.evaluate(()=>reduced&&cam.rot===1&&!popEffects.length));
  await page.screenshot({path:'gallery/webkit-touch.png'});
  await page.evaluate(()=>{for(let i=0;i<8;i++)month()});
  await tap('[data-do=cargo6]');
  await tap('[data-do=inc6]');
  await tap('[data-do=cargo7]');
  await tap('[data-do=inc7]');
  assert.deepEqual(await page.evaluate(()=>c.order.slice(5)),[0,1,1,0,0]);
  const saved=await page.evaluate(()=>window.saved);
  assert.equal(JSON.parse(saved).month,8);
  await page.close();
  page=await openCity(saved);
  assert.deepEqual(await page.evaluate(()=>[c.buildings[1],activeTunnels.at(-1).path,cost(),c.due,panel]),[placed,tunnel,100,true,'flight']);
  assert.equal(await page.evaluate(()=>c.focusLine),17);
  await page.screenshot({path:'gallery/webkit-request.png'});
  const stores=await page.evaluate(()=>[c.glass,c.polymer]);
  await tap('[data-do=request]');
  await page.evaluate(()=>{for(let i=0;i<6;i++)month()});
  assert.deepEqual(await page.evaluate(()=>[c.freight,c.visits,c.pop]),[null,1,12]);
  assert(await page.evaluate(()=>reduced&&!landing&&!departure));
  assert.deepEqual(await page.evaluate(()=>[c.glass,c.polymer]),[stores[0]+24,stores[1]+18]);
  await tap('[data-kind=labor]');
  assert.match(await page.locator('.crew').innerText(),/12 residents \+ 2 robots/);
  await tap('[data-do=close]');
  await tap('#home');
  await tap('[data-do=exit]');
  assert.equal(await page.evaluate(()=>window.closedCity),'close');
  await page.close();
  page=await openCity('{"version":2,"buildings":');
  await tap('#bury');
  assert(await page.evaluate(()=>protectedSave&&!window.saved));
  assert.equal((await page.locator('#home').innerText()).trim(),'Not saved');
  await tap('#home');
  await tap('[data-do=reset]');
  await tap('[data-do=erase]');
  assert(await page.evaluate(()=>!protectedSave&&!JSON.parse(window.saved).founded));
  assert.deepEqual(errors,[]);
  console.log('WebKit touch, goods, component links, priority, free placement, tunnels, reduced motion, save bridge, request and arrival passed');
}finally{
  await browser.close();
}
