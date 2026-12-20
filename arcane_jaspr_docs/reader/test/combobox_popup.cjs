// node combobox_popup.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium, webkit} = require('playwright')
const {open, select, resize, original, reader, themes, colorScheme} = require('./style_pages.cjs')

function triggerState(button,ascii) {
  const s = getComputedStyle(button)
  const ctx = document.createElement('canvas').getContext('2d',{willReadFrequently:true})
  function rgba(color) {
    ctx.clearRect(0,0,1,1)
    ctx.fillStyle = color
    ctx.fillRect(0,0,1,1)
    return [...ctx.getImageData(0,0,1,1).data]
  }
  const bracket = side => {
    const mark = getComputedStyle(button,side)
    // The reader gives decorative glyphs empty alternative text.
    return [mark.content.replace(/\s*\/\s*""$/,''),rgba(mark.color)]
  }
  return {
    ink:rgba(s.color), fill:rgba(s.backgroundColor), shadow:s.boxShadow,
    border:parseFloat(s.borderTopWidth) ? rgba(s.borderTopColor) : null,
    outline:s.outlineStyle==='none' ? null : [s.outlineStyle,s.outlineWidth,s.outlineOffset,rgba(s.outlineColor)],
    opacity:s.opacity, filter:s.filter, transform:s.transform,
    brackets:ascii ? [bracket('::before'),bracket('::after')] : null,
  }
}

function measure(panel, trigger) {
  const box = panel.getBoundingClientRect()
  const rows = [...panel.querySelectorAll('[role=option]')]
  const input = panel.querySelector('input')
  const ctx = document.createElement('canvas').getContext('2d',{willReadFrequently:true})
  function rgba(color) {
    ctx.clearRect(0,0,1,1)
    ctx.fillStyle = color
    ctx.fillRect(0,0,1,1)
    return [...ctx.getImageData(0,0,1,1).data]
  }
  const fits = el => {
    const rect = el.getBoundingClientRect()
    return rect.left>=box.left-1 && rect.top>=box.top-1 && rect.right<=box.right+1 &&
      rect.bottom<=box.bottom+1 && el.scrollWidth<=el.clientWidth+1 &&
      (!el.firstElementChild || el.firstElementChild.scrollWidth<=el.firstElementChild.clientWidth+1)
  }
  const style = getComputedStyle(panel)
  return {
    fits:box.left>=0 && box.top>=0 && box.right<=innerWidth+1 && box.bottom<=innerHeight+1 &&
      [input,...rows].every(fits) && panel.scrollWidth<=panel.clientWidth+1,
    triggerHeight:trigger.height, gap:box.y-trigger.y-trigger.height,
    left:box.x-trigger.x, extraWidth:box.width-trigger.width,
    // Exclude WebKit's horizontal scrollbar on the narrow Win95 reference.
    height:panel.clientHeight, radius:style.borderRadius, fill:rgba(style.backgroundColor),
    searchHeight:input.getBoundingClientRect().height,
    rows:rows.map(row=>{
      const rect = row.getBoundingClientRect()
      const s = getComputedStyle(row)
      return {
        label:row.textContent, selected:row.getAttribute('aria-selected'),
        height:rect.height, width:rect.width, top:rect.top-box.top, left:rect.left-box.left,
        font:[s.fontSize,s.lineHeight,s.fontWeight], padding:s.padding, radius:s.borderRadius,
        ink:rgba(s.color), fill:rgba(s.backgroundColor),
      }
    }),
  }
}

