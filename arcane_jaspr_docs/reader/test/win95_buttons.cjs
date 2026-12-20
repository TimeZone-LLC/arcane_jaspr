// node win95_buttons.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {original, reader, select, resize, colorScheme} = require('./style_pages.cjs')

async function check(browser, hasTouch) {
  const pages = await Promise.all([original + 'docs/components/button/',
    reader + '#/jaspr/docs/components/button'].map(async (url, i) => {
    const page = await browser.newPage({viewport:{width:1440,height:920}, hasTouch, colorScheme})
    const response = await page.goto(url, {waitUntil:'networkidle'})
    assert.ok(response.ok(), url)
    await select(page, 'win95', i === 0)
    return page
  }))
  try {
    // A large touchscreen and a narrow mouse window both get taller faces.
    for (const width of hasTouch ? [1024,375] : [1440,601,600,375,320,1440]) {
      const [source, app] = await Promise.all(pages.map(async (page,i) => {
        await resize(page,width,920)
        const selector = i === 0 ? '.kb-style-slot-active .win95-button'
          : '[aria-label=Article] [data-button-style=win95]'
        return page.locator(selector).evaluateAll(buttons =>
          ['Clicked 0','Secondary','Outline'].map(label => {
            const button = buttons.find(el => el.textContent.trim() === label)
            if (!button) throw Error('Missing button ' + label)
            const {width,height} = button.getBoundingClientRect()
            return {label,width,height}
          }))
      }))
      const name = [colorScheme,hasTouch ? 'touch' : 'mouse',width].join(' ')
      for (const [i, button] of source.entries()) {
        assert.equal(button.height, hasTouch || width <= 600 ? 44 : 30, name + ' reference')
        assert.equal(app[i].height, button.height, name + ' ' + button.label)
        assert.ok(Math.abs(app[i].width - button.width) <= 1, name + ' ' + button.label)
      }
      console.log(name, 'Win95 button sizes match')
    }
  } finally {
    await Promise.all(pages.map(page => page.close()))
  }
}

async function run() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    await check(browser, false)
    await check(browser, true)
  } finally {
    await browser.close()
  }
}
run().catch(error => { console.error(error); process.exitCode = 1 })
