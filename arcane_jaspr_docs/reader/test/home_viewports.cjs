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
    const author = [...root.querySelectorAll('*')].find(node=>
      !node.children.length && node.textContent.trim()==='Write Markdown once.')
    return {
      gutter:innerWidth-doc.clientWidth,
      overflow:doc.scrollWidth-doc.clientWidth,
      sidebar:!!rail && rail.width>0 && rail.left>=0,
      x:heading.x,
      y:heading.y,
      terminal:author?.getBoundingClientRect().x,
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
      const print = theme==='neucomic' || theme==='neubrutalism'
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
          // Win95 retains an empty sidebar column on the original mobile site.
          if (theme==='win95' && width<=900) continue
          const compare = prop => {
            if (!(Math.abs(actual[prop]-expected[prop])<=1)) failures.push([key,prop,actual[prop],expected[prop]])
          }
          compare('x')
          if (!print) compare('y')
          // The printed headings intentionally fit narrow columns and the
          // terminal stacks early to avoid the original overlap.
          if (!showcase && (!print || width===1440)) compare('terminal')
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
