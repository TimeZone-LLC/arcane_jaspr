// node context_touch.cjs [reader-root] [--webkit] [--dark]
const assert = require('node:assert/strict')
const {chromium, webkit} = require('playwright')
const {resize, select, colorScheme} = require('./style_pages.cjs')
const engine = process.argv.includes('--webkit') ? webkit : chromium
const reader = process.argv.slice(2).find(arg => !arg.startsWith('--')) || 'http://127.0.0.1:19848/reader/'
const holdMs = 650

async function gesture(page, trigger) {
  const box = await trigger.boundingBox()
  const x = box.x + box.width / 2, y = box.y + box.height / 2
  if (engine === chromium) {
    const session = await page.context().newCDPSession(page)
    const send = (type, touchPoints) => session.send('Input.dispatchTouchEvent', {type, touchPoints})
    return {
      down: () => send('touchStart', [{x,y}]),
      move: () => send('touchMove', [{x:x+32,y}]),
      up: () => send('touchEnd', []),
    }
  }

  // WebKit's Playwright touchscreen only supports taps. Reproduce a hold
  // without synthesizing contextmenu so only the fallback can open it.
  const pointer = {pointerType:'touch', isPrimary:true, pointerId:9, clientX:x, clientY:y}
  await trigger.evaluate(el => {
    el.addEventListener('touchend',event => { el.dataset.tapPrevented = event.defaultPrevented })
  })
  return {
    down: () => trigger.dispatchEvent('pointerdown', {...pointer, buttons:1}),
    move: () => trigger.dispatchEvent('pointermove', {...pointer, buttons:1, clientX:x+32}),
    up: async (held = false) => {
      await trigger.dispatchEvent('pointerup', pointer)
      await trigger.dispatchEvent('touchend',{cancelable:true})
      assert.equal(await trigger.getAttribute('data-tap-prevented'),String(held),
        'Only the completed hold should suppress a follow-up tap')
    },
  }
}

async function checkContext(page, demo) {
  await select(page,'ascii',false)
  await resize(page,375,812)
  const trigger = demo.locator('button[aria-haspopup=menu]')
  const panel = demo.getByRole('menu')
  await trigger.scrollIntoViewIfNeeded()
  const finger = await gesture(page,trigger)
  await finger.down()
  await finger.up()
  await page.waitForTimeout(holdMs)
  assert.ok(!await panel.isVisible(),'Releasing early should cancel the hold')

  await finger.down()
  await finger.move()
  await page.waitForTimeout(holdMs)
  assert.ok(!await panel.isVisible(),'Dragging should cancel the hold')
  await finger.up()

  await finger.down()
  await page.waitForTimeout(holdMs)
  const opened = await panel.isVisible()
  await finger.up(opened)
  assert.ok(opened,'A stationary hold should open the context menu')
  await resize(page,375,812)
  assert.ok(await panel.isVisible(),'Releasing a long press should leave the menu open')
  await panel.getByRole('menuitem',{name:'Copy',exact:true}).tap()
  await panel.waitFor({state:'hidden'})
  assert.match(await demo.innerText(),/Copy selected/)
}

async function checkCommands(page, demo) {
  await select(page,'win95',false)
  const triggers = demo.locator('[data-menubar-trigger=win95]')
  for (const [width,height] of [[320,568],[375,812],[844,390]]) {
    await resize(page,width,height)
    const sizes = await triggers.evaluateAll(buttons=>buttons.map(button=>button.getBoundingClientRect().height))
    assert.deepEqual(sizes,[44,44],width+'px Win95 File and Edit touch targets')
    await triggers.first().tap()
    const panel = demo.getByRole('menu')
    await panel.waitFor()
    const rows = panel.getByRole('menuitem')
    assert.deepEqual(await rows.evaluateAll(items=>items.map(item=>item.getBoundingClientRect().height)),
      [44,44,44],width+'px Win95 command rows')
    await rows.last().tap()
    await panel.waitFor({state:'hidden'})
  }
}

async function main() {
  const browser = await engine.launch()
  try {
    const checks = {menubar:checkCommands, 'context-menu':checkContext}
    const results = await Promise.allSettled(Object.entries(checks).map(async ([route,check])=>{
      const page = await browser.newPage({
        viewport:{width:1440,height:920},hasTouch:true,isMobile:true,colorScheme,reducedMotion:'reduce',
      })
      const response = await page.goto(reader.replace(/\/?$/, '/')+'#/jaspr/docs/components/'+route,
        {waitUntil:'networkidle'})
      assert.ok(response.ok(),route)
      page.setDefaultTimeout(5000)
      await check(page,page.locator('[aria-label=Article] .arcane-ui').first())
    }))
    const failures = results.filter(result=>result.status==='rejected').map(result=>result.reason)
    if (failures.length) throw new AggregateError(failures,engine.name()+' touch menu checks failed')
    console.log(engine.name(),colorScheme,'context holds, cancellation and Win95 touch commands passed')
  } finally {
    await browser.close()
  }
}
main().catch(error=>{console.error(error);process.exitCode=1})
