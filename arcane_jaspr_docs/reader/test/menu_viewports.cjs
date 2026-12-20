// node menu_viewports.cjs [reader-root] [--dark] [--webkit] [--scrollbars]
const assert = require('node:assert/strict')
const {chromium, webkit} = require('playwright')
const {themes, resize, select, colorScheme} = require('./style_pages.cjs')
const engine = process.argv.includes('--webkit') ? webkit : chromium
const reader = process.argv.slice(2).find(arg => !arg.startsWith('--')) || 'http://127.0.0.1:19848/reader/'
const sizes = [[320,568],[568,320],[844,390],[768,1024],[1024,768]]

function visibleChoice(panel) {
  const item = panel.querySelector('[aria-label="Sign out"]')
  const row = item.getBoundingClientRect()
  const box = panel.getBoundingClientRect()
  return document.activeElement === item && row.top >= box.top - 1 && row.bottom <= box.bottom + 1
}

async function main() {
  const browser = await engine.launch(process.argv.includes('--scrollbars')
    ? {ignoreDefaultArgs:['--hide-scrollbars']} : {})
  try {
    const page = await browser.newPage({
      viewport:{width:1440,height:920}, hasTouch:true, colorScheme, reducedMotion:'reduce'
    })
    const response = await page.goto(reader.replace(/\/?$/, '/')+'#/jaspr/docs/components/dropdown-menu',
      {waitUntil:'networkidle'})
    assert.ok(response.ok())
    const demo = page.locator('[aria-label=Article] .arcane-ui').first()
    const trigger = demo.getByText('Open menu',{exact:true})
    const panel = demo.getByRole('menu')
    const documentPosition = () => page.evaluate(() => {
      const root = document.documentElement
      return [scrollY, root.clientWidth, getComputedStyle(root).overflowY]
    })
    for (const theme of Object.keys(themes)) {
      await resize(page,1440,920)
      await select(page,theme,false)
      for (const [width,height] of sizes) {
        const label = [theme,width,height].join(' ')
        await resize(page,width,height)
        await trigger.evaluate(el=>el.scrollIntoView({block:'center',behavior:'instant'}))
        const before = await documentPosition()
        await trigger.tap()
        await panel.waitFor()
        await resize(page,width,height)
        assert.deepEqual(await documentPosition(),before,label+' opening changed document scroll')
        const box = await panel.boundingBox()
        assert.ok(box.x>=0 && box.y>=0 && box.x+box.width<=width+1 &&
          box.y+box.height<=height+1,label+' '+JSON.stringify(box))
        assert.ok(await panel.evaluate(el=>[...el.querySelectorAll('[role^=menuitem]')]
          .every(row=>row.scrollWidth<=row.clientWidth+1)),label+' clipped row')
        // Short landscape screens need an internally scrolling list. Moving
        // focus must also reveal the command without scrolling the article.
        await page.keyboard.press('End')
        await resize(page,width,height)
        assert.ok(await panel.evaluate(visibleChoice),label+' last command')
        assert.deepEqual(await documentPosition(),before,label+' navigating changed document scroll')
        await page.keyboard.press('Escape')
        await panel.waitFor({state:'hidden'})
        assert.deepEqual(await documentPosition(),before,label+' closing changed document scroll')
      }
    }
    console.log(engine.name(),colorScheme,'dropdowns fit all five touch viewports across seven themes')
  } finally {
    await browser.close()
  }
}
main().catch(error=>{console.error(error);process.exitCode=1})
