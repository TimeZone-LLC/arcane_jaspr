import assert from 'node:assert/strict';
import { webkit } from 'playwright';

const base = (process.env.ARCANE_DOCS_URL ?? 'http://127.0.0.1:41737').replace(/\/$/, '');
const browser = await webkit.launch();
try {
  const page = await browser.newPage({isMobile:true,hasTouch:true});
  await page.route('**/*', route => route.request().url().startsWith(base) ? route.continue() : route.abort());
  page.setDefaultTimeout(6000);
  const active = page.locator('.kb-style-slot-active');
  const menu = active.locator('.kb-hamburger');
  const palette = active.locator('.kb-sidebar.open .kb-palette-select');
  for (const width of [320,375,390,430]) {
    await page.setViewportSize({width,height:840});
    await page.goto(base+'/ascii/',{waitUntil:'networkidle'});
    await menu.tap();
    // Switching a live component sheet containing :has() crashed WebKit
    // intermittently, including on a warm cache. Exercise repeated changes.
    for (let i=0;i<3;i++) {
      for (const name of ['phosphor','mono','deepOcean','amber','ultraviolet','original']) {
        await palette.selectOption(name);
        await page.waitForFunction(id => {
          const link = document.getElementById('arcane-component-styles-ascii-'+id);
          return link.media==='all' && link.sheet?.cssRules.length;
        }, name);
        const size = await page.evaluate(async () => {
          await new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)));
          return document.documentElement.scrollWidth;
        });
        assert.ok(size<=width+1, name+' overflows at '+width);
      }
    }
    await menu.tap();
    await active.getByRole('button',{name:'Next background'}).tap();
    assert.equal(await active.getByLabel('Background',{exact:true}).inputValue(),'aurora');
    console.log('WebKit palette and scene controls passed at',width);
  }
} finally {
  await browser.close();
}
