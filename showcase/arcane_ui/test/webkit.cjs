const {labels, choose} = require('./picker.cjs')
const assert = require('node:assert/strict')
const {webkit} = require('playwright')
const {server,checkDrawerSize,checkGalleryChoices} = require('./site.cjs')

async function checkDesktopSliders(browser) {
  const page = await browser.newPage({
    viewport: {width:820, height:780}, reducedMotion:'reduce',
  })
  const errors = []
  page.on('pageerror', error => errors.push(error.message))
  try {
    // This width changes the dashboard height during the first layout.
    await page.goto('http://127.0.0.1:'+server.address().port, {waitUntil:'networkidle'})
    await page.emulateMedia({colorScheme:'dark'})
    await page.getByRole('button',{name:'Light mode',exact:true}).waitFor()
    await page.emulateMedia({colorScheme:'light'})
    await page.getByRole('button',{name:'Dark mode',exact:true}).waitFor()
    await page.getByRole('button', {name:'Gallery', exact:true}).click()
    await checkGalleryChoices(page)
    const slider = name => page.getByRole('slider', {name, exact:true})
    const low = slider('Review hours minimum')
    const high = slider('Review hours maximum')
    async function drag(field, from, to, expected) {
      await field.evaluate(el => el.scrollIntoView({block:'center'}))
      const box = await field.boundingBox()
      const x = value => box.x + 8 + value / 10 * (box.width - 16)
      const y = box.y + box.height / 2
      await page.mouse.move(x(from), y)
      await page.mouse.down()
      await page.mouse.move(x(to), y, {steps:10})
      await page.mouse.up()
      await page.waitForFunction(([id, value]) => {
        const el = document.getElementById(id)
        return el?.value === value && el.getAttribute('aria-valuetext') === value+' h'
      }, [await field.getAttribute('id'), String(expected)])
    }
    await drag(low, 2, 4, 4)
    await drag(low, 4, 8, 6)
    await drag(high, 6, 9, 9)
    const mode = page.getByRole('checkbox', {name:'Set a minimum'})
    await mode.click()
    await drag(slider('Review hours'), 9, 3, 3)
    await mode.click()
    assert.equal(await low.inputValue(), '3')
    assert.equal(await high.inputValue(), '3')
    await page.getByRole('button', {name:'Open menu', exact:true}).click()
    await page.getByRole('menuitem', {name:'Show drawer', exact:true}).click()
    await checkDrawerSize(page)
    assert.deepEqual(errors, [])
    console.log('WebKit passed desktop layout, slider dragging, mode changes and drawer sizing')
  } finally {
    await page.close()
  }
}

