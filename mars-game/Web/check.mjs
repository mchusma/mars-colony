import assert from "node:assert/strict";
import { pathToFileURL } from "node:url";
import { chromium } from "playwright-core";

const browser = await chromium.launch({ channel: "chrome" });
try {
  const page = await browser.newPage({
    viewport: { width: 375, height: 812 }, hasTouch: true, isMobile: true, reducedMotion: "reduce"
  });
  const errors = [];
  page.on("pageerror", error => errors.push(error.message));
  await page.goto(pathToFileURL("first-landing.html").href);
  page.setDefaultTimeout(3000);
  const buttons = page.locator("nav button");
  const read = id => page.locator("#" + id).textContent();
  const choose = index => buttons.nth(index).tap();
  const heading = () => page.locator("h1").textContent();
  assert.equal(await buttons.count(), 5);
  assert(await page.locator("#cover").isVisible());
  assert(await page.evaluate(() => [...document.images].every(img => img.naturalWidth > 0)));
  await page.screenshot({ path: "landing-sites.png", fullPage: true });
  let routes = 0;
  for (let site = 0; site < 5; site++) {
    for (let first = 0; first < 2; first++) {
      await choose(site);
      assert.equal(await read("materials"), "220");
      await choose(first);
      assert.equal(await read("materials"), first === 0 ? "208" : "219");
      await choose(0);
      assert.equal(await read("materials"), "207");
      await choose(0);
      assert.equal(await read("materials"), "199");
      assert(await page.locator("#deck").isVisible());
      if (!routes) await page.screenshot({ path: "arrival-deck.png", fullPage: true });
      for (let manifest = 0; manifest < 3; manifest++) {
        await choose(manifest);
        assert.equal(await read("date"), "Jul 2033");
        assert.equal(await buttons.count(), 3);
        assert.equal(new Set(await buttons.allTextContents()).size, 3);
        for (let load = 0; load < 3; load++) {
          await choose(load);
          assert.equal(await heading(), "Another ship on the plain");
          assert.equal(await read("date"), "Jan 2034");
          assert(Number(await read("materials")) > 199);
          assert(await page.locator("#flight").isVisible());
          assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
          if (!routes) {
            await page.locator("summary").tap();
            assert(await page.locator("details img").isVisible());
            await page.screenshot({ path: "first-flight.png", fullPage: true });
          }
          routes++;
          await page.locator("#back").tap();
        }
        await page.locator("#back").tap();
      }
      await page.locator("#reset").tap();
      assert.equal(await buttons.count(), 5);
    }
  }
  assert.deepEqual(errors, []);
  console.log(`Passed ${routes} opening routes in Chrome`);
} finally {
  await browser.close();
}
