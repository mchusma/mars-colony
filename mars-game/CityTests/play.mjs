import {writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import { pathToFileURL } from 'node:url';
import { chromium } from 'playwright-core';

const browser = await chromium.launch({channel:'chrome'});
const url = pathToFileURL('Colony/City.html').href;
const errors=[];
async function player(width,height,deviceScaleFactor=1,saved=''){
  const page=await browser.newPage({viewport:{width,height},hasTouch:true,isMobile:true,deviceScaleFactor});
  page.setDefaultTimeout(4000);
  page.on('pageerror',e=>{errors.push(String(e));console.log(e.stack)});
  if(saved)await page.addInitScript(data=>{window.citySave=data},saved);
  await page.goto(url);
  return page;
}
try{
  const phone=await player(390,844);
  assert(await phone.evaluate(()=>{
    const all=[...sheets,$('regolith'),$('skies')];
    if(all.length!==7||all.some(img=>!img.complete||!img.naturalWidth))return false;
    for(const [sheet,l,t,r,b] of Object.values(models)){
      const src=sheets[sheet];
      if(l<0||t<0||l>=r||t>=b||r>src.naturalWidth||b>src.naturalHeight)return false;
    }
    for(const k of Object.keys(types))if(k!=='clear'&&!models[k])return false;
    return ['home','pit','pump','market','works','garden','solar','air'].every(k=>models[k+2]&&models[k+3]);
  }));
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
  assert.equal(await phone.locator('#camera,#science').count(),0);
  assert.equal(await phone.locator('.build.next').getAttribute('data-tool'),'solar');
  await snap(phone,'tutorial');
  await tap('#quiet');
  assert(await phone.evaluate(()=>!c.guided&&$('coach').hidden));
  await phone.getByRole('button',{name:'People 8',exact:true}).tap();
  assert.deepEqual(await phone.locator('.rates strong').allInnerTexts(),['0','+2','0','0','0']);
  assert.match(await phone.locator('.outputs').innerText(),/1 \/ 5/);
  await snap(phone,'first-production');
  await tap('.outputs');
  assert.equal(await phone.locator('.inventory').count(),5);
  await doTap('sourcekiln');
  assert(await phone.evaluate(()=>panel==='roadmap'&&focusPlan==='kiln'&&pathTo(focusPlan).join()==='pit,kiln'));
  await doTap('close');
  await tap('[data-tool=solar]');
  await lot(1.27,.31);
  const solar=await phone.evaluate(()=>c.buildings[1]);
  assert(Math.abs(solar.x-1.27)<.04&&Math.abs(solar.y-.31)<.04);
  assert.equal(await phone.evaluate(()=>c.alloy),68);
  assert.equal(await phone.locator('#home').innerText(),'Arcadia');
  assert.match(await phone.locator('#earth').innerText(),/^Launch · \d+ mo$/);
  assert.deepEqual(await phone.locator('.metric').allInnerTexts(),['68','19','10','+18']);
  assert.deepEqual(await phone.locator('.metric').evaluateAll(items=>items.map(b=>b.getAttribute('aria-label'))),
    ['Alloy 68','Glass 19','Free workers 10','Power +18']);
  await snap(phone,'first-solar');
  await phone.getByRole('button',{name:'Glass 19',exact:true}).tap();
  assert.equal(await phone.locator('.inventory').count(),5);
  await snap(phone,'materials');
  assert(!/Chips/.test(await phone.locator('#sheet').innerText()));
  await doTap('products');
  assert.equal(await phone.locator('.lineCard').count(),20);
  assert(await phone.evaluate(()=>[...sheet.querySelectorAll('.lineCard')].every((b,i)=>{
    const art=b.querySelector('.goodsArt');
    return portraits.has(i)&&+art.dataset.art===i&&art.clientWidth>32&&art.clientHeight>32;
  })));
  await snap(phone,'goods');
  await doTap('line17');
  assert.match(await phone.locator('.recipe').innerText(),/Silicon wafers/);
  assert.match(await phone.locator('.recipe').innerText(),/Circuit boards/);
  await snap(phone,'chips');
  await doTap('part16-2');
  assert.equal(await phone.locator('.recipe h3').innerText(),'Silicon wafers');
  await doTap('backLine');
  await doTap('prioritize');
  assert.equal(await phone.evaluate(()=>c.focusLine),17);
  await doTap('backLine');
  await doTap('search');
  await phone.locator('#goodsQuery').fill('habitat comp');
  await phone.locator('.partResult').tap();
  assert.equal(await phone.locator('.recipe h3').innerText(),'Habitat computers');
  await doTap('batch0');
  await doTap('item3');
  assert.equal(await phone.locator('.recipe h3').innerText(),'Status displays');
  await doTap('backLine');
  assert.equal(await phone.locator('#goodsQuery').inputValue(),'habitat comp');
  await doTap('close');
  await tap('#home');await tap('[data-cam=undo]');
  assert.deepEqual(await phone.evaluate(()=>[c.alloy,c.glass]),[80,22]);
  await tap('[data-tool=station]');
  await lot(-.4,2.1);
  assert.equal(await phone.evaluate(()=>activeTunnels.length),1);
  await tap('#mission');
  assert.equal(await phone.locator('.plan').count(),22);
  await doTap('plancore');
  assert.deepEqual(await phone.evaluate(()=>pathTo(focusPlan)),['pit','works','solar','home','shop','pump','garden','lab','core']);
  assert.equal(await phone.locator('[data-do=followcore]').innerText(),'Build Mine');
  await snap(phone,'roadmap');
  await doTap('close');
  await tap('#earth');
  await phone.waitForFunction(()=>c.month>=1,null,{timeout:8000});
  assert.equal(await phone.evaluate(()=>panel),'flight');
  assert.match(await phone.locator('#sheet').innerText(),/Earth · Level 3/);
  assert.match(await phone.locator('#sheet').innerText(),/100 credits/);
  assert(await phone.evaluate(()=>{
    const old=forecast;
    let calls=0;
    try{
      forecast=(...args)=>{calls++;return old(...args)};
      sheet.querySelector('[data-do=cargo7]').click();
      const switched=!!sheet.querySelector('[data-do=inc7]');
      sheet.querySelector('[data-do=cargo1]').click();
      return switched&&calls===0&&!!sheet.querySelector('[data-do=inc1]');
    }finally{forecast=old}
  }));
  await phone.getByRole('button',{name:'Save plan'}).tap();
  await phone.evaluate(()=>{while(c.month<3)month()});
  await tap('[data-tool=pit]');
  await lot(2,.05);
  assert.equal(await phone.evaluate(()=>stats.alloy),3);
  // Pinching cancels the proposed station and its automatic connections.
  const cdpPhone=await phone.context().newCDPSession(phone);
  async function touch(type,points){
    await cdpPhone.send('Input.dispatchTouchEvent',{type,touchPoints:points.map(([x,y],id)=>({x,y,id}))});
  }
  await tap('[data-tool=station]');
  const before=await phone.evaluate(()=>[activeTunnels.length,c.alloy,cam.z]);
  await touch('touchStart',[[135,410]]);
  await touch('touchMove',[[96,333]]);
  await touch('touchStart',[[96,333],[225,470]]);
  await touch('touchMove',[[74,303],[261,546]]);
  await touch('touchEnd',[]);
  const after=await phone.evaluate(()=>[activeTunnels.length,c.alloy,cam.z]);
  assert.equal(before[0],after[0]);assert.equal(before[1],after[1]);assert(after[2]>before[2]);
  await phone.evaluate(()=>{fieldGuide(1);while(!c.due)month()});
  assert(await phone.evaluate(()=>guide.hidden&&!$('game').inert));
  await snap(phone,'request');
  await phone.reload();
  await phone.keyboard.press('Escape');
  await phone.evaluate(()=>{month();place(point(2,3),'station');place(point(5,5),'solar');sendFind()});
  assert.deepEqual(await phone.evaluate(()=>[c.month,c.due,panel,activeTunnels.length,c.buildings.filter(Boolean).length]),[8,true,'flight',1,3]);
  await doTap('inc1');
  assert(await phone.locator('[data-do=inc1]').isDisabled());
  await doTap('request');
  assert.deepEqual(await phone.evaluate(()=>[c.freight.at,c.focusLine]),[14,17]);
  await phone.evaluate(()=>{for(let i=0;i<6;i++)month()});
  assert.deepEqual(await phone.evaluate(()=>[c.freight,c.pop,c.visits]),[null,12,1]);
  await phone.keyboard.press('=');await tap('#home');await tap('[data-cam=turn]');
  assert(await phone.evaluate(()=>cam.rot===1&&cam.z>1));
  await tap('#home');await tap('[data-cam=focus]');
  const blueprint=await phone.evaluate(()=>({
    plans:plans.map(k=>[types[k].name,requires[k].map(p=>types[p].name)]),materials:materialKeys.length,goods:goalGoods
  }));
  await phone.goto(pathToFileURL('Docs/Proposals.html').href);
  await phone.evaluate(()=>{navigate(4);check(2)});
  assert.deepEqual(await phone.evaluate(()=>allPlans.map(([,name],id)=>[name,requires[id].map(p=>allPlans[p][1])])),blueprint.plans);
  assert.equal(await phone.locator('#localSources button').count(),blueprint.materials);
  assert((await phone.locator('#track').innerText()).includes(blueprint.goods+' / '+blueprint.goods));
  await snap(phone,'study-goal');
  await tap('#localSources [data-step="4"]');
  assert.match(await phone.locator('#pair').innerText(),/Chips/);
  assert.match(await phone.locator('#pair').innerText(),/Silicon wafers/);
  await snap(phone,'study-chips');
  await phone.evaluate(()=>navigate(2));
  assert(await phone.evaluate(()=>connections(true).length===3&&connections(false).length===buildings.length-1));
  await snap(phone,'study-portrait');
  await phone.setViewportSize({width:844,height:390});
  await snap(phone,'study-landscape');
  await phone.setViewportSize({width:1280,height:860});
  await phone.evaluate(()=>{navigate(2);paint()});
  await snap(phone,'study-desktop');
  await tap('#empty');
  await phone.getByRole('button',{name:'Station',exact:true}).tap();
  await phone.touchscreen.tap(400,320);
  await phone.touchscreen.tap(710,510);
  assert.deepEqual(await phone.evaluate(()=>[buildings.length,connections(true).length,connections(false).length]),[2,1,1]);
  await tap('#undo');
  assert.equal(await phone.evaluate(()=>connections(true).length),0);
  await phone.close();
  console.log('Phone opening, free placement, pinch cancellation, live planning, frozen window, reload and shipment passed');

  // The guide follows actual lots, survives a reload, and never forces
  // a layout. On a narrow screen each pointer must sit on interactive land.
  for(const [width,height] of [[320,568],[844,390]]){
    const lessonPage=await player(width,height);
    const press=s=>lessonPage.locator(s).tap();
    await press('#bury');
    for(const k of ['solar','pit','pump','home','garden']){
      assert.equal(await lessonPage.locator('.build.next').getAttribute('data-tool'),k);
      await press('#lesson');
      const pos=await lessonPage.evaluate(expected=>{
        if(tool!==expected||!spot||$('spot').hidden||quote(spot,tool).fail)throw Error('No plot for '+expected);
        const [x,y]=project(spot.x,spot.y);
        if(document.elementFromPoint(x,y)!==action)throw Error('Obscured '+expected);
        return [x,y];
      },k);
      if(k==='pit')await snap(lessonPage,'mine-'+width);
      await lessonPage.touchscreen.tap(...pos);
      assert(await lessonPage.evaluate(k=>c.built.includes(k)&&tool===''&&c.guided,k));
      if(k==='pump')await lessonPage.reload();
    }
    assert.deepEqual(await lessonPage.evaluate(()=>[stats.water,stats.food,freeHands(),sparePower()]),[32,32,5,11]);
    await press('[data-kind=labor]');
    assert.equal(await lessonPage.locator('.assignment').count(),3);
    await press('[data-do=shift2]');
    assert.deepEqual(await lessonPage.evaluate(()=>[freeHands(),sparePower(),stats.alloy,c.buildings[2].paused,unlocked('kiln')]),[7,12,0,true,true]);
    await lessonPage.reload();
    assert(await lessonPage.evaluate(()=>c.buildings[2].paused&&lesson.title==='Resume Mine'));
    await press('#lesson');
    await press('[data-do=shift2]');
    assert.deepEqual(await lessonPage.evaluate(()=>[freeHands(),sparePower(),stats.alloy,c.buildings[2].paused]),[5,11,3,false]);
    await snap(lessonPage,'labor-'+width);
    await press('[data-do=close]');
    await lessonPage.evaluate(()=>{while(c.month<5)month()});
    await press('#lesson');
    await lessonPage.touchscreen.tap(...await lessonPage.evaluate(()=>project(spot.x,spot.y)));
    assert(await lessonPage.evaluate(()=>lesson.action==='flight'&&$('earth').classList.contains('recommended')));
    await lessonPage.waitForFunction(()=>!popEffects.length);
    await snap(lessonPage,'tutorial-town-'+width);
    await press('#lesson');
    assert(await lessonPage.evaluate(()=>panel==='flight'&&!c.due));
    await lessonPage.evaluate(()=>{while(!c.due)month()});
    await press('[data-do=inc9]');
    assert.equal(await lessonPage.evaluate(()=>cost()),100);
    await snap(lessonPage,'robot-flight-'+width);
    await press('[data-do=request]');
    await lessonPage.evaluate(()=>{while(c.freight)month()});
    assert.deepEqual(await lessonPage.evaluate(()=>[c.pop,c.robots,freeHands(),walks.length]),[16,6,16,6]);
    await press('#quiet');
    await lessonPage.reload();
    assert(await lessonPage.evaluate(()=>c.robots===6&&!c.guided&&$('coach').hidden));
    await press('#home');
    await press('[data-do=guidance]');
    assert(await lessonPage.evaluate(()=>c.guided&&!$('coach').hidden));
    await lessonPage.close();
  }
  console.log('Visible tutorial targets, staffing, resupply, skip and resume passed');

  // The crew physically walks between facilities. The station also
  // has a shuttle. Check the drawing of each independently of the other.
  const commute=await player(720,352);
  const movedOnBoth=await commute.evaluate(()=>{
    cancelAnimationFrame(frame);settle();
    if(!place(point(2.2,-1.65),'station'))throw Error('Missing station');
    popEffects=[];setPhoto(true);cam.z=2.6;scaleMap();panTo(1.1,-.825,W/2,H*.645);
    scenery();positionHorizon();
    const team=walks,trains=shuttles;
    function center(now){
      overlay(now);
      const pixels=front.getImageData(0,0,W,H).data;
      let count=0,x=0;
      for(let i=3;i<pixels.length;i+=4)if(pixels[i]>160){x+=(i>>2)%W;count++}
      if(count<30)throw Error('No crew or shuttle visible at '+now);
      return x/count;
    }
    walks=[];
    const train=Math.abs(center(650)-center(470));
    // Isolate a carrier. The lander inspector can walk the other way,
    // leaving the combined center still even when both workers move.
    shuttles=[];walks=team.slice(1);
    const crew=Math.abs(center(4000)-center(2200));
    walks=team;shuttles=trains;overlay(480);
    return {train,crew,count:team.length,poses:poses.size};
  });
  assert(movedOnBoth.train>8&&movedOnBoth.crew>3&&movedOnBoth.count===2&&movedOnBoth.poses>=2,JSON.stringify(movedOnBoth));
  await snap(commute,'commute');
  await commute.close();

  // With no traffic, nothing else redraws the overlay after a ship lands.
  // Even a very late frame must erase both ships and their exhaust.
  const flight=await player(720,480);
  const targets=await flight.evaluate(()=>{
    cancelAnimationFrame(frame);
    settle();
    c.robots=0;assignWalks();
    const crate=$('metrics').querySelector('[aria-label="Materials"]');
    month();
    const stable=crate.isConnected;
    choose('station');
    const blocks=$('metrics').querySelector('[title="Blocks"]');
    const stock=blocks.getAttribute('aria-label');
    month();
    const updated=blocks.isConnected&&stock!==blocks.getAttribute('aria-label')&&
      blocks.getAttribute('aria-label')==='Blocks '+c.blocks;
    hover=hit(W*.5,H*.24);
    positionHorizon();
    const roof=project(hover.x,hover.y)[1]-unit*heightOf({k:'station',t:1});
    if(getComputedStyle($('vista')).opacity!=='1'||skyEdge>roof)throw Error('Sky overlaps placement');
    choose('');
    for(let i=2;i<8;i++)month();
    request(false);
    for(let i=0;i<6;i++)month();
    c.samples.push(0);sendFind();
    if(!landing||!departure||walks.length||shuttles.length)throw Error('Expected two flights and no traffic');
    // Exercise equal timestamps on browsers with a coarse performance clock.
    landing=departure;
    popEffects=[];setPhoto(true);$('toast').hidden=true;
    cam.z=1.55;scaleMap();panTo(0,0,W/2,H*.635);scenery();positionHorizon();
    overlay(landing+flightDuration*.47);
    function visible(x){
      const pixels=front.getImageData(x,0,W/2,H).data;
      return pixels.some((n,i)=>i%4===3&&n>225);
    }
    return [stable,updated,visible(0),visible(W/2)];
  });
  assert.deepEqual(targets,[true,true,true,true]);
  await snap(flight,'flights');
  assert(await flight.evaluate(()=>{
    changed=moved=preparing=false;lastPaint=last=landing;
    animate(landing+flightDuration+800);
    cancelAnimationFrame(frame);
    return !landing&&!departure&&front.getImageData(0,0,W,H).data.every(n=>n===0);
  }));
  await flight.close();
  console.log('Stable resource buttons, simultaneous flights and final frame cleanup passed');

  const p=await player(1366,860);
  await p.locator('#bury').click();
  await p.locator('#quiet').click();
  await p.mouse.move(700,435);
  await p.mouse.down();await p.mouse.move(600,420,{steps:5});await p.mouse.up();
  assert(await p.evaluate(()=>cam.x!==0));
  await p.waitForFunction(()=>!moved&&!changed);
  assert(await p.evaluate(()=>stage.style.transform.includes('-100px')));
  await p.mouse.wheel(0,-100);await p.waitForFunction(()=>cam.z>1);
  await p.keyboard.press('f');
  const xy=(x,y)=>p.evaluate(([x,y])=>project(x,y),[x,y]);
  const select=k=>p.locator('[data-tool='+k+']').click();
  const drag=async(a,...rest)=>{
    await p.mouse.move(...await xy(...a));await p.mouse.down();
    for(const b of rest)await p.mouse.move(...await xy(...b),{steps:7});
    await p.mouse.up();
  };
  await select('station');
  await drag([0,0],[.49,1.26],[1.75,2.48],[3.5,1.2]);
  const path=await p.evaluate(()=>activeTunnels[0].path);
  assert(path.length>5&&Math.abs(path.at(-1).x-3.5)<.04);
  assert(await p.evaluate(()=>c.buildings[1].k==='station'&&walks.some(r=>r.site===1)&&shuttles.length===1));
  await select('solar');
  await p.mouse.click(...await xy(1.31,.2));
  await select('solar');
  await p.keyboard.press('e');
  await drag([1.31,.2],[1.34,-1.76]);
  const moved=await p.evaluate(()=>c.buildings[2]);
  assert(Math.abs(moved.y+1.76)<.02);
  await p.keyboard.press('Control+z');
  const restored=await p.evaluate(()=>c.buildings[2]);
  assert(Math.abs(restored.x-1.31)<.02&&Math.abs(restored.y-.2)<.02);
  await p.reload();
  assert.deepEqual(await p.evaluate(()=>[activeTunnels[0].path,c.buildings[2]]),[path,restored]);
  await p.waitForFunction(()=>!changed&&!moved);
  assert(await p.evaluate(()=>{
    const bottom=$('vista').getBoundingClientRect().bottom;
    return live.every(i=>{
      const b=c.buildings[i];
      return project(b.x,b.y)[1]-heightOf(b)*unit>=bottom-2;
    });
  }));
  // The old basin ended at coordinate 13. Cross that boundary and build
  // on open ground without first laying a public tunnel.
  await p.evaluate(()=>panTo(19.37,-4.66,W/2,H*.52));
  await select('solar');
  await p.mouse.click(...await xy(19.37,-4.66));
  const outpost=await p.evaluate(()=>[c.buildings[3],groundAt(20,-5),connections.has(3)]);
  assert(outpost[2]&&Math.abs(outpost[0].x-19.37)<.03);
  await p.reload();
  assert.deepEqual(await p.evaluate(()=>[c.buildings[3],groundAt(20,-5),connections.has(3)]),outpost);
  console.log('Workers and station links, rotated picking, moving, undo and reloading passed');

  // A local edit must leave exactly the same buildings and connections as
  // repainting every cached surface. Allow small antialiasing differences.
  const paintCheck=await player(395,660);
  const differences=await paintCheck.evaluate(async()=>{
    const tick=()=>new Promise(resolve=>requestAnimationFrame(resolve));
    const checks=[];
    const reference=document.createElement('canvas');
    const ref=reference.getContext('2d',{alpha:false,willReadFrequently:true});
    async function compare(name){
      do{await tick()}while(changed||moved||preparing);
      let unexpected=0;
      for(const canvas of stage.children){
        const ctx=canvas.getContext('2d'),m=ctx.getTransform();
        reference.width=canvas.width;reference.height=canvas.height;
        ref.setTransform(m);
        paintMap(ref,{l:-m.e/m.a,t:-m.f/m.d,w:canvas.width/m.a,h:canvas.height/m.d});
        const pixels=g=>g.getImageData(0,0,canvas.width,canvas.height).data;
        const a=pixels(ctx),b=pixels(ref);
        for(let i=0;i<a.length;i+=4){
          if(Math.max(Math.abs(a[i]-b[i]),Math.abs(a[i+1]-b[i+1]),Math.abs(a[i+2]-b[i+2]))>32)unexpected++;
        }
      }
      checks.push([name,unexpected]);
    }
    settle();c.alloy=2000;c.legacy=[...plans,'second'];await tick();
    if(!place(point(1.17,.39),'home'))throw Error('Missing first house');
    await compare('home');
    zoomBy(1.28);await tick();
    zoomUntil=1;await tick();
    if(!detail)throw Error('Expected sharper map to be in progress');
    if(detail.ctx.canvas.isConnected)throw Error('Incomplete zoom layer is visible');
    panTo(.28,.17,W/2,H*.52);await tick();
    if(detail)throw Error('Pan failed to interrupt zoom refresh');
    zoomUntil=1;
    for(let i=0;i<20&&zoomUntil;i++)await tick();
    if(zoomUntil||unit!==paintedUnit||stage.firstChild!==base.canvas)throw Error('Unfinished zoom');
    await compare('zoom released');
    upgrade(1);await compare('extra floor');
    if(!place(point(.71,1.8),'station'))throw Error('Station rejected');
    await compare('new station');
    if(!place(point(3.4,1.65),'home',1))throw Error('Move rejected');
    await compare('moved house');
    demolish(2);await compare('station removed');
    undoEdit();await compare('junction restored');
    // Simulate a slow frame and check that reduced resolution is temporary.
    const originalWidth=base.canvas.width;
    slowUntil=performance.now()+3000;camera('turn');await tick();
    if(!coarse||base.canvas.width>=originalWidth)throw Error('Expected a smaller first pass');
    zoomUntil=1;
    for(let i=0;i<20&&zoomUntil;i++)await tick();
    if(coarse||base.canvas.width!==originalWidth)throw Error('Low resolution persisted');
    await compare('turn restored to full detail');
    if(!place(point(3.48,-.68),'solar'))throw Error('Missing power for the lab');
    await tick();panTo(6.7,.43,W/2,H/2);await tick();
    if(!patches.size||!place(point(7.21,.23),'lab'))throw Error('Missing outer lab');
    await compare('lab across cache boundary');
    undoEdit();await compare('lab removed');
    // A passing dust front must cover the viewport even after a long pan.
    // Changing solar output and the sky should leave the map cache intact.
    c.month=33;c.next=60;elapsed=0;
    const tiles=[...stage.children];
    for(const m of [34,39]){
      c.month=m-1;month();
      if(changed)throw Error('Weather invalidated the map');
      await tick();
      const haze=$('weather').getBoundingClientRect();
      if(m===34 ? haze.width!==W||haze.height!==H : haze.width!==0)throw Error('Wrong dust coverage');
      if(tiles.some((tile,i)=>tile!==stage.children[i]))throw Error('Replaced map during weather change');
    }
    return checks;
  });
  console.log('Pixels differing from full repaint',JSON.stringify(differences));
  assert(differences.every(([,n])=>n<40));
  await paintCheck.close();

  // A legacy city with road islands, upgrades, a survey and a pending order.
  const legacy=await p.evaluate(()=>{
    const old=start(0);
    for(const k of ['blocks','glass','polymer','rare'])delete old[k];
    for(const key of ['version','filters','chips','tunnels','buildings','visits','shows'])delete old[key];
    old.tiles=Array(N*N).fill(null);
    for(const [x,y,k,t=1] of [[0,0,'pad'],[1,0,'road'],[2,0,'pit',2],[4,3,'road'],[5,3,'solar'],[-1,2,'dig']]){
      old.tiles[at(x,y)]={k,t,age:k==='dig'?2:0};
    }
    old.order=[1,1,2];old.founded=true;old.known=[0,3];old.target=null;old.due=true;old.month=old.next=8;
    const due=restoreCity(structuredClone(old));
    old.freight={at:14,load:[0,2,1]};old.next=34;old.due=false;old.month=13;
    c=restoreCity(old);rebuild();
    const remote=c.buildings.findIndex(b=>b.k==='solar');
    const pit=c.buildings.find(b=>b.k==='pit');
    const wasConnected=connections.has(remote);
    const alloy=c.alloy;month();
    return [due.due,due.next,due.order,pit.t,wasConnected,c.tunnels.length,activeTunnels.length,c.alloy-alloy,
      c.remainder[materialKeys.indexOf('alloy')],isMade('Bus bars'),c.visits,c.freight,c.filters,c.chips];
  });
  // The reconnected solar array now makes bus bars. Its first batch uses
  // 0.01 alloy, leaving 85.99 of the 80 imported and six mined that month.
  assert.deepEqual(legacy,[true,8,[1,1,2,0,0,0,0,0,0,0],2,true,2,1,85,99,true,1,null,51,153]);
  // A prior free-placement save keeps every bend, the price paid and cargo in transit.
  const existing=await p.evaluate(()=>{
    const old=start(0);
    old.version=2;old.known=[];old.order=[0,1,0,1,0];old.freight={at:14,load:[0,2,0,0,1]};
    old.roads=[{path:[point(0,0),point(.4,1.83),point(1.36,2.12)],paid:3}];
    for(const key of ['tunnels','blocks','glass','polymer','rare'])delete old[key];
    const city=restoreCity(old);
    return [city.version,city.tunnels[0],city.order,city.freight.load,city.glass,
      restoreCity({...city,version:6}),restoreCity({...city,rare:-1})];
  });
  assert.deepEqual(existing,[5,{path:[{x:0,y:0},{x:.4,y:1.83},{x:1.36,y:2.12}],paid:{alloy:3}},
    [0,1,0,1,0,0,0,0,0,0],[0,2,0,0,1,0,0,0,0,0],22,null,null]);
  const migration=await p.evaluate(()=>{
    const old={...start(0),known:[],order:[1,1,2,2,0,0,0,0,0],version:3,controls:64,independent:26,won:true};
    for(const key of ['tooling','chips','remainder','focusLine'])delete old[key];
    const city=restoreCity(old);
    return [city.version,city.chips,city.tooling.every(n=>n===0),city.won,city.originalWin,city.independent,
      restoreCity({...city,tooling:[25]}),restoreCity({...city,focusLine:20}),restoreCity({...city,remainder:[0,0,0,0,100]})];
  });
  assert.deepEqual(migration,[5,64,true,false,true,0,null,null,null]);
  const conversion=await p.evaluate(()=>{
    const old={...start(0),version:4,founded:true,known:[0,1,3,4,7,6,9,11,14],science:4,target:15,independent:17,won:true};
    for(const k of ['built','legacy','guided','goal','robots'])delete old[k];
    old.order.pop();
    old.freight={at:14,load:old.order.slice()};
    old.buildings.push(...['pit','works','shop','bay','fab'].map((k,x)=>({k,t:2,x:x+1,y:1,age:0})));
    const saved=restoreCity(old);
    c=saved;rebuild();
    return [saved.version,c.built,c.won,c.independent,freeHands(),tierLimit(),unlocked('deep'),unlocked('core'),
      unlocked('fab'),unlocked('garden'),c.order.at(-1),c.freight.load.at(-1),c.science,c.target,
      restoreCity({...saved,robots:-1}),restoreCity({...saved,goal:'broken'})];
  });
  assert.deepEqual(conversion,[5,['pit','works','shop','bay','fab'],true,17,0,3,true,true,true,true,0,0,undefined,undefined,null,null]);
  console.log('Four generations of cities kept their buildings, unlocked plans, cargo, upgrades and tunnels');

  const data=await p.evaluate(()=>{
    function check(v,message){if(!v)throw Error(message)}
    const build=(x,y,k)=>{
      check(place(point(x,y),k),k+' at '+[x,y]+' failed');
      if(panel)hideSheet();
      return c.buildings.findIndex(b=>b&&b.x===x&&b.y===y);
    };
    const tick=n=>{for(let i=0;i<n;i++)month()};
    const reset=site=>{c=start(site);lastEdit=null;tool='';hideSheet();rebuild();found()};
    for(let i=0;i<sites.length;i++){
      reset(i);tick(4);check(!unlocked('garden')&&unlocked('pump'),'time cannot unlock buildings');
      build(-2,.1,'pump');check(stats.water>=8&&unlocked('garden')&&unlocked('air'),'ice first');
      tick(4);check(c.due&&c.month===8,'first stop');request(true);
      tick(26);check(c.due&&c.support===2,'dependent cycle');
      request(true);tick(26);check(c.support===1&&cost()<=budget(),'budget floor');
    }
    reset(0);
    const stock=()=>JSON.stringify(materialKeys.map(k=>c[k]));
    openSheet('roadmap');focusPlan='fab';renderSheet();
    check(sheet.querySelector('[data-do=planpit]').classList.contains('path'),'missing supply path');
    followPlan('fab');
    const mineId=build(2,0,'pit');
    openSheet('roadmap');
    check(sheet.querySelector('[data-do=planpit]').classList.contains('built')&&
          sheet.querySelector('[data-do=followfab]').innerText.includes('Solar'),'stale pinned roadmap');
    hideSheet();
    check(unlocked('kiln')&&!unlocked('fab')&&freeHands()===8,'mine unlocks');
    choose('kiln');undoEdit();
    check(!unlocked('kiln')&&!tool&&freeHands()===10,'undo must not keep an unearned plan or tool');
    build(2,0,'pit');demolish(mineId);
    check(unlocked('kiln')&&freeHands()===10,'clearing returns workers but keeps plans');
    reset(0);
    build(-2,0,'pump');
    const beforePower=stock();
    check(!place(point(-1,1),'garden')&&constraint('garden').includes('power')&&stock()===beforePower,'power cap');
    build(1,0,'solar');c.alloy=1000;c.blocks=500;
    for(const x of [1,2,3,4])build(x,2,'pit');
    const free=freeHands(),beforeLabor=stock();
    check(free===1&&!place(point(5,2),'pit')&&constraint('pit').includes('worker')&&stock()===beforeLabor,'crew cap');
    toggleShift(3);
    check(freeHands()===3&&sparePower()===13,'power and crew released');
    const extra=build(5,2,'pit');
    toggleShift(3);check(c.buildings[3].paused&&freeHands()===1,'cannot oversubscribe crew');
    demolish(extra);toggleShift(3);
    check(!c.buildings[3].paused&&freeHands()===1,'return crew to mine');
    const id=extra-1,beforeUpgrade=stock();
    check(place(point(4.2,1.7),'pit',id)&&freeHands()===free,'move must not charge twice');
    c.legacy=['second'];upgrade(id);
    check(c.buildings[id].t===1&&stock()===beforeUpgrade,'upgrade must respect staffing');
    demolish(id-1);upgrade(id);
    check(c.buildings[id].t===2&&freeHands()===1,'reassign workers after clearing');
    reset(0);
    const original=stock();
    c.glass=0;
    const depleted=stock();
    check(!place(point(4,.33),'solar')&&stock()===depleted&&live.length===1,'partial payment');
    c.glass=22;
    check(place(point(3,-1),'station')&&c.blocks===40&&c.alloy===72&&activeTunnels.length===1,'station materials');
    undoEdit();check(stock()===original&&!activeTunnels.length&&live.length===1,'station refund');
    const array=build(.99,.2,'solar'),paid=stock();
    c.legacy=['second'];c.glass=0;
    const low=stock();upgrade(array);
    check(c.buildings[array].t===1&&stock()===low,'upgrade without glass');
    c.glass=19;upgrade(array);check(c.buildings[array].t===2&&c.glass===15,'upgrade price');
    const beforeClear=stock();demolish(array);
    check(c.glass===16,'salvage');undoEdit();
    check(beforeClear===stock()&&c.buildings[array].t===2&&paid!==beforeClear,'salvage undo');
    reset(0);
    c.order=[1,1,2,2,0,1,1,1,1,1];
    support(-2,'Test');check(cost()<=budget(),'trim a multi-material draft');
    reset(0);
    const dig=build(-1,2,'dig');
    tick(4);check(c.samples[0]===0,'survey');sendFind();check(c.support===4&&budget()===120,'return');
    demolish(dig);const second=build(-1,2,'dig');
    check(c.buildings[second].sample!==0&&c.buildings[second].duration>4,'duplicate or instant sample');
    check(!place(point(.01,.01),'solar'),'overlap with the ship');
    check(!place(point(1,0),'fab'),'locked fab');
    // Move a mine across sector boundaries. Its kiln should lose and
    // recover the bonus with the tunnel network kept intact.
    reset(0);c.blocks=80;
    build(-2.2,0,'station');
    const link=activeTunnels[0];
    const mine=build(1,.33,'pit');
    build(2.4,.30,'kiln');
    check(stats.glass===4,'nearby mine');
    check(place(point(4.2,.45),'pit',mine)&&stats.glass===4,'across sector');
    check(place(point(4.9,.45),'pit',mine)&&stats.glass===2,'lost kiln bonus');
    undoEdit();
    check(stats.glass===4&&activeTunnels[0]===link,'reused tunnel after undo');
    const snapshot=()=>JSON.stringify([live,walks,activeTunnels,[...connections].map(([i,v])=>[i,v.dist,v.terrain]),report()]);
    const cached=snapshot();
    network();
    check(snapshot()===cached,'cached and rebuilt network differ');
    // Stations are optional. Cars keep every site supplied without one.
    reset(0);c.legacy=['shop'];c.pop=24;
    build(2,0,'pit');build(1.4,1.7,'shop');
    check(walks.length===2&&!activeTunnels.length&&walks.some(r=>r.site),'automatic work shifts');
    const startCount=()=>capacity(output(),c.pop,c.month,c,true).products;
    check(startCount()===1,'single workshop');
    const firstStop=build(3,1.7,'station'),secondStop=build(3,3,'station');
    check(startCount()===2&&stats.served.shop===1,'overlapping stations stacked');
    check(live.length===5&&activeTunnels.length===2&&shuttles.length===2,'automatic tunnel');
    const routeMap=snapshot();
    check(place(point(8,2),'station',firstStop)&&startCount()===2,'move a stop');
    undoEdit();check(snapshot()===routeMap,'undo move');
    demolish(firstStop);check(activeTunnels.length===1&&live.length===4&&activeTunnels[0].path[0]===c.buildings[0]&&startCount()===2,'reroute to hub');
    check(place(point(8,2),'station',secondStop)&&startCount()===1,'outside station reach');
    undoEdit();check(startCount()===2,'station reach after undo');
    c.pop=8;check(startCount()===1,'an extra slot still needs its own crew');c.pop=24;
    demolish(secondStop);check(!activeTunnels.length&&live.length===3&&startCount()===1,'last station');
    undoEdit();check(activeTunnels.length===1&&startCount()===2,'restore station');
    const stockBefore=stock();
    const remote=build(23.65,-1.1,'solar');
    check(connections.has(remote)&&live.length===5,'distant power connection');
    undoEdit();check(stockBefore===stock(),'no delivery fee');

    // A mature city exercises industry dependencies, Earth projects and long dust windows.
    reset(0);c.legacy=[...plans,...Object.keys(advances)];
    for(const k of materialKeys)c[k]=5000;
    c.pop=120;rebuild();
    for(const [k,x,y,t=1] of [
      ['core',1.7,-2.54],['core',1.9,2.66],['pit',2,0,2],['pump',-2,0,2],['works',3,.6,2],['shop',3.35,-1.65],['fab',2.8,-2.94],
      ['lab',.9,-3.2],['air',-1.18,-1.8,2],['garden',-2.45,1.1,2],
      ['garden',-2.63,-.94,2],['park',-1.2,2.28],['home',-.54,1.1,3],['market',.12,2.3,2],
      ['home',-1.3,3.27,3],['home',1,1.32,3],['studio',-.2,-1.3],['home',1.8,-.95,3],
      ['board',-2.5,-2],['solar',-3.87,-1.4],['solar',-4.24,-.37],['solar',-4.3,.7],
      ['kiln',2.62,1.68],['chem',-1.16,-.54],['pump',2,-3.74,2],['air',-.49,3.93,2],['market',1.13,3.95],
      ['mill',-4.68,-2.54],['clinic',2.72,3.9],['bay',4.73,-.55]
    ]){
      const id=build(x,y,k);
      for(let i=1;i<t;i++)upgrade(id);
    }
    c.pop=120;c.month=20;c.next=34;tool='';hideSheet();rebuild();
    check(materialKeys.length===5&&!materialKeys.includes('chips')&&goods.size===500,'feedstocks and goods');
    check(lines.length===20&&lines.every(l=>l.items.length===25),'catalog size');
    for(const line of lines)for(const item of line.items){
      check(goods.get(item.title)===item,'duplicate product '+item.title);
      check(Object.keys(item.bill).length&&Object.entries(item.bill).every(([k,n])=>materialKeys.includes(k)&&n>0),'bad recipe '+item.title);
      check(item.parts.every(p=>p.line<item.line),'circular part '+item.title);
    }
    for(const order of [defaultOrder,...queues]){
      check(new Set(order).size===20&&order.length===20,'missing or repeated line');
      check(order.every((id,i)=>lines[id].inputs.every(other=>order.indexOf(other)<i)),'supplier scheduled too late');
    }
    check(!stats.healthy&&stats.products===0&&stats.spares===15,'the buildings alone cannot win');
    const fullPrice=buildCost('station');
    const sample=terrainPoint(c.terrain.indexOf('find0'));
    check(findSurvey(sample).duration===4&&tunnelRate()===1,'early equipment');
    const single={...c,focusLine:1,tooling:c.tooling.slice(),remainder:c.remainder.slice(),pop:8};
    const lone={...output(),jobs:8,assigned:2,counts:{shop:1}};
    const first=capacity(lone,8,0,single,true);consume(single,first);
    check(first.active[0]===1&&first.products===1,'first filter takes priority');
    const next=capacity(lone,8,1,single,true);consume(single,next);
    check(next.active[1]===1&&next.active[0]===1,'pinned tools take the next slot');
    check(single.remainder[0]===99&&next.free.alloy%100===99,'lost fractional alloy');
    const saved=restoreCity(JSON.parse(JSON.stringify(single)));
    check(saved.tooling[1]===1&&saved.focusLine===1&&saved.remainder[0]===99,'lost work during save');
    c.tooling.fill(25);c.tooling[19]=24;rebuild();
    check(!stats.healthy&&stats.products===499&&stats.local===99&&stats.spares===1,'one missing product');
    check(capacity(output(),120,34,c,true).products===500&&c.tooling[19]===24,'commission did not preview');
    c.tooling[19]=25;rebuild();
    check(stats.healthy,'late city '+JSON.stringify(stats));
    const factory=c.buildings.findIndex(b=>b?.k==='kiln');
    toggleShift(factory);
    check(!stats.glass&&!stats.healthy&&!stats.chipsLocal,'paused factories stopped');
    toggleShift(factory);check(stats.healthy,'factory restored');
    c.robots=2;const crowded=capacity(output(),stats.assigned-3,34);
    check(crowded.staff<1&&crowded.glass>0&&crowded.rare>0&&crowded.air===stats.air,'partial crew preserves basic services');
    const team=c.robots,costs=robotBill(),spares=c.chips;
    assembleRobot();check(c.robots===team+1&&c.chips===spares-costs.chips&&costs.chips===1,'local assembly and discount');
    const reserved=c.chips;c.chips=0;assembleRobot();
    check(c.robots===team+1&&c.chips===0,'robot assembly needs chips');c.chips=reserved;
    check(materialKeys.every(k=>stats[k]>0),'missing output');
    check(findSurvey(sample).duration===2&&tunnelRate()===.5,'local equipment');
    const quote=buildCost('station'),originalStock=stock();
    check(quote.blocks===4&&quote.alloy===4&&fullPrice.blocks===8,'tunnel borer price');
    check(place(point(10,0),'station')&&c.buildings.at(-1).paid.alloy===quote.alloy,'station payment');
    undoEdit();check(stock()===originalStock,'discounted station undo');
    const weak=capacity({...output(),rare:2},120,34);
    check(!weak.healthy&&weak.products<500&&weak.spares>0,'rare metal stock hides insufficient mining');
    const remoteKiln=capacity({...output(),glass:2},120,34);
    check(!remoteKiln.healthy&&!remoteKiln.chipsLocal&&remoteKiln.products===425,'low glass should stop chips, robotics and computers');
    const dark=capacity({...output(),firm:0,dust:0},120,34);
    check(dark.products===0&&!dark.healthy,'unpowered products');
    // Drinking water first, then two units for polymers and eight for chips.
    const supply=output();
    for(let extra=-1;extra<=11;extra++){
      const result=capacity({...supply,water:c.pop+extra},c.pop,34);
      const chemWater=extra>=2?2:0,fabWater=extra>=10?8:0;
      check(result.water===c.pop+extra-fabWater-chemWater,'drinking water allocation');
      check(result.chipsLocal===!!fabWater&&result.gross.polymer===(chemWater?300:0),'industrial water');
      check(result.healthy===(extra>=10),'independence before all materials are local');
    }
    for(const [machine,k] of [['chem','polymer'],['kiln','glass'],['pit','rare']]){
      const id=c.buildings.findIndex(b=>b?.k===machine);
      demolish(id);check(!stats.healthy&&!stats[k],machine+' still producing');
      if(machine!=='chem')check(!stats.chipsLocal,'chips require glass and rare metals');
      undoEdit();check(stats.healthy,'plant undo');
    }
    for(const machine of ['mill','clinic','bay','lab','board','works','shop']){
      const i=c.buildings.findIndex(b=>b?.k===machine);
      demolish(i);check(stats.products<500&&!stats.healthy&&stats.spares>0,'missing '+machine);
      if(machine==='bay')check(tunnelRate()===.75&&findSurvey(sample).duration===4,'equipment still active');
      if(machine==='shop')check(tunnelRate()===1,'drill rebate without tools');
      if(['lab','board','works','shop'].includes(machine))check(!stats.chipsLocal,'missing chip supplier '+machine);
      undoEdit();check(stats.products===500,'restore '+machine);
    }
    const fab=c.buildings.findIndex(b=>b.k==='fab');
    demolish(fab);check(stats.chipUse===1&&!stats.chipsLocal,'imported chips');
    c.chips=2;check(!safeCycle(),'do not skip with 2 months left');
    undoEdit();check(stats.chipsLocal&&stats.chipUse===0,'local controllers');
    tick(3);check(c.support===4&&c.shows.includes(1),'first harvest');
    tick(11);check(!c.due&&c.next===60,'safe window during dust');
    tick(11);check(c.independent===25&&!c.won,'trial ended early');
    const clinic=c.buildings.findIndex(b=>b?.k==='clinic');
    demolish(clinic);tick(1);
    check(!c.won&&!c.independent&&stats.products<500,'supply interruption must reset the trial');
    undoEdit();check(stats.healthy,'clinic repair');
    tick(26);check(c.won&&c.support===5,'26 month trial');
    hideSheet();
    // Winning on a manual stop must not erase the request or the celebration.
    const finished=structuredClone(c);
    c.won=false;c.independent=25;c.skip=true;c.next=c.month+1;
    tick(1);check(c.won&&c.due&&c.celebrate&&panel==='flight','launch and trial overlap');
    c=restoreCity(JSON.parse(JSON.stringify(c)));
    request(true);check(!c.celebrate&&panel==='won','deferred celebration lost on reload');
    hideSheet();
    c.won=false;c.independent=25;c.freight={at:c.month+2,load:[0,1,0,0,0,0,0,0,0]};
    tick(2);check(!c.won&&!c.independent&&!c.freight,'arrival month counted as local');
    tick(1);check(c.independent===1,'trial did not restart');
    c=finished;rebuild();
    c.skip=true;tick(14);check(c.due,'manual request override');request(true);
    const level=c.support;tick(3);check(c.support===level,'no premiere replay reward');
    return [c.pop,c.built.length];
  });
  console.log('Late city',data);
  // Move the kiln away from ore. Three linked production lines must go
  // offline even while imported glass is sitting in the warehouse.
  const blocked=await p.evaluate(()=>{
    const kiln=c.buildings.findIndex(b=>b?.k==='kiln');
    if(!place(point(3.81,1.67),'kiln',kiln))throw Error('Cannot move kiln');
    openSheet('products');
    return [stats.products,stats.gross.glass,c.glass>0];
  });
  assert.deepEqual(blocked,[425,200,true]);
  assert.equal(await p.locator('.lineCard.paused').count(),3);
  await snap(p,'bottleneck');
  await p.locator('[data-do=line17]').click();
  assert.match(await p.locator('.fixLine').innerText(),/More glass/);
  await p.locator('[data-do=close]').click();
  await p.keyboard.press('Control+z');
  assert.equal(await p.evaluate(()=>stats.products),500);
  await p.evaluate(()=>{tool='';$('toast').hidden=true;update();changed=true;cam.z=.95;scaleMap()});
  await p.waitForFunction(()=>!popEffects.length&&!landing&&!departure);
  await snap(p,'city');
  await p.locator('#home').click();await p.locator('[data-cam=sun]').click();
  await snap(p,'night');
  // Carry the actual clock to the next delivery boundary. The planner must
  // predict supplies, filters, finished chips and all five materials, even after crew return, shortages or new floors.
  const cases=await p.evaluate(()=>{
    let count=0;
    function check(ok,msg){if(!ok)throw Error(msg+' case '+count)}
    for(const pop of [8,11,23])for(const site of [0,4])for(const month0 of [8,34])for(const filters of [1,9,37])for(const chips of [9,95])for(const cargo of [0,1]){
      c=start(site);c.founded=true;c.month=c.next=month0;
      c.pop=pop;c.stock=177;c.filters=filters;c.chips=chips;
      c.built=['pit','pump','home','works','garden','market','air','lab','shop'];
      c.buildings.push(...[
        ['home',1,0],['market',1,1],['park',0,1],['solar',-1,0],
        ['pump',-2,0],['garden',-1,-1],['air',0,-1],['pit',1,-1],['dig',-1,2],['shop',-.44,.96],['kiln',1.4,0]
      ].map(([k,x,y])=>({k,x,y,t:1,age:0,...(k==='dig'?{sample:0,duration:4}:{})})));
      if(cargo)c.buildings.push({k:'station',x:-1,y:2.2,t:1,paid:{alloy:8,blocks:8}});
      c.due=true;c.order=[1,0,1,2,1,0,0,0,0,1];rebuild();
      const state=JSON.stringify(c),trip=forecast(cargo?c.order:null);
      check(JSON.stringify(c)===state,'preview mutated the city');
      request(!cargo);
      let firstShortage=0;
      while(c.month<trip.through){
        if(c.due)request(true);
        month();if(c.shortage&&!firstShortage)firstShortage=c.month;
      }
      check(trip.people===c.pop&&trip.reserve===c.stock&&trip.filters===c.filters&&trip.chips===c.chips&&trip.robots===c.robots,'projection diverged');
      check(materialKeys.every((k,i)=>c[k]===trip.materials[i]),'material forecast diverged');
      check(trip.tooling.every((n,i)=>n===c.tooling[i])&&trip.remainder.every((n,i)=>n===c.remainder[i]),'manufacturing forecast diverged');
      const first=Math.min(...['Supplies','Air filters','Chips'].map(k=>trip.losses[k]||Infinity));
      check(firstShortage===(Number.isFinite(first)?first:0),'wrong warning date');
      count++;
    }
    return count;
  });
  console.log(cases,'live forecast comparisons passed');
  await p.close();
  // A second city grows entirely through player actions. Only the clock is accelerated.
  const fresh=await player(1200,820);
  const run=await fresh.evaluate(()=>{
    const history=[];
    let midway,firstBatch;
    const album=document.createElement('canvas');
    album.width=1640;album.height=1250;
    const ink=album.getContext('2d');
    ink.fillStyle='#101d30';ink.fillRect(0,0,album.width,album.height);
    function capture(index,title,zoom){
      const old=cam.z;
      cam.z=zoom;scaleMap();scenery();
      const x=20+index%2*810,y=20+Math.floor(index/2)*610;
      ink.save();ink.beginPath();ink.roundRect(x,y,790,505,18);ink.clip();
      const dpr=base.canvas.width/(W+margin*2);
      ink.drawImage(base.canvas,margin*dpr,(margin+29)*dpr,W*dpr,767*dpr,x,y,790,505);
      if(!$('weather').hidden){
        ink.fillStyle=getComputedStyle($('weather')).backgroundColor;
        ink.fillRect(x,y,790,505);
      }
      ink.drawImage($('vista'),0,29*pixel,W*pixel,$('vista').height-29*pixel,x,y,790,($('vista').height/pixel-29)*505/767);
      ink.restore();
      ink.textBaseline='middle';ink.fillStyle='#fff7e7';ink.font='bold 33px Arial';
      ink.fillText(title,x+6,y+550);
      ink.textAlign='right';ink.font='bold 22px Arial';ink.fillStyle='#ffcd81';
      ink.fillText('MONTH '+c.month+'    /    '+c.pop+' PEOPLE',x+784,y+550);
      ink.textAlign='left';
      cam.z=old;scaleMap();
    }
    let requests=0;
    function check(ok,message){
      if(!ok)throw Error(message+' at month '+c.month+' with '+c.alloy+' alloy, '+c.pop+' residents, '+JSON.stringify(stats));
    }
    function step(){
      check(c.month<440,'deadline');
      if(c.due){
        // The studio spends four chips. Top up on the first launch,
        // otherwise the next ship arrives a month too late.
        if(c.month===8)c.order=[1,2,1,2,1,0,1,0,0,0];
        else if(c.month===34)c.order=[0,1,1,0,2,0,0,1,0,1];
        else{
          const chips=stats.chipsLocal?0:2;
          c.order=[0,0,1,0,chips,0,0,0,0,0];
          if(cost()+20<=budget())c.order[0]=1;
        }
        check(cost()<=budget(),'draft exceeds budget');
        request(false);requests++;
      }
      const trial=!firstBatch&&stats.counts.shop&&!stats.filtersLocal?JSON.stringify(c):null;
      month();
      if(trial&&stats.filtersLocal&&!c.due)firstBatch=trial;
      if(!midway&&stats.products>=250&&!c.due)midway=JSON.stringify(c);
      check(!c.shortage,'missing '+c.shortage);
    }
    function build(k,x,y){
      const p=point(x,y),before=c.buildings.length;
      check(unlocked(k),'locked '+k);
      while(constraint(k)||c.due)step();
      check(place(p,k),k+' '+x+','+y);
      if(panel)hideSheet();
      check(connections.has(before),'no access at '+x+','+y);
      if(!history.some(row=>row[0]===k))history.push([k,c.month]);
      return before;
    }
    function expand(id,t=2){
      while(c.buildings[id].t<t){
        check(canGrow(c.buildings[id]),'cannot upgrade');
        while(c.due||constraint(c.buildings[id].k,upgradePrice(id)))step();
        if(c.buildings[id].t<t)upgrade(id);
      }
    }
    found();capture(0,'Buried Starship',2.76);
    build('station',-3.08,.17);
    build('solar',-3.75,1.65);build('dig',-1,2);
    const mine=build('pit',2,.08);
    build('pump',-2,0);
    const homes=[build('home',1.07,-.33)];capture(1,'First mine',1.4);
    while(!c.samples.length)step();sendFind();
    const farms=[build('garden',-2.15,1.24)];

    build('station',3.56,-.53);
    build('shop',4.19,.66);
    build('solar',-4.65,1.15);
    const works=build('works',3.08,1.65);build('kiln',2.25,1.21);
    const firstPump=c.buildings.findIndex(b=>b.k==='pump');
    const oxygen=[build('air',-.86,-.42)];
    build('solar',-4.35,2.62);build('chem',-1.63,-1.05);farms.push(build('garden',-2.63,-.78));
    build('market',1.2,-1.46);build('park',.18,-1.23);
    build('station',-.8,3.25);
    build('studio',2.5,-2.59);
    capture(2,'Studio district',1.05);
    build('lab',-1.75,-2);
    expand(works);expand(mine);
    build('core',-3.12,-1.94);
    build('core',.08,1.96);

    const well=build('pump',-4.1,.14);
    oxygen.push(build('air',-.9,-2.97));
    homes.push(build('home',.12,-2.45),build('home',2.28,-1.16),build('home',1.08,-2.62));
    build('market',1.05,-3.73);
    for(const id of [firstPump,well,...farms,...oxygen])expand(id);
    for(const id of homes)expand(id,3);
    build('board',.73,3.55);
    build('fab',1.56,3);
    build('mill',-3.85,-.94);
    build('clinic',-2.17,-3.26);
    build('bay',3.68,-1.42);
    while(!c.won)step();
    check(plans.every(k=>c.built.includes(k)&&unlocked(k))&&!c.legacy.length,'missing construction milestone');
    check(!c.due&&c.independent>=26&&c.visits===requests,'dependent');
    check(materialKeys.every(k=>stats[k]>0&&report(34)[k]>0),'imported construction materials');
    check(stats.filtersLocal&&stats.chipsLocal&&stats.healthy&&report(34).healthy,'local industry');
    check(stats.products===500&&!stats.spares&&c.tooling.every(n=>n===25),'all 500 products');
    check(c.shows.length>0&&c.sent.length>0,'Earth support');
    check(panel==='won','missing independence view');
    capture(3,'Independence',.94);
    return {album:album.toDataURL().split(',')[1],midway,firstBatch,requests,history,products:stats.products,months:c.month,residents:c.pop};
  });
  writeFileSync('gallery/journey.png',Buffer.from(run.album,'base64'));
  const {midway,firstBatch}=run;
  delete run.album;delete run.midway;delete run.firstBatch;
  console.log('Single ship to independence',JSON.stringify(run));
  await fresh.waitForFunction(()=>!popEffects.length&&!landing&&!departure);
  assert(await fresh.locator('#hud').isHidden());
  await snap(fresh,'independence');
  await fresh.getByRole('button',{name:'Keep building'}).click();
  assert(await fresh.evaluate(()=>c.won&&!panel));
  assert(await fresh.locator('#hud').isVisible());
  await fresh.evaluate(()=>openSheet('earth'));
  await snap(fresh,'broadcasts');
  await fresh.evaluate(()=>hideSheet());
  // Replay the first filter at phone scale. The icon belongs to the
  // workshop and only appears when the product is first commissioned.
  assert(firstBatch);
  const opening=await player(390,844,1,firstBatch);
  assert(await opening.evaluate(()=>{
    const plant=c.buildings.find(b=>b?.k==='shop');
    cam.z=1.64;scaleMap();panTo(plant.x,plant.y,W*.62,H*.55);
    month();
    const effect=popEffects.find(e=>e.id===filtersLine);
    if(!effect||effect.p!==plant||effect.done)return false;
    effect.time-=400;
    return stats.filtersLocal;
  }));
  await snap(opening,'first-batch');
  await opening.close();
  // Selecting a tool changes no production or shipment. Even a partially
  // supplied city should do zero forecast work while browsing the dock.
  const progress=await player(375,667,1,midway);
  const swipe=await progress.context().newCDPSession(progress);
  const trayPoint=(type,x)=>swipe.send('Input.dispatchTouchEvent',{type,touchPoints:x?[{x,y:610,id:1}]:[]});
  // The first tap during a fling can stop momentum instead of opening a sheet.
  await progress.evaluate(()=>tray.addEventListener('scrollend',()=>window.trayStopped=true,{once:true}));
  await trayPoint('touchStart',289);
  for(const x of [265,235,205,175,145,115,85])await trayPoint('touchMove',x);
  await trayPoint('touchEnd');
  await progress.waitForFunction(()=>window.trayStopped&&tray.scrollLeft>10);
  assert.equal(await progress.evaluate(()=>tool),'');
  assert(await progress.evaluate(()=>{
    const normal=forecast;
    let calls=0;
    forecast=(...args)=>{calls++;return normal(...args)};
    choose('solar');choose('pump');choose('');
    forecast=normal;
    return calls===0&&stats.products>=250&&stats.products<500;
  }));
  await progress.locator('[aria-label="Materials"]').tap();
  assert.equal(await progress.locator('.inventory').count(),5);
  await progress.locator('.catalog').tap();
  await snap(progress,'midway');
  assert(await progress.evaluate(()=>{
    const art=sheet.querySelector('.lineCard .goodsArt');
    month();
    return panel==='products'&&art&&art===sheet.querySelector('.lineCard .goodsArt')&&
      $('goodsTotal').textContent===stats.products+' / 500'&&
      Array.from(sheet.querySelectorAll('.lineCard')).every((b,i)=>+b.dataset.count===stats.active[i]);
  }));
  await progress.close();
  await fresh.evaluate(()=>{$('toast').hidden=true;recenter();update()});
  await snap(fresh,'settlement');
  await fresh.locator('[data-tool=station]').click();
  await fresh.mouse.move(...await fresh.evaluate(()=>project(2.98,2.93)));
  assert(await fresh.evaluate(()=>tool==='station'&&hover&&!quote(hover,tool).fail&&
    neighboring(hover).some(i=>stationServes(hover,c.buildings[i]))));
  await snap(fresh,'station');
  await fresh.locator('[data-tool=station]').click();
  await fresh.getByRole('button',{name:'Materials',exact:true}).click();
  await snap(fresh,'production');
  await fresh.locator('[data-do=close]').click();
  await fresh.locator('#home').tap();
  await fresh.getByRole('button',{name:'Fit city'}).tap();
  for(const [width,height] of [[320,568],[375,667],[667,375],[844,390]]){
    await fresh.setViewportSize({width,height});
    await fresh.waitForFunction(([w,h])=>W===w&&H===h&&!changed&&!moved&&!zoomUntil,[width,height]);
    await snap(fresh,'compact-'+width);
    if(width<400){
      await fresh.locator('#metrics .metric').first().tap();
      assert.match(await fresh.locator('.outputs').innerText(),/5 \/ 5/);
      assert.equal(await fresh.locator('.rates .mint').count(),5);
      assert(await fresh.evaluate(()=>sheet.scrollWidth<=sheet.clientWidth+1&&sheet.scrollHeight<=sheet.clientHeight+1));
      await snap(fresh,'local-'+width);
      await fresh.locator('.catalog').tap();
      assert.equal(await fresh.locator('.complete').count(),20);
      assert(await fresh.evaluate(()=>sheet.scrollWidth<=sheet.clientWidth+1&&sheet.scrollHeight<=sheet.clientHeight+1));
      await snap(fresh,'products-'+width);
      await fresh.locator('[data-do=line19]').tap();
      await fresh.locator('[data-do=item24]').tap();
      assert.equal(await fresh.locator('.recipe h3').innerText(),'Habitat computers');
      assert(await fresh.evaluate(()=>sheet.scrollWidth<=sheet.clientWidth+1&&sheet.scrollHeight<=sheet.clientHeight+1));
      await snap(fresh,'computer-'+width);
      await fresh.locator('[data-do=close]').tap();
    }
    const collisions=await fresh.evaluate(()=>{
      const areas=['home','metrics','earth','clock','mission','dock'].map(id=>[id,$(id).getBoundingClientRect()]);
      const issues=[];
      for(const item of document.querySelectorAll('.metric')){
        if(!item.querySelector('svg')?.getBoundingClientRect().width)issues.push('missing icon '+item.title);
        if(item.scrollWidth>item.clientWidth+1)issues.push(item.title+' clipped');
      }
      if($('hud').offsetHeight>90)issues.push('tall status bar');
      for(const [i,[id,r]] of areas.entries()){
        if(r.left<0||r.top<0||r.right>W+1||r.bottom>H+1)issues.push(id);
        if(id!=='dock'&&$(id).scrollWidth>$(id).clientWidth+1)issues.push(id+' clipped');
        for(const [other,b] of areas.slice(i+1)){
          if(r.left<b.right&&r.right>b.left&&r.top<b.bottom&&r.bottom>b.top)issues.push([id,other]);
        }
      }
      return issues;
    });
    assert.deepEqual(collisions,[]);
    const clipped=await fresh.evaluate(()=>c.buildings.filter(Boolean).flatMap(b=>{
      const [x,y]=project(b.x,b.y);
      const roof=y-heightOf(b)*unit;
      return x>0&&x<W&&roof>$('below').getBoundingClientRect().bottom&&y<$('dock').getBoundingClientRect().top
        ? [] : [[b.k,x,roof,y,W,H]];
    }));
    assert.deepEqual(clipped,[]);
  }
  await fresh.setViewportSize({width:1200,height:820});
  await fresh.waitForFunction(()=>W===1200&&H===820);
  await fresh.evaluate(()=>recenter());
  await fresh.waitForFunction(()=>!changed&&!moved&&!zoomUntil&&!preparing);
  const cdp=await fresh.context().newCDPSession(fresh);
  await cdp.send('Emulation.setCPUThrottlingRate',{rate:4});
  // Diagnostic only. Shared virtual machines and physical mobile GPUs differ.
  const measureCity=async(inProgress)=>{
    const results=[];
    const paint=paintMap;
    let work=0,redraws=0,partial=0,full=0,peak=0;
    paintMap=(...args)=>{
      const begin=performance.now();
      if(args[0]===base&&args[1].w>=W+margin*2)full++;
      else partial++;
      paint(...args);redraws++;work+=performance.now()-begin;
    };
    async function measure(title,n,move){
      const times=[],paintTimes=[],stalls=[],actions=[];
      partial=0;peak=0;full=0;
      let lastFrame=performance.now();
      for(let i=0;i<n;i++){
        const old=redraws;
        work=0;
        const start=performance.now();
        move(i);
        const duration=performance.now()-start;
        if(duration>=1)actions.push([i,Math.round(duration*10)/10]);
        await new Promise(resolve=>requestAnimationFrame(resolve));
        const t=performance.now(),interval=t-lastFrame;
        lastFrame=t;
        times.push(interval);
        peak=Math.max(peak,patches.size);
        if(redraws>old)paintTimes.push(work);
        if(interval>45)stalls.push([i,Math.round(interval),Math.round(work)]);
      }
      times.sort((a,b)=>a-b);
      const ms=t=>Math.round(t*10)/10;
      results.push({title,frames:n,partial,full,peak,median:ms(times[Math.floor(n*.5)]),p95:ms(times[Math.floor(n*.95)]),
        max:ms(times.at(-1)),redraws:paintTimes.length,paintMax:ms(Math.max(0,...paintTimes)),slow:stalls.length,stalls:stalls.slice(0,6),
        actions:actions.sort((a,b)=>b[1]-a[1]).slice(0,6)});
    }
    await measure('Pan',72,i=>panTo(Math.sin(i/10),cam.y,W/2,H*.52));
    await measure('Across the valley',180,i=>panTo(5*Math.sin(i/28),2*Math.cos(i/28),W/2,H*.52));
    await measure('Recenter',2,i=>{if(!i)recenter()});
    await measure('Zoom',48,i=>zoomBy(i<24?1.025:1/1.025));
    // Also time the release, after the camera stops at a different scale.
    await measure('Stop after zoom',38,i=>{if(i<8)zoomBy(1.032)});
    await measure('Fit and turn',65,i=>{
      if(!i)camera('focus');
      else if(i<=32&&i%8===0)camera('turn');
    });
    if(coarse||detail)throw Error('Camera never settled');
    await measure('Plan and build',36,i=>{
      if(i===0)choose('solar');
      if(i===8&&!place(point(6.18,.83)))throw Error('Expected free ground');
      if(i===16)undoEdit();
      if(i===20)choose('pump');
      if(i===24)choose('pit');
      if(i===28)choose('');
    });
    // A separate stress fixture. The playthrough above has already completed
    // and all gallery shots come from that unassisted city.
    const previous=c;
    c={...c,buildings:[c.buildings[0]],tunnels:[],pop:350,robots:14,history:c.history.slice()};
    const kinds=['home','home','market','garden','lab','core','air','pump','solar','park','works','fab'];
    for(let r=1;r<=11;r++)for(let i=0;i<r*6;i++){
      const a=i*Math.PI/(r*3)+r*.23;
      const k=c.buildings.length%13===0?'station':kinds[(i+r)%kinds.length];
      c.buildings.push({k,x:r*1.13*Math.cos(a),y:r*1.13*Math.sin(a),t:k==='home'?3:1,age:0});
    }
    rebuild();recenter();
    if(live.length!==397||activeTunnels.length!==30||walks.length!==10||shuttles.length!==4)throw Error('Invalid large settlement fixture');
    await new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)));
    await measure('397 buildings',120,i=>panTo(4.7*Math.sin(i/23),2*Math.sin(i/34),W/2,H*.52));
    elapsed=0;
    await measure('Large city edit',36,i=>{
      if(i===4||i===20)demolish(1,false);
      if(i===12||i===28)undoEdit();
    });
    if(live.length!==397||lastEdit)throw Error('Large city edit did not undo');
    if(inProgress){
      // Production can be more demanding before independence. A forecast
      // simulates crews, new lines and Earth supplies for up to 57 months.
      c=restoreCity(JSON.parse(inProgress));rebuild();recenter();
      await new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)));
      elapsed=0;
      const startMonth=c.month;
      await measure('Production and cargo',52,i=>{
        if(i===0)openSheet('products');
        if(i===6)month();
        if(i===12)openLine(chipLine);
        if(i===18)openSheet('flight');
        if(i===24||i===36)sheet.querySelector('[data-do=cargo6]').click();
        if(i===30||i===42)sheet.querySelector('[data-do=cargo7]').click();
        if(i===48)hideSheet();
      });
      results.at(-1).month=startMonth+1;
      results.at(-1).weatherChange=dust(startMonth)!==dust(startMonth+1);
      if(panel||cargoChoice!==7||stats.products>=goalGoods)throw Error('Expected mid-game cargo planner');
    }
    c=previous;rebuild();recenter();
    paintMap=paint;
    return results;
  };
  const motion=await fresh.evaluate(measureCity);
  console.log('4x CPU slowdown (ms). Stalls list frame, interval and scene paint. Actions list frame and synchronous time.');
  for(const result of motion)console.log('Motion',JSON.stringify(result));
  assert(motion[1].partial>0&&motion[1].peak<50);
  assert(motion[3].redraws<10);
  const release=motion.find(m=>m.title==='Stop after zoom');
  assert(release.partial>0&&release.full===0);
  assert.equal(motion.find(m=>m.title==='Plan and build').full,0);
  const gaps=await fresh.evaluate(async()=>{
    const holes=[];
    for(const [a,b] of [[-4.8,.31],[2.73,-3.9],[-.9,5.23],[0,0]]){
      panTo(a,b,W/2,H*.52);
      await new Promise(resolve=>requestAnimationFrame(resolve));
      const areas=[...stage.children].map(canvas=>canvas.getBoundingClientRect());
      for(let y=0;y<H;y+=19)for(let x=0;x<W;x+=23){
        if(!areas.some(r=>x>=r.left&&x<=r.right&&y>=r.top&&y<=r.bottom))holes.push([a,b,x,y]);
      }
    }
    return holes;
  });
  assert.deepEqual(gaps,[]);
  // Fewer CSS pixels do not necessarily mean less rendering work. A small
  // high-density phone needs many more pixels per tunnel and building.
  const saved=await fresh.evaluate(()=>JSON.stringify(c));
  await fresh.close();
  // A dedicated context keeps screenshots from resetting CDP viewport overrides.
  const retina=await player(375,667,2,saved);
  await retina.waitForFunction(()=>c.won&&!changed&&!moved&&!zoomUntil&&!preparing);
  await snap(retina,'retina');
  const dimensions=()=>retina.evaluate(()=>[W,H,devicePixelRatio,front.canvas.width,front.canvas.height]);
  const expected=[375,667,2,750,1334];
  assert.deepEqual(await dimensions(),expected);
  await retina.evaluate(()=>{recenter();scenery()});
  await retina.waitForFunction(()=>!changed&&!moved&&!zoomUntil&&!preparing);
  const smallScreen=await retina.context().newCDPSession(retina);
  await smallScreen.send('Emulation.setCPUThrottlingRate',{rate:4});
  const compact=await retina.evaluate(measureCity,midway);
  assert(await retina.evaluate(()=>factoryArt!==portraitCanvas&&factoryArt.naturalWidth===800&&portraitCanvas.width===0));
  assert.deepEqual(await dimensions(),expected);
  console.log('Verified phone viewport and backing pixels',expected);
  for(const result of compact)console.log('Phone motion',JSON.stringify(result));
  assert(compact.every(r=>r.peak<50));
  assert.deepEqual(errors,[]);
}finally{await browser.close()}