async function inspect(page,source,theme,width,height) {
  await resize(page,width,height)
  const demo = page.locator(source ? '.kb-style-slot-active .arcane-demo-preview-scope' :
    '[aria-label=Article] .arcane-ui').first()
  const trigger = demo.locator('button').first()
  const popup = page.locator(source ? '[role=listbox]:visible' : '[data-combobox-popup]:visible')
  const state = () => trigger.evaluate(triggerState,theme==='ascii')
  await page.mouse.move(1,1)
  await trigger.blur()
  const feedback = {rest:await state()}
  await trigger.hover()
  feedback.hover = await state()
  await page.mouse.down()
  try {
    feedback.pressed = await state()
  } finally {
    await page.mouse.up()
  }
  await popup.waitFor()
  await page.mouse.move(1,1)
  await resize(page,width,height)
  feedback.expanded = await state()
  const {fits,...metrics} = await popup.evaluate(measure,await trigger.boundingBox())
  if (!source) assert.ok(fits,[theme,width,colorScheme,'clipped popup'].join(' '))
  const rows = popup.getByRole('option')
  assert.equal(await rows.count(),3)
  for (const [i,name] of ['Jaspr','Flutter','React'].entries()) {
    assert.ok(metrics.rows[i].label.includes(name))
    assert.equal(metrics.rows[i].selected,String(i===0))
    // The source Win95 sidebar leaves a 16px trigger on phones. Require
    // the reader rows to use all the available space between the two insets.
    if (theme==='win95' && width===375) {
      if (!source) assert.equal(metrics.rows[i].width,(await popup.boundingBox()).width-4)
      delete metrics.rows[i].width
    }
  }
  await page.keyboard.press('Escape')
  await popup.waitFor({state:'hidden'})
  if (!source) {
    const focused = el => el===document.activeElement
    assert.ok(await trigger.evaluate(focused),'Escape should restore trigger focus')
    await trigger.press('Enter')
    const search = popup.locator('input[type=search]')
    await search.waitFor()
    assert.ok(await search.evaluate(focused),'Opening should focus search')
    await search.fill('missing')
    await rows.first().waitFor({state:'hidden'})
    await search.fill('flut')
    await rows.first().waitFor()
    assert.equal(await rows.count(),1)
    await search.press('ArrowDown')
    assert.ok(await rows.first().evaluate(focused),'Down should focus first search result')
    await page.keyboard.press('Enter')
    await popup.waitFor({state:'hidden'})
    assert.match(await trigger.innerText(),/Flutter/)
    await trigger.click()
    await rows.nth(2).waitFor()
    assert.equal(await rows.nth(1).getAttribute('aria-selected'),'true')
    await rows.first().click()
    await popup.waitFor({state:'hidden'})
    assert.match(await trigger.innerText(),/Jaspr/)
  }
  return {feedback,...metrics}
}

async function main() {
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const browser = await engine.launch()
  const failures = []
  function compare(expected,actual,path) {
    if (typeof expected==='number' && Math.abs(expected-actual)<=1) return
    if (expected && actual && typeof expected==='object') {
      for (const [key,value] of Object.entries(expected)) compare(value,actual[key],path+'.'+key)
    } else if (expected!==actual) {
      failures.push(path+' expected '+expected+', got '+actual)
    }
  }
  try {
    const path = 'docs/components/combobox'
    const pages = await Promise.all([open(browser,original+path+'/'),open(browser,reader+'#/jaspr/'+path)])
    pages[1].on('pageerror',error=>failures.push(error.message))
    for (const theme of Object.keys(themes)) {
      await Promise.all(pages.map(async(page,i)=>{
        page.setDefaultTimeout(5000)
        await resize(page,1440,920)
        await select(page,theme,i===0)
      }))
      for (const [width,height] of [[1440,920],[375,812]]) {
        const label = [theme,width,colorScheme].join(' ')
        const [before,after] = await Promise.all(pages.map((page,i)=>inspect(page,i===0,theme,width,height)))
        compare(before,after,label)
      }
    }
    assert.equal(failures.length,0,failures.join('\n'))
    console.log(engine.name(),colorScheme,'Combobox feedback, geometry, filtering and keyboard selection passed for seven themes.')
  } finally {
    await browser.close()
  }
}
main().catch(error=>{console.error(error);process.exitCode=1})
