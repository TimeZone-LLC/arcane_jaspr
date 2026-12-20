// node minimalism_fields.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {original, reader, colorScheme, select, resize} = require('./style_pages.cjs')

const editors = [
  ['input','input'], ['field','input'], ['input-group','input'], ['select','select, [role=combobox]'],
  ['combobox','button'], ['date-picker','button'], ['textarea','textarea'], ['input-otp','input'],
]

async function check(browser, hasTouch) {
  const viewport = {width:1440,height:920}
  const pages = await Promise.all([original,reader].map(() =>
    browser.newPage({viewport, colorScheme, hasTouch})))
  try {
    for (const [id,selector] of editors) {
      const route = 'docs/components/'+id
      const fields = await Promise.all(pages.map(async (page,i) => {
        await resize(page,viewport.width,viewport.height)
        const url = i ? reader+'#/jaspr/'+route : original+route+'/'
        const response = await page.goto(url,{waitUntil:'networkidle'})
        if (response) assert.ok(response.ok(),url)
        await select(page,'minimalism',i===0)
        const root = page.locator(i ? '[aria-label=Article] .arcane-ui'
          : '.kb-style-slot-active .arcane-demo-preview-scope').first()
        // The first button on a date picker is its trigger, before the clear action.
        return root.locator(selector).first()
      }))
      // Width alone must never switch the Minimalism field height.
      for (const width of [1440,375,320]) {
        const [source,app] = await Promise.all(fields.map(async field => {
          await resize(field.page(),width,viewport.height)
          return field.evaluate(el => ({
            height:el.getBoundingClientRect().height,
            minimum:getComputedStyle(el).minHeight,
          }))
        }))
        const label = [id,colorScheme,hasTouch?'touch':'mouse',width].join(' ')
        if (id === 'textarea') {
          assert.equal(source.minimum,'64px',label)
          assert.equal(app.minimum,source.minimum,label)
        } else {
          assert.equal(source.height,hasTouch && id !== 'input-otp' ? 44 : 36,label)
        }
        assert.equal(app.height,source.height,label)
      }
    }
    console.log('Minimalism fields match in',colorScheme,hasTouch?'touch':'mouse','at 1440, 375 and 320px')
  } finally {
    await Promise.all(pages.map(page => page.close()))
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

run().catch(error => { console.error(error); process.exitCode = 1 })
