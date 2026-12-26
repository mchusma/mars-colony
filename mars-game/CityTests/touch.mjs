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
      closeCity:{postMessage(data){window.closedCity=data}}
    }};
  },saved);
  await page.goto(url);
  return page;
}
try{
  let page=await openCity();
  const tap=selector=>page.locator(selector).tap();
  const screen=(x,y)=>page.evaluate(([u,v])=>project(u,v),[x,y]);
  const at=(x,y)=>screen(x,y).then(([u,v])=>page.touchscreen.tap(u,v));
  await tap('#bury');
  await tap('[data-tool=solar]');
  await at(1.235,.117);
  assert.equal(await page.evaluate(()=>stats.made),18);
  assert.equal(await page.getByRole('button',{name:'Power +18',exact:true}).innerText(),'+18');
  assert.equal(await page.locator('#hud small').count(),0);
  await tap('[data-tool=solar]');
  await page.mouse.move(...await screen(1.235,.117));
  await page.mouse.down();
  await page.mouse.move(...await screen(-1.82,-.43),{steps:6});
  await page.mouse.up();
  const placed=await page.evaluate(()=>c.buildings[1]);
  assert(Math.abs(placed.x+1.82)<.045);
  await tap('[data-tool=road]');
  const before=await page.evaluate(()=>[c.alloy,c.roads.length,cam.rot]);
  await page.mouse.move(...await screen(0,0));
  await page.mouse.down();
  await page.mouse.move(...await screen(-1,1.54),{steps:3});
  await page.keyboard.press('e');
  await page.evaluate(()=>window.dispatchEvent(new Event('blur')));
  await page.mouse.up();
  assert.deepEqual(await page.evaluate(()=>[c.alloy,c.roads.length,cam.rot]),before);
  assert(await page.evaluate(()=>pointers.size===0&&!gesture));
  await page.mouse.move(...await screen(0,0));
  await page.mouse.down();
  await page.mouse.move(...await screen(.25,1.44),{steps:7});
  await page.mouse.move(...await screen(1.73,1.25),{steps:7});
  await page.mouse.up();
  const street=await page.evaluate(()=>c.roads.at(-1).path);
  assert(street.some(p=>p.y>1.33));
  await tap('[data-cam=turn]');
  await tap('[data-cam=plus]');
  await page.waitForFunction(()=>!zoomUntil&&!moved&&!changed);
  assert(await page.evaluate(()=>reduced&&cam.rot===1&&!popEffects.length));
  await page.screenshot({path:'gallery/webkit-touch.png'});
  await page.evaluate(()=>{for(let i=0;i<8;i++)month()});
  await tap('[data-do=inc1]');
  const saved=await page.evaluate(()=>window.saved);
  assert.equal(JSON.parse(saved).month,8);
  await page.close();
  page=await openCity(saved);
  assert.deepEqual(await page.evaluate(()=>[c.buildings[1],c.roads.at(-1).path,cost(),c.due,panel]),[placed,street,100,true,'flight']);
  await page.screenshot({path:'gallery/webkit-request.png'});
  await tap('[data-do=request]');
  await page.evaluate(()=>{for(let i=0;i<6;i++)month()});
  assert.deepEqual(await page.evaluate(()=>[c.freight,c.visits,c.pop]),[null,1,12]);
  await tap('#home');
  await tap('[data-do=exit]');
  assert.equal(await page.evaluate(()=>window.closedCity),'close');
  await page.close();
  page=await openCity('{"version":2,"buildings":');
  await tap('#bury');
  assert(await page.evaluate(()=>protectedSave&&!window.saved));
  assert.equal(await page.locator('#home').innerText(),'Not saved');
  await tap('#home');
  await tap('[data-do=reset]');
  await tap('[data-do=erase]');
  assert(await page.evaluate(()=>!protectedSave&&!JSON.parse(window.saved).founded));
  assert.deepEqual(errors,[]);
  console.log('WebKit touch, free placement, curved roads, reduced motion, save bridge, request and arrival passed');
}finally{
  await browser.close();
}
