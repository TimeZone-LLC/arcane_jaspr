// node minimalism_menu.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {original, reader, colorScheme, select, resize} = require('./style_pages.cjs')

function measure(panel) {
  const box = panel.getBoundingClientRect()
  const rows = [...panel.querySelectorAll('[role^=menuitem]')].map(item => {
    // Measure the rendered text, excluding the decorative check or radio mark.
    const walker = document.createTreeWalker(item,NodeFilter.SHOW_TEXT)
    while (walker.nextNode()) {
      const node = walker.currentNode
      if (!node.data.trim() || node.parentElement.closest('[aria-hidden=true]')) continue
      const range = document.createRange()
      range.selectNodeContents(node)
      const text = range.getBoundingClientRect()
      const style = getComputedStyle(node.parentElement)
      return {
        label:node.data.trim(), height:item.getBoundingClientRect().height,
        font:style.fontFamily.split(',')[0].replaceAll('"',''),
        size:style.fontSize, weight:style.fontWeight, line:style.lineHeight,
        x:text.left-box.left, y:text.top-box.top,
      }
    }
    throw Error('Missing menu label')
  })
  return {width:box.width,rows}
}

async function check(browser,hasTouch,failures) {
  const route = 'docs/components/dropdown-menu'
  const pages = await Promise.all([original+route+'/',reader+'#/jaspr/'+route].map(async (url,i) => {
    const page = await browser.newPage({viewport:{width:1440,height:920},hasTouch,colorScheme,reducedMotion:'reduce'})
    const response = await page.goto(url,{waitUntil:'networkidle'})
    assert.ok(response.ok(),url)
    await select(page,'minimalism',i===0)
    return page
  }))
  try {
    for (const width of [1440,375]) {
      const [source,app] = await Promise.all(pages.map(async (page,i) => {
        await resize(page,width,920)
        const scope = page.locator(i ? '[aria-label=Article] .arcane-ui' :
          '.kb-style-slot-active .arcane-demo-preview-scope').first()
        const trigger = scope.getByText('Open menu',{exact:true})
        if (hasTouch) await trigger.tap()
        else await trigger.click()
        const menu = page.getByRole('menu').filter({hasText:'Profile'})
        await menu.waitFor()
        await resize(page,width,920)
        const result = await menu.evaluate(measure)
        await page.keyboard.press('Escape')
        await menu.waitFor({state:'hidden'})
        return result
      }))
      const name = [colorScheme,hasTouch?'touch':'mouse',width].join(' ')
      assert.deepEqual(source.rows.map(row=>row.label),['Profile','Billing','Show status',
        'Show details','Required setting','Comfortable','Compact','Sign out'],name)
      assert.equal(app.rows.length,source.rows.length,name)
      const compare = (key,expected,actual,tolerance=0) => {
        const ok = tolerance ? Math.abs(expected-actual)<=tolerance : expected===actual
        if (!ok) failures.push(name+' '+key+' expected '+expected+', got '+actual)
      }
      // The source rounds its intrinsic width up to the next CSS pixel.
      compare('panel width',source.width,Math.ceil(app.width))
      source.rows.forEach((row,i) => {
        for (const [key,value] of Object.entries(row)) {
          compare(row.label+' '+key,value,app.rows[i][key],key==='x'||key==='y' ? 1 : 0)
        }
      })
    }
  } finally {
    await Promise.all(pages.map(page=>page.close()))
  }
}

async function run() {
  const browser = await chromium.launch()
  const failures = []
  try {
    await check(browser,true,failures)
    await check(browser,false,failures)
    assert.equal(failures.length,0,failures.join('\n'))
    console.log('Minimalism menu typography, labels and panel matched touch and mouse at 1440 and 375px in',colorScheme)
  } finally {
    await browser.close()
  }
}

run().catch(error=>{console.error(error);process.exitCode=1})
