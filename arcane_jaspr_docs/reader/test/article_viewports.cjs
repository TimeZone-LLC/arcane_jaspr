// node article_viewports.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, themes, colorScheme} = require('./style_pages.cjs')

function measure(source) {
  const root=document.querySelector(source ? '.kb-style-slot-active' : '[aria-label=Article]')
  const title=root.querySelector('h1')
  const box=title.getBoundingClientRect()
  const range=document.createRange()
  range.selectNodeContents(title)
  const edit=root.querySelector(source ? '.kb-edit-link a' : 'a[aria-label="Edit this page"]')
  const doc=document.documentElement
  return {
    gutter:innerWidth-doc.clientWidth, overflow:doc.scrollWidth-doc.clientWidth,
    x:box.x, y:box.y, width:box.width, height:box.height,
    ink:range.getBoundingClientRect().width,
    after:edit.getBoundingClientRect().top-box.bottom,
  }
}

async function run() {
  const browser=await chromium.launch({ignoreDefaultArgs:['--hide-scrollbars']})
  try {
    const pages=await Promise.all([open(browser,original+'docs/'),open(browser,reader+'#/jaspr/docs')])
    for (const theme of Object.keys(themes)) {
      await Promise.all(pages.map(async (page,i)=>{
        await resize(page,1440,900)
        await select(page,theme,i===0)
      }))
      for (const width of [1920,1730,1440,1281,1201,1120,1025,901,900,721,601,375,320]) {
        const [expected,actual]=await Promise.all(pages.map(async(page,i)=>{
          await resize(page,width,900)
          return page.evaluate(measure,i===0)
        }))
        const name=[theme,width,colorScheme].join(' ')
        assert.ok(expected.gutter>0,name+' requires visible scrollbars')
        assert.equal(actual.gutter,expected.gutter,name+' scrollbar width')
        assert.ok(actual.overflow<=1,name+' horizontal overflow')
        // The old Win95 sidebar leaves only 13px for text at 320px.
        if(theme==='win95' && width<=900) {
          assert.ok(actual.width>=width-actual.gutter-60,name+' narrow Win95 article')
          continue
        }
        const printed = ['neucomic','neubrutalism'].includes(theme)
        const reclaimed = (printed && width>900 && width<=1280) ||
          (theme==='win95' && width>=1120 && width<=1200)
        if (reclaimed) {
          // The original kept an empty outline beside the article. Only
          // the reading measure limits line length once that space is free.
          const pane = width-actual.gutter-280
          const column = Math.min(760,pane-2*width*.04)
          const x = printed ? 280+(pane-column)/2 : 267
          const size = printed ? Math.min(606,column) : Math.min(851,width-actual.gutter-291)
          assert.ok(Math.abs(actual.x-x)<=1 && Math.abs(actual.width-size)<=1,name+' article column')
          assert.ok(actual.ink<=actual.width+1 && actual.after>0,name+' readable content')
          assert.ok(Math.abs(actual.y-expected.y)<=1,name+' heading top')
          continue
        }
        if(printed && expected.ink>expected.width+1) {
          assert.ok(actual.ink<=actual.width+1,name+' printed heading overflow')
          expected.height*=2
        }
        for (const key of ['x','y','width','height','after']) {
          assert.ok(Math.abs(actual[key]-expected[key])<=1,
            name+' '+key+' expected '+expected[key]+' got '+actual[key])
        }
      }
    }
    const input = await open(browser,reader+'#/jaspr/docs/components/input')
    for (const theme of Object.keys(themes)) {
      await resize(input,1380,900)
      await select(input,theme,false)
      for (const width of [1024,1380,1920,375]) {
        await resize(input,width,900)
        const geometry = await input.evaluate(()=>{
          const pane = document.querySelector('[aria-label=Article]').getBoundingClientRect()
          const links = document.querySelector('[aria-label="Previous and next page"]').getBoundingClientRect()
          const crumbs = document.querySelector('[aria-label=Breadcrumb]').getBoundingClientRect()
          return {outline:!!document.querySelector('.reader-outline'),
            left:links.left-pane.left,right:pane.right-links.right,
            inset:crumbs.left-pane.left,width:crumbs.width,pane:pane.width}
        })
        const label = [theme,width,JSON.stringify(geometry)].join(' ')
        assert.equal(geometry.outline,false,label)
        assert.ok(Math.abs(geometry.left-geometry.right)<1,label)
        assert.ok(geometry.width>=Math.min(1088,geometry.pane-112)-1,label)
        assert.ok(geometry.inset>=0,label)
      }
    }
    console.log(colorScheme,'91 article layouts and 28 centered component pages passed')
  } finally {await browser.close()}
}
run().catch(error=>{console.error(error);process.exitCode=1})
