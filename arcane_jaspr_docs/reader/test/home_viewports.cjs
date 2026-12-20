// node home_viewports.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, themes, colorScheme} = require('./style_pages.cjs')

async function measure(page, source, theme, width) {
  await resize(page,width,900)
  return page.evaluate(({source,theme}) => {
    const doc = document.documentElement
    const root = document.querySelector(source ? '.kb-style-slot-active' : '[aria-label=Article]')
    const sidebar = document.querySelector(source ? '.kb-style-slot-active a.sidebar-link' :
      '[aria-label="Documentation navigation"] a')
    const rail = sidebar?.getBoundingClientRect()
    const title = root.querySelector(theme==='ascii' ? 'pre' : 'h1')
    const heading = title.getBoundingClientRect()
    return {
      gutter:innerWidth-doc.clientWidth,
      overflow:doc.scrollWidth-doc.clientWidth,
      sidebar:!!rail && rail.width>0 && rail.left>=0,
      x:heading.x,
      y:heading.y,
      title:title.textContent.trim(),
      visible:heading.width>0 && heading.height>0 && heading.top>=0 && heading.bottom<=innerHeight &&
        heading.left>=0 && heading.right<=doc.clientWidth+1 && title.scrollWidth<=title.clientWidth+1,
      guide:!!root.querySelector('.reader-landing'),
    }
  },{source,theme})
}

async function main() {
  const browser = await chromium.launch({
    executablePath:process.env.CHROME_EXECUTABLE,
    ignoreDefaultArgs:['--hide-scrollbars'],
  })
  const failures = []
  try {
    const app = await open(browser,reader+'#/jaspr')
    for (const theme of Object.keys(themes)) {
      const showcase = theme==='ascii' || theme==='minimalism'
      const source = await open(browser,original+(showcase ? theme+'/' : ''))
      try {
        const pages = [source,app]
        await Promise.all(pages.map(async (page,i)=>{
          await resize(page,1440,900)
          await select(page,theme,i===0)
        }))
        // CSS media queries use the viewport including the scrollbar, while
        // the content itself must fit in the narrower document client area.
        for (const width of [900,901,1024,1025,1100,1101,1440]) {
          const [expected,actual] = await Promise.all(pages.map((page,i)=>measure(page,i===0,theme,width)))
          const key = [theme,colorScheme,width].join(' ')
          assert.ok(actual.gutter>0,key+' needs a reserved scrollbar gutter')
          assert.equal(actual.gutter,expected.gutter,key+' scrollbar width')
          assert.ok(actual.overflow<=1,key+' horizontal overflow')
          if (actual.sidebar!==expected.sidebar) failures.push([key,'sidebar',actual.sidebar,expected.sidebar])
          if (showcase) {
            for (const prop of ['x','y']) {
              if (Math.abs(actual[prop]-expected[prop])>1) failures.push([key,prop,actual[prop],expected[prop]])
            }
          } else {
            assert.equal(actual.title,themes[theme],key+' theme heading')
            assert.ok(actual.visible,key+' theme heading outside viewport')
            assert.equal(actual.guide,false,key+' guide must start collapsed')
          }
        }
      } finally {
        await source.close()
      }
    }
  } finally {
    await browser.close()
  }
  assert.deepEqual(failures,[])
  console.log('Seven Home layouts passed visible scrollbar breakpoints',colorScheme)
}

main().catch(error=>{console.error(error);process.exitCode=1})
