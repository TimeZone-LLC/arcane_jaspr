// node dropdown_menu.cjs [original-root] [reader-root] [--dark] [--scrollbars]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {original, reader, themes, colorScheme, select, resize} = require('./style_pages.cjs')

function measure(panel,trigger) {
  // Resolve CSS color mixes and translucent surfaces to the same sRGB bytes.
  const ctx = new OffscreenCanvas(1,1).getContext('2d',{willReadFrequently:true})
  function rgba(color) {
    ctx.clearRect(0,0,1,1)
    ctx.fillStyle = color
    ctx.fillRect(0,0,1,1)
    return Array.from(ctx.getImageData(0,0,1,1).data)
  }
  const box = panel.getBoundingClientRect()
  const style = getComputedStyle(panel)
  const above = box.bottom <= trigger.y + 1
  const rows = [...panel.querySelectorAll('[role^=menuitem]')].map(item => {
    const bounds = item.getBoundingClientRect()
    const face = getComputedStyle(item)
    // The original uses divs for choices and buttons for actions. Compare
    // the label itself, skipping decorative text and icon-font indicators.
    const walker = document.createTreeWalker(item,NodeFilter.SHOW_TEXT)
    while (walker.nextNode()) {
      const node = walker.currentNode
      if (!node.data.trim() || node.parentElement.closest('[aria-hidden=true]')) continue
      const range = document.createRange()
      range.selectNodeContents(node)
      const text = range.getBoundingClientRect()
      const font = getComputedStyle(node.parentElement)
      return {
        label:node.data.trim(), role:item.getAttribute('role'), checked:item.getAttribute('aria-checked'),
        width:bounds.width, height:bounds.height, left:bounds.left-box.left, top:bounds.top-box.top,
        x:text.left-box.left, y:text.top-box.top,
        font:font.fontFamily.split(',')[0].replaceAll('"',''),
        size:font.fontSize, weight:font.fontWeight, line:font.lineHeight,
        ink:rgba(font.color), fill:rgba(face.backgroundColor), opacity:face.opacity,
        decoration:face.textDecorationLine, transform:face.transform, shadow:face.boxShadow,
      }
    }
    throw Error('Missing menu label')
  })
  return {
    panel:{
      width:box.width, height:box.height, left:box.left-trigger.x, above,
      gap:above ? trigger.y-box.bottom : box.top-trigger.y-trigger.height,
      fill:rgba(style.backgroundColor), border:style.borderTopWidth,
      edge:parseFloat(style.borderTopWidth) ? rgba(style.borderTopColor) : null,
    },
    rows,
  }
}

// Compare the actual radio rows and panel finish. The picker can be
// narrower than the live demo while keeping the same indicators and type.
function skin(menu) {
  const panel = getComputedStyle(menu)
  const row = getComputedStyle(menu.querySelector('[role=menuitemradio][aria-checked=true]'))
  return {
    style:menu.dataset.menuStyle,
    panel:[panel.backgroundColor,panel.border,panel.borderRadius,panel.boxShadow,panel.padding],
    radio:[row.fontFamily,row.fontSize,row.lineHeight,row.paddingInlineStart],
  }
}

async function inspect(page,source,width,hasTouch) {
  await resize(page,width,920)
  const scope = page.locator(source ? '.kb-style-slot-active .arcane-demo-preview-scope' :
    '[aria-label=Article] .arcane-ui').first()
  const trigger = scope.getByText('Open menu',{exact:true})
  // Measure the resting anchor before a print theme lifts it on hover.
  const anchor = await trigger.boundingBox()
  const position = () => page.evaluate(() => {
    const root = document.documentElement
    return [scrollY, root.clientWidth, getComputedStyle(root).overflowY]
  })
  const before = source ? null : await position()
  if (hasTouch) await trigger.tap()
  else await trigger.click()
  const menu = page.getByRole('menu').filter({hasText:'Profile'})
  await menu.waitFor()
  await resize(page,width,920)
  if (!source) assert.deepEqual(await position(),before,'Opening the menu shifted the page')
  const result = await menu.evaluate(measure,anchor)
  result.spaceBelow = page.viewportSize().height - anchor.y - anchor.height
  if (!hasTouch && width===1440) {
    // Compare normal and destructive actions, both checkbox states and a
    // selected radio. A theme can apply a different hover rule to each.
    if (!source) result.skin = await menu.evaluate(skin)
    result.hover = []
    const items = menu.locator('[role^=menuitem]')
    for (const label of ['Profile','Show status','Show details','Comfortable','Sign out']) {
      const index = result.rows.findIndex(row=>row.label===label)
      assert.ok(index>=0,label)
      const item = items.nth(index)
      await item.hover()
      const hovered = await item.evaluate(async el => {
        await new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done)))
        return el.matches(':hover')
      })
      assert.ok(hovered,label+' missed pointer')
      result.hover.push((await menu.evaluate(measure,anchor)).rows[index])
    }
    await page.mouse.move(0,0)
  }
  if (!source) {
    const box = await menu.boundingBox()
    assert.ok(box.x>=0 && box.x+box.width<=width+1,'Menu exceeds the viewport')
  }
  await page.keyboard.press('Escape')
  await menu.waitFor({state:'hidden'})
  if (!source) assert.deepEqual(await position(),before,'Closing the menu shifted the page')
  return result
}

