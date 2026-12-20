// node printed_actions.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, colorScheme} = require('./style_pages.cjs')

const routes = [
  ...['button','context-menu','dialog','dropdown-menu','hover-card','menubar',
    'popover','sheet','sonner','tooltip'].map(id=>'components/'+id),
  ...['aliases','styling','theming','tokens'].map(id=>'concepts/'+id),
]

function measure(source) {
  const root = document.querySelector(source ? '.kb-style-slot-active .arcane-demo-preview-scope .arcane-box > *'
    : '[aria-label=Article] .arcane-ui section')
  const rect = node => {
    const {x,y,width,height} = node.getBoundingClientRect()
    return {center:x+width/2,y,width,height}
  }
  return {
    sample:rect(root),
    actions:[...root.querySelectorAll('button')].map(rect).filter(box=>box.width>0),
    overflow:document.documentElement.scrollWidth-document.documentElement.clientWidth,
  }
}

async function check(browser,route) {
  const pages = await Promise.all([open(browser,original+'docs/'+route+'/'),
    open(browser,reader+'#/jaspr/docs/'+route)])
  try {
    for (const theme of ['neubrutalism','neucomic']) {
      await Promise.all(pages.map(async (page,i)=>{
        await resize(page,1440,900)
        await select(page,theme,i===0)
      }))
      for (const width of [320,375,390,912]) {
        const [expected,actual] = await Promise.all(pages.map(async (page,i)=>{
          await resize(page,width,900)
          return page.evaluate(measure,i===0)
        }))
        const label = [route,theme,colorScheme,width].join(' ')
        assert.ok(actual.overflow<=1,label+' document overflow')
        assert.ok(expected.actions.length>0,label+' missing reference')
        assert.equal(actual.actions.length,expected.actions.length,label+' action count')
        const compare = (where,a,b) => {
          for (const key of ['center','y','height','width']) {
            // The original styling action can exceed the inner card.
            // Keep its center, baseline and height while fitting the inset.
            if (route==='concepts/styling' && where===0 && key==='width' &&
                b.width>expected.sample.width-16) {
              assert.ok(a.width<=b.width+1 && a.width<=actual.sample.width,label+' action too wide')
              continue
            }
            assert.ok(Math.abs(a[key]-b[key])<1,label+' '+where+' '+key+' '+a[key]+' vs '+b[key])
          }
        }
        compare('sample',actual.sample,expected.sample)
        actual.actions.forEach((button,index)=>compare(index,button,expected.actions[index]))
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
    for (const route of routes) await check(browser,route)
    console.log('NeuComic and NeuBrutalism action layouts matched',colorScheme)
  } finally {
    await browser.close()
  }
}

main().catch(error=>{console.error(error);process.exitCode=1})
