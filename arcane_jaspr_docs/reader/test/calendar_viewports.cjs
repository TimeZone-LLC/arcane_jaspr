// node calendar_viewports.cjs [original-root] [reader-root] [--dark] [--scrollbars]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, themes, colorScheme} = require('./style_pages.cjs')

async function measure(page, source, width) {
  await resize(page,width,900)
  const calendar = page.locator(source
    ? '.kb-style-slot-active .arcane-demo-preview-scope .arcane-box > *'
    : '[aria-label="Article"] .arcane-ui section').first()
  return calendar.evaluate(root => {
    const box = node => {
      const {x,y,width,height} = node.getBoundingClientRect()
      return {center:x+width/2,top:y,width,height}
    }
    const buttons = [...root.querySelectorAll('button')].map(box)
    const overflow = [...root.querySelectorAll('.au-scroll-x'),root]
      .some(node => node.scrollWidth > node.clientWidth + 1)
    return {sample:box(root),controls:buttons.slice(0,3),days:buttons.slice(3),overflow}
  })
}

async function run() {
  const browser = await chromium.launch({
    executablePath:process.env.CHROME_EXECUTABLE,
    ignoreDefaultArgs:process.argv.includes('--scrollbars') ? ['--hide-scrollbars'] : []
  })
  try {
    const route = 'docs/components/calendar'
    const pages = await Promise.all([
      open(browser,original+route+'/'),open(browser,reader+'#/jaspr/'+route)
    ])
    for (const theme of Object.keys(themes)) {
      await Promise.all(pages.map(async (page,i) => {
        await resize(page,1440,900)
        await select(page,theme,i===0)
      }))
      for (const width of [1440,375,320]) {
        const name = [theme,width,colorScheme].join(' ')
        const [before,after] = await Promise.all(pages.map((p,i) => measure(p,i===0,width)))
        const close = (a,b,label) => assert.ok(Math.abs(a-b)<=1,name+' '+label+' expected '+a+', got '+b)
        assert.equal(after.overflow,false,name+' unexpected horizontal scroll')
        assert.equal(after.days.length,42,name)
        const classic = theme === 'win95'
        const minWidth = classic ? 26 : theme === 'ascii' ? 30 : 24
        for (const [i,day] of after.days.entries()) {
          assert.ok(day.width >= minWidth-.1,name+' day '+i+' too narrow')
          assert.ok(Math.abs(day.center-after.sample.center)+day.width/2 <= after.sample.width/2+1,
            name+' day '+i+' outside calendar')
        }
        // On phones the original Win95 sidebar leaves only a few pixels for the calendar.
        if (classic && width < 600) continue
        for (const key of ['center','top','height']) close(before.sample[key],after.sample[key],key)
        for (const [i,button] of before.controls.entries()) {
          for (const key of ['center','top','width','height']) {
            close(button[key],after.controls[i][key],'navigation '+i+' '+key)
          }
        }
        // Only widen weeks that would otherwise overlap or clip the day labels.
        const extra = 7*Math.max(0,minWidth-before.days[0].width)
        close(before.sample.width+extra,after.sample.width,'panel width')
        for (const [i,day] of before.days.entries()) {
          close(day.top,after.days[i].top,'day '+i+' top')
          close(day.height,after.days[i].height,'day '+i+' height')
        }
      }
    }
    console.log('Calendar controls and all 42 days passed at desktop and phone widths ('+colorScheme+').')
  } finally {
    await browser.close()
  }
}
run().catch(error => {console.error(error);process.exitCode=1})
