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
  await p.waitForFunction(()=>!moved&&!changed);
  assert(await p.evaluate(()=>base.canvas.style.transform.includes('-100px')));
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
  // A second city grows entirely through player actions. Only the clock is accelerated.
  const fresh=await player(1200,820);
  const run=await fresh.evaluate(()=>{
    const history=[];
    const album=document.createElement('canvas');
    album.width=1640;album.height=1250;
    const ink=album.getContext('2d');
    ink.fillStyle='#101d30';ink.fillRect(0,0,album.width,album.height);
    function capture(index,title,zoom){
      const old=cam.z;
      cam.z=zoom;scaleMap();scenery();
      const x=20+index%2*810,y=20+Math.floor(index/2)*610;
      ink.save();ink.beginPath();ink.roundRect(x,y,790,505,18);ink.clip();
      ink.drawImage(base.canvas,margin,margin+29,1200,767,x,y,790,505);
      ink.restore();
      ink.textBaseline='middle';ink.fillStyle='#fff7e7';ink.font='bold 33px Arial';
      ink.fillText(title,x+6,y+550);
      ink.textAlign='right';ink.font='bold 22px Arial';ink.fillStyle='#ffcd81';
      ink.fillText('MONTH '+c.month+'    /    '+c.pop+' PEOPLE',x+784,y+550);
      ink.textAlign='left';
      cam.z=old;scaleMap();
    }
    let requests=0;
    function check(ok,message){if(!ok)throw Error(message+' at month '+c.month+' with '+c.alloy+' alloy, '+c.pop+' residents, '+JSON.stringify(stats))}
    function step(){
      check(c.month<440,'deadline');
      if(c.due){
        const people=c.month===8||c.month===34?1:0;
        c.order=[people,Math.floor((budget()-20*people-20)/20),2];
        request(false);requests++;
      }
      month();
      check(!c.shortage,'ran out of food or water');
    }
    function build(k,x,y){
      while(c.alloy<types[k].cost||c.due)step();
      tool=k;
      check(place(at(x,y)),k+' '+x+','+y);
      if(panel)hideSheet();
      check(connected.has(at(x,y)),'no road at '+x+','+y);
      tool='';
    }
    function learn(i){
      c.target=i;research();
      while(!has(i))step();
      history.push([names[i],c.month]);
    }
    function expand(x,y,t=2){
      const i=at(x,y);
      while(c.tiles[i].t<t){
        check(canGrow(c.tiles[i]),'cannot upgrade');
        while(c.due||c.alloy<upgradePrice(i))step();
        upgrade(i);
      }
    }
    found();capture(0,'Buried Starship',2.55);
    for(const [x,y] of [[1,0],[-1,0],[0,-1],[0,1],[-1,1]])build('road',x,y);
    build('solar',-1,-1);build('dig',-1,2);
    learn(1);sendFind();build('pump',-2,0);
    learn(0);build('pit',2,0);
    learn(2);build('home',1,-1);capture(1,'First mine',1.85);
    for(const x of [-2,-3,1,2,3,4])build('road',x,1);
    learn(4);build('garden',-2,2);
    for(const x of [0,1,2,3,4,-1,-2,-3])build('road',x,-2);
    build('solar',-1,-3);build('solar',-2,-3);
    build('garden',3,0);
    learn(7);build('air',0,-3);
    learn(5);build('market',2,-1);build('park',1,2);build('studio',2,2);
    capture(2,'Studio district',1.14);c.skip=true;
    learn(3);build('works',3,2);
    build('home',-2,-1);build('home',3,-1);
    learn(8);build('lab',1,-3);
    learn(6);expand(3,2);
    learn(9);build('core',-3,-3);
    learn(10);learn(11);
    for(const y of [2,3,4])build('road',0,y);
    for(const x of [1,2,3,4,-1,-2,-3])build('road',x,4);
    build('core',-1,3);build('air',1,3);
    build('pump',2,-3);build('pump',3,-3);
    build('market',2,3);build('home',3,3);
    for(const [x,y] of [[-2,2],[3,0],[0,-3],[1,3],[3,2],[2,3]])expand(x,y);
    for(const [x,y] of [[1,-1],[-2,-1],[3,-1],[3,3]])expand(x,y,3);
    while(!c.won)step();
    check(c.known.length===12,'incomplete research');
    check(!c.due&&c.independent>=26,'dependent');
    hideSheet();
    capture(3,'Independence',.94);
    return {album:album.toDataURL().split(',')[1],requests,history,months:c.month,residents:c.pop};
  });
  writeFileSync('gallery/journey.png',Buffer.from(run.album,'base64'));
  delete run.album;
  console.log('Single ship to independence',JSON.stringify(run));
  await fresh.waitForFunction(()=>!popEffects.length);
  await fresh.evaluate(()=>{$('toast').hidden=true;update()});
  await snap(fresh,'settlement');
  const cdp=await fresh.context().newCDPSession(fresh);
  await cdp.send('Emulation.setCPUThrottlingRate',{rate:4});
  // Diagnostic only. Shared virtual machines and physical mobile GPUs differ.
  const motion=await fresh.evaluate(async()=>{
    const times=[];
    for(let i=0;i<72;i++){
      const start=performance.now();
      panTo(Math.sin(i/10),cam.y,W/2,H*.52);
      await new Promise(resolve=>requestAnimationFrame(resolve));
      times.push(performance.now()-start);
    }
    times.sort((a,b)=>a-b);
    return {median:times[36].toFixed(1),p95:times[68].toFixed(1)};
  });
  console.log('4x CPU slowdown, pan frame intervals (ms)',motion);
  assert.deepEqual(errors,[]);
}finally{await browser.close()}
