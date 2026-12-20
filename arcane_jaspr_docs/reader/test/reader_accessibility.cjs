// node reader_accessibility.cjs [reader-root] [--webkit] [--dark]
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {open,resize,select,colorScheme,themes} = require('./style_pages.cjs')
const base = (process.argv.slice(2).find(s=>!s.startsWith('--')) ||
  'http://127.0.0.1:19848/reader/').replace(/\/?$/, '/')

async function check(browser,site) {
  const page = await open(browser,base+'#/'+site+'/docs')
  page.setDefaultTimeout(5500)
  const button = name=>page.getByRole('button',{name,exact:true})
  const focused = async locator=>assert.ok(await locator.evaluate(el=>el===document.activeElement),
    'Expected keyboard focus on '+locator)
  const key = k=>page.keyboard.press(k)
  async function panel(trigger,label,role='menu') {
    const region = page.getByRole(role,{name:label,exact:true})
    await region.waitFor()
    await region.evaluate(el=>new Promise(resolve=>requestAnimationFrame(()=>resolve())))
    if (role==='menu') assert.equal(await trigger.getAttribute('aria-haspopup'),'menu')
    assert.equal(await trigger.getAttribute('aria-expanded'),'true')
    assert.equal(await trigger.getAttribute('aria-controls'),await region.getAttribute('id'))
    assert.ok(await region.getAttribute('id'))
    return region
  }
  try {
    for (const id of Object.keys(themes)) {
      if (site==='lexicon' && ['win95','neucomic'].includes(id)) continue
      await resize(page,1440,900)
      await select(page,id,false)
      await resize(page,375,740)
      const browse = button('Browse docs')
      await browse.focus()
      await key('Enter')
      const nav = await panel(button('Close navigation'),'Documentation navigation','region')
      await focused(nav)
      // Playwright's role locator can still find an inert subtree. Attempt
      // actual keyboard focus instead and check that the drawer retains it.
      assert.ok(await page.locator('[aria-label="Article"]').evaluate(article=>{
        article.focus()
        return article.closest('[inert]')!==null && document.activeElement!==article
      }))
      await focused(nav)
      assert.equal(await page.locator('.reader-layers [role=button][aria-hidden=true][tabindex="-1"]').count(),1)
      const trigger = button('Reader theme')
      assert.ok(await trigger.getAttribute('aria-description'))
      await trigger.focus()
      await key('Enter')
      const menu = await panel(trigger,'Stylesheets')
      const options = menu.getByRole('menuitemradio')
      const selected = menu.getByRole('menuitemradio',{checked:true})
      await focused(selected)
      // The picker survives when its trigger moves to or from an open drawer.
      await resize(page,1440,900)
      await panel(trigger,'Stylesheets')
      await focused(selected)
      await resize(page,375,740)
      await panel(trigger,'Stylesheets')
      await focused(selected)
      await key('End')
      await focused(options.last())
      await key('Home')
      await focused(options.first())
      await key('Escape')
      await menu.waitFor({state:'hidden'})
      await focused(trigger)
      assert.equal(await trigger.getAttribute('aria-expanded'),'false')
      await key('Escape')
      await nav.waitFor({state:'hidden'})
      await focused(browse)
      assert.equal(await browse.getAttribute('aria-expanded'),'false')
      await page.getByRole('region',{name:'Article',exact:true}).waitFor()
      assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1))
      await resize(page,1440,900)
      // Match the browser's ordinary tab order from the opener. WebKit
      // can skip links and buttons depending on system keyboard settings.
      for (const direction of ['Tab','Shift+Tab']) {
        await trigger.focus()
        await key(direction)
        const next = await page.evaluateHandle(()=>document.activeElement)
        if (browser.browserType()===chromium) {
          assert.ok(await next.evaluate(el=>el.closest('.reader-toolbar')!==null))
        }
        await trigger.focus()
        await key('Enter')
        await panel(trigger,'Stylesheets')
        await key(direction)
        await menu.waitFor({state:'hidden'})
        await focused(next)
        await next.dispose()
      }
      // A closed drawer has no replacement trigger at phone width.
      await trigger.focus()
      await key('Enter')
      await panel(trigger,'Stylesheets')
      await resize(page,375,740)
      await menu.waitFor({state:'hidden'})
      await focused(browse)
    }
    console.log(site,colorScheme,'keyboard navigation, named controls and drawer isolation passed')
  } finally {await page.close()}
}
;(async()=>{
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const browser = await engine.launch()
  try {for (const site of ['jaspr','lexicon']) await check(browser,site)}
  finally {await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