function compare(source,app,id,width,hasTouch,failures) {
  const name = [id,colorScheme,hasTouch?'touch':'mouse',width].join(' ')
  assert.deepEqual(source.rows.map(row=>row.label),['Profile','Billing','Show status',
    'Show details','Required setting','Comfortable','Compact','Sign out'],name)
  assert.equal(app.rows.length,source.rows.length,name)
  // The original Win95 sidebar takes most of the phone viewport. The
  // reader uses the full mobile column, so only compare internal offsets.
  const legacy = id==='win95' && width===375
  function match(label,before,after) {
    for (const [key,expected] of Object.entries(before)) {
      if (legacy && (key==='width' || (label==='panel' && key==='left'))) continue
      const actual = after[key]
      // Original intrinsic widths round up to whole pixels. Ranges can
      // also differ by one pixel when the anchor lies on a subpixel.
      const ok = Array.isArray(expected) ? expected.every((v,i)=>Math.abs(v-actual?.[i])<=1) :
        typeof expected === 'number' ? Math.abs(expected-actual)<=1 : expected===actual
      if (!ok) failures.push(name+' '+label+' '+key+' expected '+expected+', got '+actual)
    }
  }
  // When the old sidebar pushes the Win95 trigger down, the reference
  // opens upward. Check placement against the room at each actual trigger.
  if (legacy) {
    for (const result of [source,app]) {
      assert.equal(result.panel.above,result.spaceBelow < result.panel.height,
        name+' Win95 menu must open below when it fits')
    }
  }
  const panel = legacy ? {...source.panel,above:app.spaceBelow < source.panel.height} : source.panel
  match('panel',panel,app.panel)
  source.rows.forEach((row,i) => match(row.label,row,app.rows[i]))
  source.hover?.forEach((row,i) => match(row.label+' hover',row,app.hover[i]))
}

async function check(browser,hasTouch,width,failures) {
  const route = 'docs/components/dropdown-menu'
  const pages = await Promise.all([original+route+'/',reader+'#/jaspr/'+route].map(async url => {
    const page = await browser.newPage({viewport:{width:1440,height:920},hasTouch,colorScheme,reducedMotion:'reduce'})
    const response = await page.goto(url,{waitUntil:'networkidle'})
    assert.ok(response.ok(),url)
    // The source also transitions inherited text color on nested label spans.
    if (!hasTouch && width===1440) {
      await page.addStyleTag({content:'[role=menu] [role^=menuitem], [role=menu] [role^=menuitem] * {transition:none!important}'})
    }
    return page
  }))
  try {
    for (const id of Object.keys(themes)) {
      await Promise.all(pages.map(async (page,i) => {
        await resize(page,1440,920)
        await select(page,id,i===0)
      }))
      const [source,app] = await Promise.all(pages.map((page,i) => inspect(page,i===0,width,hasTouch)))
      compare(source,app,id,width,hasTouch,failures)
      if (app.skin) {
        const page = pages[1]
        for (const [label,name] of [['Reader theme','Stylesheets'],['Palette','Palettes']]) {
          await page.getByRole('button',{name:label,exact:true}).click()
          const menu = page.getByRole('menu',{name,exact:true})
          await menu.waitFor()
          assert.deepEqual(await menu.evaluate(skin),app.skin,id+' '+label+' differs from Open menu')
          await page.keyboard.press('Escape')
          await menu.waitFor({state:'hidden'})
        }
      }
    }
  } finally {
    await Promise.all(pages.map(page=>page.close()))
  }
}

async function run() {
  const browser = await chromium.launch(process.argv.includes('--scrollbars')
    ? {ignoreDefaultArgs:['--hide-scrollbars']} : {})
  const failures = []
  try {
    // A reopened source menu highlights the last focused item. Compare
    // the first opening at each width so all rows start in the same state.
    for (const hasTouch of [true,false]) {
      for (const width of [1440,375]) await check(browser,hasTouch,width,failures)
    }
    assert.equal(failures.length,0,failures.join('\n'))
    console.log('Seven dropdown menus matched touch and mouse at 1440 and 375px in',colorScheme)
  } finally {
    await browser.close()
  }
}

run().catch(error=>{console.error(error);process.exitCode=1})
