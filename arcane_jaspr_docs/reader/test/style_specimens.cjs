// node style_specimens.cjs [original-root] [reader-root] [--dark] [--scrollbars]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, colorScheme, themes} = require('./style_pages.cjs')

function measure(source) {
  const root = document.querySelector(source
    ? '.kb-style-slot-active .arcane-demo-preview-scope .arcane-box > *'
    : '[aria-label=Article] .arcane-ui section')
  const sample = root.getBoundingClientRect()
  const lines = []
  const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT)
  while (walker.nextNode()) {
    const text = walker.currentNode
    if (!/[a-z]/i.test(text.data) || text.parentElement.closest('[aria-hidden=true]')) continue
    const range = document.createRange()
    range.selectNodeContents(text)
    for (const rect of range.getClientRects()) {
      lines.push([rect.y, rect.height, rect.width])
    }
  }
  const actions = [...root.querySelectorAll('button')].map(el => {
    const {x,y,width,height} = el.getBoundingClientRect()
    return [x+width/2,y,height,width]
  })
  return {lines, actions, box:[sample.x,sample.y,sample.width,sample.height],
    overflow:document.documentElement.scrollWidth-document.documentElement.clientWidth}
}

async function check(browser, route) {
  const pages = await Promise.all([
    open(browser, original+route+'/'), open(browser, reader+'#/jaspr/'+route)
  ])
  try {
    for (const theme of Object.keys(themes)) {
      await Promise.all(pages.map(async (page,i) => {
        await resize(page,1440,900)
        await select(page,theme,i===0)
      }))
      for (const width of [1440,912,375,320]) {
        const name = [route,theme,width,colorScheme].join(' ')
        const [expected,actual] = await Promise.all(pages.map(async (page,i) => {
          await resize(page,width,900)
          return page.evaluate(measure,i===0)
        }))
        assert.ok(actual.overflow <= 1, name+' overflow')
        assert.ok(actual.lines.length, name+' missing specimen')
        if (theme==='win95' && width<900) continue // original sidebar fills the viewport
        const match = (a,b,label) => assert.ok(a.every((v,i)=>Math.abs(v-b[i])<=1),
          name+' '+label+' expected '+a+' got '+b)
        match(expected.box,actual.box,'sample')
        assert.equal(actual.actions.length,expected.actions.length,name+' actions')
        assert.equal(actual.lines.length,expected.lines.length,name+' lines')
        const printed = route.endsWith('/styling') && theme.startsWith('neu')
        expected.actions.forEach((action,i)=>{
          const compact = printed && i===0 && action[3]>expected.box[2]-16
          match(compact ? action.slice(0,3) : action,actual.actions[i],'action '+i)
          if (compact) assert.ok(actual.actions[i][3]<=actual.box[2],name+' action too wide')
        })
        expected.lines.forEach((line,i)=>{
          // A printed badge can reduce its tracking to fit inside the card.
          match(printed && !i ? line.slice(0,2) : line,actual.lines[i],'line '+i)
        })
      }
    }
  } finally {await Promise.all(pages.map(page=>page.close()))}
}

async function run() {
  const browser = await chromium.launch({
    executablePath:process.env.CHROME_EXECUTABLE,
    ignoreDefaultArgs:process.argv.includes('--scrollbars') ? ['--hide-scrollbars'] : []
  })
  try {
    for (const route of ['docs/styles/typography','docs/components/typography',
      'docs/styles/display','docs/concepts/styling']) await check(browser,route)
    console.log('Typography, display and styling specimens matched in all seven themes',colorScheme)
  } finally {await browser.close()}
}
run().catch(error=>{console.error(error);process.exitCode=1})
