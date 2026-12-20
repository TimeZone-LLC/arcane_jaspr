// node menu_surfaces.cjs [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium, webkit} = require('playwright')
const {open, resize, select, colorScheme} = require('./style_pages.cjs')
const engine = process.argv.includes('--webkit') ? webkit : chromium
const reader = process.argv.slice(2).find(arg => !arg.startsWith('--')) || 'http://127.0.0.1:19848/reader/'

// Original File and context examples: width, height and command height.
// The ASCII reference expands past the viewport. Keep its rows and rules
// while requiring a content-sized panel that fits on a phone.
const sizes = {
  ascii:         [[200,228,44], [200,316,44]],
  win95:         [[180,96,28], [160,152,28]],
  minimalism:    [[192,115,32], [148,179,32]],
  shadcn:        [[192,115,32], [148,179,32]],
  // Neon adds a 16px gutter to the original 126px context menu. The
  // original check mark overlapped the beginning of the label.
  neon:          [[200,128,38.4], [142,141,25.6]],
  neucomic:      [[200,151,39.6], [187,234,39.6]],
  neubrutalism:  [[200,165,43.8], [189,257,43.8]],
}

function measure(menu) {
  const rect = menu.getBoundingClientRect()
  const rows = [...menu.querySelectorAll('[role^=menuitem]')]
  const checks = rows.filter(row=>row.getAttribute('aria-checked') === 'true')
  return {
    width:rect.width, height:rect.height, rows:rows.map(el=>el.getBoundingClientRect().height),
    visible:rect.left >= 0 && rect.top >= 0 && rect.right <= innerWidth+1 && rect.bottom <= innerHeight+1,
    clipped:[menu,...rows].some(el=>el.scrollWidth > el.clientWidth+1 || el.scrollHeight > el.clientHeight+1),
    marks:checks.map(row=>{
      const mark = row.querySelector('[aria-hidden=true]')?.getBoundingClientRect()
      const text = row.lastElementChild.getBoundingClientRect()
      return !!mark && mark.width > 0 && mark.left >= rect.left && mark.right <= text.left
    }),
  }
}

async function check(browser, context, failures) {
  const route = context ? 'context-menu' : 'menubar'
  const page = await open(browser,reader.replace(/\/?$/, '/')+'#/jaspr/docs/components/'+route)
  try {
    const demo = page.locator('[aria-label=Article] .arcane-ui').first()
    const trigger = demo.locator('button[aria-haspopup=menu]').first()
    const menu = demo.getByRole('menu')
    const focused = () => page.evaluate(()=>document.activeElement.getAttribute('aria-label'))
    const last = context ? 'Show details' : 'Exit'
    for (const [theme,dimensions] of Object.entries(sizes)) {
      await resize(page,1440,920)
      await select(page,theme,false)
      for (const width of [1440,375]) {
        const label = [route,theme,width,colorScheme].join(' ')
        await resize(page,width,920)
        await trigger.scrollIntoViewIfNeeded()
        await trigger.press(context ? 'Shift+F10' : 'ArrowDown')
        await menu.waitFor()
        await resize(page,width,920)
        const box = await menu.evaluate(measure)
        if (context) assert.deepEqual(box.marks,[true,true],label+' check marks and labels')
        let [w,h,row] = dimensions[Number(context)]
        if (theme === 'win95') {
          // Small screens use 44px bar commands. The dark context menu
          // uses the wider sans-serif face instead of the pixel font.
          if (!context && width === 375) [h,row] = [144,44]
          if (context && colorScheme === 'dark') w = 162
        }
        // Context menus use the intrinsic width of their longest label.
        const tolerance = theme === 'ascii' && context ? 24 : context ? 3 : 1
        if (!box.visible || box.clipped || Math.abs(box.width-w)>tolerance ||
            Math.abs(box.height-h)>1 || box.rows.length !== (context ? 5 : 3) ||
            box.rows.some(height=>Math.abs(height-row)>0.5)) {
          failures.push(label+' expected '+[w,h,row]+', got '+JSON.stringify(box))
        }
        assert.equal(await focused(),context ? 'Copy' : 'New',label)
        for (const [key,name] of [
          ['ArrowDown',context ? 'Rename' : 'Open'],
          ['End',last], ['ArrowDown',context ? 'Copy' : 'New'], ['ArrowUp',last],
        ]) {
          await page.keyboard.press(key)
          assert.equal(await focused(),name,label+' '+key)
        }
        await page.keyboard.press('Escape')
        await menu.waitFor({state:'hidden'})
        assert.ok(await trigger.evaluate(el=>el===document.activeElement),label+' focus after Escape')

        await trigger.click({button:context?'right':'left'})
        await menu.waitFor()
        if (width === 375) await page.keyboard.press('ArrowDown')
        await page.keyboard.press('Enter')
        await menu.waitFor({state:'hidden'})
        if (context) {
          const action = width === 375 ? /Rename selected/i : /Copy selected/i
          assert.match(await demo.innerText(),action,label)
        }
      }
    }
  } finally {
    await page.close()
  }
}

async function main() {
  const browser = await engine.launch()
  const failures = []
  try {
    await check(browser,false,failures)
    await check(browser,true,failures)
    assert.equal(failures.length,0,failures.join('\n'))
    console.log(engine.name(),colorScheme,'menubar and context menu sizing, focus and activation passed in seven themes.')
  } finally {
    await browser.close()
  }
}
main().catch(error=>{console.error(error);process.exitCode=1})
