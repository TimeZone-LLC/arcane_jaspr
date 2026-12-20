// node lexicon_table_scroll.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, colorScheme} = require('./style_pages.cjs')

function measure(source) {
  const root = document.querySelector(source ? '.kb-style-slot-active' : '[aria-label=Article]')
  return [...root.querySelectorAll('table')].map(table => {
    // In narrow ASCII layouts the original table is itself the scrolling
    // block. The reader always uses a wrapper around its intrinsic table.
    const scroller = getComputedStyle(table).display==='block' ? table : table.parentElement
    const style = getComputedStyle(scroller)
    const gutter = scroller.offsetHeight - scroller.clientHeight -
      parseFloat(style.borderTopWidth) - parseFloat(style.borderBottomWidth)
    const {x,y,width,height} = table.querySelector('tbody').getBoundingClientRect()
    return {
      x,y,width,height,gutter,
      overflow:scroller.scrollWidth-scroller.clientWidth,
      color:style.scrollbarColor,
    }
  })
}

async function check(browser,path) {
  const slug = 'reference/'+path
  const pages = await Promise.all([
    open(browser,new URL('/arcane_lexicon/'+slug+'/',original).href),
    open(browser,reader+'#/lexicon/'+slug),
  ])
  try {
    for (const theme of ['ascii','minimalism','shadcn','neon','neubrutalism']) {
      await Promise.all(pages.map(async (page,i)=>{
        await resize(page,1440,900)
        await select(page,theme,i===0)
      }))
      for (const width of [375,1440]) {
        const [expected,actual] = await Promise.all(pages.map(async (page,i)=>{
          await resize(page,width,900)
          return page.evaluate(measure,i===0)
        }))
        const label = [path,theme,width,colorScheme].join(' ')
        assert.ok(expected.length>0,label+' missing reference table')
        assert.equal(actual.length,expected.length,label+' table count')
        if (width===375 && path==='frontmatter') {
          assert.ok(expected[0].gutter>0,label+' expected a visible horizontal scrollbar')
        }
        for (const [index,row] of expected.entries()) {
          const got = actual[index]
          const key = label+' table '+(index+1)
          for (const prop of ['gutter','overflow','x','y','width','height']) {
            assert.ok(Math.abs(got[prop]-row[prop])<1,key+' '+prop+' '+got[prop]+' vs '+row[prop])
          }
          if (row.gutter>0) assert.equal(got.color,row.color,key+' scrollbar color')
        }
      }
    }
  } finally {
    await Promise.all(pages.map(page=>page.close()))
  }
}

async function main() {
  const browser = await chromium.launch({
    executablePath:process.env.CHROME_EXECUTABLE,
    ignoreDefaultArgs:['--hide-scrollbars'],
  })
  try {
    for (const path of ['frontmatter','site-config','section-config']) await check(browser,path)
    console.log('Lexicon table positions and horizontal scrollbars matched',colorScheme)
  } finally {
    await browser.close()
  }
}
main().catch(error=>{console.error(error);process.exitCode=1})
