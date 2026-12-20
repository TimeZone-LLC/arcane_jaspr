// node panel_touch.cjs [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium, webkit} = require('playwright')
const {themes, select, resize, colorScheme} = require('./style_pages.cjs')
const engine = process.argv.includes('--webkit') ? webkit : chromium
const reader = process.argv.slice(2).filter(arg=>!arg.startsWith('--')).at(-1) ||
  'http://127.0.0.1:19848/reader/'

async function checkDrawer(page,panel,name) {
  const close = panel.getByRole('button',{name:'Close',exact:true})
  const result = await close.evaluate(button=>{
    const drawer = button.closest('dialog')
    const header = drawer.querySelector('[data-panel-header]')
    const box = button.getBoundingClientRect()
    const x = box.left+box.width/2, y = box.top+box.height/2
    // Some themes retain a small glyph and extend its target with a pseudo-element.
    const hits = [[-21,0],[21,0],[0,-21],[0,21]].map(([dx,dy]) =>
      button.contains(document.elementFromPoint(x+dx,y+dy)))
    const title = (header.contains(button) ? header.firstElementChild : header).getBoundingClientRect()
    return {
      x,y,hits,top:drawer.getBoundingClientRect().top,
      titleY:title.top+title.height/2,
    }
  })
  assert.ok(Math.abs(result.top)<=1,name+' drawer top '+result.top)
  assert.ok(Math.abs(result.y-result.titleY)<=1,name+' close icon misaligned '+JSON.stringify(result))
  assert.ok(result.hits.every(Boolean),name+' close target '+JSON.stringify(result))
  await page.touchscreen.tap(result.x-19,result.y)
  await panel.waitFor({state:'hidden'})
}

async function checkActions(panel,id,name) {
  const actions = panel.locator('[data-panel-actions] button')
  const heights = await actions.evaluateAll(buttons=>buttons.map(b=>b.getBoundingClientRect().height))
  assert.equal(heights.length,2,name)
  assert.equal(heights[0],heights[1],name+' paired actions '+heights)
  if (id==='neucomic') assert.ok(heights[0]>=44,name+' action height '+heights[0])
  await actions.last().tap()
  await panel.waitFor({state:'hidden'})
}

async function run() {
  const browser = await engine.launch()
  try {
    const page = await browser.newPage({viewport:{width:1440,height:920},
      hasTouch:true,isMobile:true,colorScheme,reducedMotion:'reduce'})
    const demo = page.locator('[aria-label=Article] .arcane-ui').first()
    const panel = page.locator('dialog[open]')
    for (const [route,label] of [['drawer','Open drawer'],['dialog','Open dialog'],['alert-dialog','Confirm action']]) {
      await page.goto(reader+'#/jaspr/docs/components/'+route,{waitUntil:'networkidle'})
      for (const id of Object.keys(themes)) {
        await resize(page,1440,920)
        await select(page,id,false)
        await resize(page,320,568)
        await demo.getByText(label,{exact:true}).tap()
        await panel.waitFor()
        await resize(page,320,568)
        const name = [engine.name(),id,colorScheme,route].join(' ')
        if (route==='drawer') await checkDrawer(page,panel,name)
        else await checkActions(panel,id,name)
      }
    }
    console.log(engine.name(),colorScheme,'320px drawer targets and paired actions passed in all seven themes.')
  } finally {
    await browser.close()
  }
}

run().catch(error=>{console.error(error);process.exitCode=1})