async function run() {
  const browser = await webkit.launch()
  try {
    await checkDesktopSliders(browser)
    const page = await browser.newPage({
      viewport: {width:320, height:780},
      isMobile:true, hasTouch:true, reducedMotion:'reduce',
    })
    const errors = []
    page.on('pageerror', error => errors.push(error.message))
    await page.goto('http://127.0.0.1:'+server.address().port, {waitUntil:'networkidle'})
    const button = name => page.getByRole('button', {name, exact:true})
    const completed = page.getByText('1 completed', {exact:true})
    await button('Add session').tap()
    await completed.waitFor()
    await button('Gallery').tap()
    const trail = page.getByRole('navigation', {name:'Breadcrumb', exact:true})
    const link = trail.getByRole('link', {name:'Project dashboard'})
    assert.equal(await link.getAttribute('href'), '#/dashboard')

    await button('Review roles').tap()
    const cards = page.locator('[data-flexi-card]')
    const firstRole = cards.first().getByRole('button')
    await firstRole.tap()
    assert.equal(await firstRole.getAttribute('aria-pressed'),'true')
    const slots = page.getByRole('group', {name:'Sample code', exact:true})
    const digit = i => slots.locator('input').nth(i)
    const values = () => slots.locator('input').evaluateAll(fields=>fields.map(f=>f.value))
    await digit(0).tap()
    await page.keyboard.type('0123')
    await page.getByText('4 of 4 digits entered', {exact:true}).waitFor()
    const selector = page.getByRole('combobox', {name:'Theme', exact:true})
    const priority = page.getByRole('combobox', {name:'Priority', exact:true})
    const themes = await labels(selector)
    assert.ok(themes.includes('Ascii'))
    await page.evaluate(() => { document.documentElement.style.fontSize = '200%' })
    for (const theme of themes) {
      await choose(selector, {label:theme})
      await page.evaluate(() => new Promise(resolve =>
        requestAnimationFrame(() => requestAnimationFrame(resolve))))
      assert.deepEqual(await values(), ['0','1','2','3'])
      const boxes = await slots.locator('input').evaluateAll(fields=>fields.map(f=>{
        const r = f.getBoundingClientRect()
        return [r.x,r.right,r.width,r.height]
      }))
      const tiles = await cards.evaluateAll(nodes => nodes.map(node=>{
        const r=node.getBoundingClientRect()
        return [r.x,r.right,node.clientWidth,node.scrollWidth,getComputedStyle(node).transitionDuration]
      }))
      assert.equal(tiles.length,4)
      assert.ok(tiles.every(([x,right,width,content,duration]) =>
        x>=0 && right<=321 && content<=width+1 && duration==='0s'),theme+' role cards '+JSON.stringify(tiles))
      assert.equal(await firstRole.getAttribute('aria-pressed'),'true')
      assert.equal(boxes.length,4)
      assert.ok(boxes.every(([x,right,w,h])=>x>=0 && right<=321 && w>=44 && h>=44),
        theme+' digit targets '+JSON.stringify(boxes))
      const bounds = await link.boundingBox()
      assert.ok(bounds && bounds.width >= 44 && bounds.height >= 44 &&
        bounds.x >= 0 && bounds.x + bounds.width <= 321, theme+' breadcrumb')
      const layout = await priority.evaluate(select => {
        const panel = select.closest('section')
        return {
          available:panel.clientWidth, content:panel.scrollWidth,
          wrap:getComputedStyle(select).whiteSpace,
          prompt:select.textContent.trim(),
        }
      })
      assert.ok(layout.content <= layout.available + 1, theme+' '+JSON.stringify(layout))
      assert.equal(layout.prompt, 'Choose a priority')
      if (theme === 'Ascii') assert.equal(layout.wrap, 'normal')
    }

    await choose(priority, 'urgent')
    await page.setViewportSize({width:780, height:320})
    await page.waitForFunction(() => innerWidth === 780)
    assert.equal(await priority.getAttribute('value'), 'urgent')
    await digit(1).tap()
    await page.keyboard.press('Backspace')
    await page.getByText('3 of 4 digits entered', {exact:true}).waitFor()
    assert.deepEqual(await values(), ['0','','2','3'])
    await digit(2).tap()
    await page.keyboard.press('7')
    await page.getByText('3 of 4 digits entered', {exact:true}).waitFor()
    assert.deepEqual(await values(), ['0','','7','3'])
    await button('Clear digits').tap()
    await page.getByText('0 of 4 digits entered', {exact:true}).waitFor()
    assert.deepEqual(await values(), ['','','',''])
    await page.setViewportSize({width:320, height:780})
    await page.waitForFunction(() => innerWidth === 320)
    assert.equal(await priority.getAttribute('value'), 'urgent')
    await firstRole.tap()
    assert.equal(await firstRole.getAttribute('aria-pressed'),'false')
    await button('Review roles').tap()
    await button('Review cycle').tap()
    const orbit=page.locator('.au-orbit')
    await orbit.scrollIntoViewIfNeeded()
    assert.equal(await orbit.locator('.au-track').count(),3)
    const measureCycle=()=>orbit.evaluate(el=>{
      const panel=el.parentElement.parentElement.getBoundingClientRect()
      const box=el.getBoundingClientRect()
      const labels=[...el.querySelectorAll('.au-track')].map(n=>n.getBoundingClientRect())
      return {fits:box.left>=panel.left-1 && box.right<=panel.right+1 &&
        el.scrollWidth<=el.clientWidth+1 && labels.every(r=>
          r.left>=box.left-1 && r.right<=box.right+1 && r.top>=box.top-1 && r.bottom<=box.bottom+1),
        separate:labels.every((r,i)=>labels.every((t,j)=>i===j || r.right<=t.left || t.right<=r.left || r.bottom<=t.top || t.bottom<=r.top))}
    })
    assert.deepEqual(await measureCycle(),{fits:true,separate:true})
    // Exercise taller font metrics even on systems with compact defaults.
    const tall=await page.addStyleTag({content:'.au-track{min-height:1.75rem}'})
    assert.deepEqual(await measureCycle(),{fits:true,separate:true})
    await button('Rotate steps').tap()
    assert.equal(await button('Rotate steps').getAttribute('aria-pressed'),'true')
    assert.deepEqual(await measureCycle(),{fits:true,separate:true})
    await tall.evaluate(el=>el.remove())
    await button('Review cycle').tap()
    await link.tap()
    await completed.waitFor()
    assert.ok(page.url().endsWith('#/dashboard'))
    await page.goBack()
    await trail.waitFor()
    assert.ok(page.url().endsWith('#/gallery'))
    assert.equal(await priority.getAttribute('value'), 'urgent')
    assert.deepEqual(errors, [])
    console.log('WebKit', browser.version(), 'passed', themes.length,
      'themes at double text size, rotation, indexed digit editing, card selection, touch navigation and Back')
  } finally {
    await browser.close()
  }
}

server.listen(0, '127.0.0.1', () => run()
  .catch(error => { console.error(error); process.exitCode = 1 })
  .finally(() => server.close()))
