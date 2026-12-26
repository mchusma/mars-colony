import {writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import { pathToFileURL } from 'node:url';
import { chromium } from 'playwright-core';

const browser = await chromium.launch({channel:'chrome'});
const url = pathToFileURL('Colony/City.html').href;
const errors=[];
async function player(width,height){
  const page=await browser.newPage({viewport:{width,height},hasTouch:true,isMobile:true});
  page.setDefaultTimeout(4000);
  page.on('pageerror',e=>{errors.push(String(e));console.log(e.stack)});
  await page.goto(url);
  return page;
}
try{
  const phone=await player(390,844);
  const tap=selector=>phone.locator(selector).tap();
  const doTap=action=>tap('[data-do="'+action+'"]');
  const lot=async (x,y)=>phone.touchscreen.tap(...await phone.evaluate(([x,y])=>project(x,y),[x,y]));
  const snap=async(p,name)=>{await p.evaluate(()=>new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(()=>resolve()))));await p.screenshot({path:'gallery/'+name+'.png'})};
  await snap(phone,'landing');
  await tap('#home');
  await doTap('guide');
  for(const name of ['progression','buildings']){
    if(name==='buildings')await tap('#guideModels');
    const image=await phone.locator('#atlas').evaluate(canvas=>canvas.toDataURL().split(',')[1]);
    writeFileSync('gallery/'+name+'.png',Buffer.from(image,'base64'));
    assert(image.length>30000);
  }
  await tap('#guideClose');
  await doTap('close');
  await tap('#bury');
  await tap('[data-tool=road]');
  await lot(1,0);
  assert.equal(await phone.evaluate(()=>c.tiles[at(1,0)]?.k),'road');
  await tap('#science');
  await doTap('preview9');
  assert.deepEqual(await phone.evaluate(()=>route(preview)),[0,3,1,6,2,8,9]);
  await snap(phone,'tech');
  await doTap('close');
  await tap('#earth');
  await phone.waitForFunction(()=>c.month>=1);
  assert.equal(await phone.evaluate(()=>panel),'flight');
  await phone.getByRole('button',{name:'Save plan'}).tap();
  await phone.evaluate(()=>{while(c.month<3)month()});
  await tap('[data-tool=pit]');
  await lot(2,0);
  assert.equal(await phone.evaluate(()=>stats.alloy),3);
  await phone.evaluate(()=>{while(!c.due)month()});
  await snap(phone,'request');
  await phone.reload();
  await phone.keyboard.press('Escape');
  await phone.evaluate(()=>month());
  assert.deepEqual(await phone.evaluate(()=>[c.month,c.due,panel]),[8,true,'flight']);
  await doTap('inc1');await doTap('inc1');
  assert(await phone.locator('[data-do=inc1]').isDisabled());
  await doTap('request');
  assert.equal(await phone.evaluate(()=>c.freight.at),14);
  await phone.evaluate(()=>{for(let i=0;i<6;i++)month()});
  assert.deepEqual(await phone.evaluate(()=>[c.freight,c.pop]),[null,12]);
  await tap('[data-cam=plus]');await tap('[data-cam=turn]');
  assert(await phone.evaluate(()=>cam.rot===1&&cam.z>1));
  await tap('[data-cam=focus]');
  await phone.close();
  console.log('Phone opening, live planning, frozen window, reload and shipment passed');

  const p=await player(1366,860);
  await p.locator('#bury').click();
  await p.mouse.move(700,435);
  await p.mouse.down();await p.mouse.move(600,420,{steps:5});await p.mouse.up();
  assert(await p.evaluate(()=>cam.x!==0));
  await p.mouse.wheel(0,-100);await p.waitForFunction(()=>cam.z>1);
  await p.locator('[data-cam=focus]').click();
  const data=await p.evaluate(()=>{
    function check(v,message){if(!v)throw Error(message)}
    const build=(x,y,k)=>{tool=k;check(place(at(x,y)),k+' at '+[x,y]+' failed')};
    const tick=n=>{for(let i=0;i<n;i++)month()};
    const reset=site=>{c=start(site);rebuild();found()};
    for(let i=0;i<sites.length;i++){
      reset(i);c.target=1;tick(4);check(has(1)&&!has(0),'ice-first');
      build(-1,0,'road');build(-2,0,'pump');check(stats.water>=8,'ice output');
      tick(4);check(c.due&&c.month===8,'first stop');request(true);
      tick(26);check(c.due&&c.support===2,'dependent cycle');
      request(true);tick(26);check(c.support===1&&cost()<=budget(),'budget floor');
    }
    reset(0);build(0,1,'road');build(-1,1,'road');build(-1,2,'dig');
    tick(4);check(c.samples[0]===0,'survey');sendFind();check(c.support===4&&budget()===120,'return');
    tool='clear';place(at(-1,2));tool='dig';check(!place(at(-1,2)),'no repeat find');
    // A furnished late save exercises the tech gates, neighborhood effects and endgame.
    reset(0);c.science=500;c.alloy=5000;
    for(let i=0;i<tech.length;i++){c.target=i;research()}
    check(c.known.length===12,'tech tree');
    for(const y of [-2,1,4])for(let x=-3;x<=4;x++)build(x,y,'road');
    for(const x of [-3,0,4])for(const y of [-1,0,2,3])if(x||y)build(x,y,'road');
    const rows=[
      [-3,['pump','solar','core','core','pump','pump']],
      [-1,['home','park','market','home','studio']],
      [0,['home','home','home','pit','works']],
      [2,['air','garden','garden','home','market']],
      [3,['air','lab','garden','garden','air']]
    ];
    for(const [y,keys] of rows){
      const xs=y===-3?[-4,-3,-2,0,2,3]:[-2,-1,1,2,3];
      keys.forEach((k,i)=>{
        const x=xs[i];if(x===-4) return;
        if(k==='pump'&&c.terrain[at(x,y)]!=='ice')k='solar';
        if(k==='pump'&&!linked(at(x,y)))return;
        build(x,y,k);
        if(['home','pump','air','garden','pit','works'].includes(k))upgrade(at(x,y));
      });
    }
    c.pop=120;c.month=20;c.next=34;tool='';hideSheet();rebuild();
    check(stats.healthy,'late city '+JSON.stringify(stats));
    tick(3);check(c.support===4,'broadcast');
    tick(11);check(!c.due&&c.next===60,'safe window during dust');
    tick(12);check(c.won,'26 month trial');hideSheet();
    c.skip=true;tick(14);check(c.due,'manual request override');request(true);
    return [c.pop,c.known.length];
  });
  console.log('Late city',data);
  await p.evaluate(()=>{tool='';$('toast').hidden=true;update();changed=true});
  await p.waitForFunction(()=>!popEffects.length);
  await snap(p,'city');
  await p.locator('[data-cam=sun]').click();
  await snap(p,'night');
  assert.deepEqual(errors,[]);
}finally{await browser.close()}
