// node minimalism_touch.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {original,reader,colorScheme,select,resize} = require('./style_pages.cjs')

// Compare the whole label for choices. The square, dot or track inside it
// stays compact even when the row becomes a larger touch target.
const controls = [
  ['checkbox','.arcane-checkbox-wrapper','.check'],
  ['radio-group','.arcane-radio-item','.check'],
  ['switch','.arcane-toggle-wrapper','.check'],
  ['tabs','.arcane-tabs-list,.arcane-tab','[role=tablist],[role=tab]'],
  ['toggle','.arcane-toggle-button','button[data-toggle]'],
  ['toggle-group','.arcane-toggle-group-item','button[data-toggle][data-grouped]'],
  ['pagination','.arcane-pagination-link','button[data-page-style]'],
  ['calendar','.arcane-calendar-nav-btn,.arcane-calendar-day','button[data-calendar]'],
]

function sizes(elements) {
  return elements.map(el => {
    const {height,width} = el.getBoundingClientRect()
    const navigation = el.matches('.arcane-calendar-nav-btn,[data-calendar]:not([aria-pressed])')
    return {height,navWidth:navigation ? width : null}
  })
}

async function check(browser,hasTouch) {
  const pages = await Promise.all([original,reader].map(() =>
    browser.newPage({hasTouch,colorScheme,reducedMotion:'reduce'})))
  try {
    for (const [slug,sourceSelector,readerSelector] of controls) {
      const route = 'docs/components/'+slug
      const items = await Promise.all(pages.map(async (page,index) => {
        await page.setViewportSize({width:1440,height:920})
        const url = index ? reader+'#/jaspr/'+route : original+route+'/'
        const response = await page.goto(url,{waitUntil:'domcontentloaded'})
        if (response) assert.ok(response.ok(),url)
        await select(page,'minimalism',index===0)
        const scope = page.locator(index ? '[aria-label=Article]' : '.kb-style-slot-active')
        const list = scope.locator(index ? readerSelector : sourceSelector)
        await list.first().waitFor()
        return list
      }))
      // A wide touch device and a narrow mouse window exercise opposite
      // sides of the media query without relying on a viewport breakpoint.
      for (const width of [1440,375,320]) {
        const [expected,actual] = await Promise.all(items.map(async list => {
          await resize(list.page(),width,920)
          return list.evaluateAll(sizes)
        }))
        const label = [slug,width,hasTouch?'touch':'mouse',colorScheme].join(' ')
        assert.ok(expected.length,label)
        assert.equal(actual.length,expected.length,label)
        expected.forEach(({height,navWidth},i) => {
          const entry = label+' item '+i
          if (hasTouch) assert.ok(height>=44,entry+' original target')
          assert.equal(actual[i].height,height,entry+' height')
          if (navWidth != null) {
            assert.ok(Math.abs(actual[i].navWidth-navWidth)<.1,entry+' navigation width')
          }
        })
      }
    }
    console.log('Minimalism control sizes matched at 1440, 375 and 320px',hasTouch?'touch':'mouse',colorScheme)
  } finally {
    await Promise.all(pages.map(page=>page.close()))
  }
}

async function run() {
  const browser = await chromium.launch()
  try {
    await check(browser,true)
    await check(browser,false)
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
