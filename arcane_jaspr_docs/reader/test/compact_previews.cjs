// node compact_previews.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, colorScheme, themes} = require('./style_pages.cjs')

const print = ['neucomic','neubrutalism']
const simple = ['minimalism','shadcn']
const cases = {
  'input-otp':print, 'date-picker':print, alert:print, switch:print,
  collapsible:simple, chart:simple, 'data-table':['neon'],
  resizable:Object.keys(themes),
}

function measure(root, id) {
  const rect = node => {
    const {x,y,width,height} = node.getBoundingClientRect()
    return [x,y,width,height]
  }
  const digits = id==='input-otp' ? [...root.querySelectorAll('input')].map(rect) : []
  const panels = id==='resizable' ? [...root.querySelectorAll(
    '[class*="resizable-panel"],[role=region]')].map(panel=>{
      const style = getComputedStyle(panel)
      return {box:rect(panel),bar:[style.scrollbarWidth,style.scrollbarColor]}
    }) : []
  const split = []
  if (['alert','switch','collapsible'].includes(id)) {
    const walker = document.createTreeWalker(root,NodeFilter.SHOW_TEXT)
    while (walker.nextNode()) {
      const text = walker.currentNode
      for (const word of text.data.matchAll(/[a-zA-Z]+/g)) {
        const range = document.createRange()
        range.setStart(text,word.index)
        range.setEnd(text,word.index+word[0].length)
        if (range.getClientRects().length>1) split.push(word[0])
      }
    }
  }
  return {sample:rect(root),digits,panels,split,
    overflow:document.documentElement.scrollWidth-document.documentElement.clientWidth}
}

async function check(browser,id,styles) {
  const route = 'docs/components/'+id
  const pages = await Promise.all([open(browser,original+route+'/'),open(browser,reader+'#/jaspr/'+route)])
  try {
    for (const theme of styles) {
      await Promise.all(pages.map(async (page,i)=>{
        await resize(page,1440,920)
        await select(page,theme,!i)
      }))
      for (const width of [1440,912,375,320]) {
        const label = [id,theme,width,colorScheme].join(' ')
        const [expected,actual] = await Promise.all(pages.map(async (page,i)=>{
          await resize(page,width,900)
          return page.locator(i ? '[aria-label=Article] .arcane-ui section' :
            '.kb-style-slot-active .arcane-demo-preview-scope .arcane-box > *')
            .first().evaluate(measure,id)
        }))
        assert.ok(actual.overflow<=1,label+' document overflow')
        assert.deepEqual(actual.split,[],label+' split a word')
        if (theme==='ascii') {
          const [reference,rule] = await Promise.all([
            pages[0].locator('.kb-style-slot-active .arcane-demo-meta').first().evaluate(el=>
              parseFloat(getComputedStyle(el,'::after').width)),
            pages[1].getByText('Component: '+id,{exact:true}).evaluate(el=>{
              const divider = el.nextElementSibling
              return divider?.textContent.includes('┄') ? divider.getBoundingClientRect().width : 0
            }),
          ])
          assert.ok(rule>0 && Math.abs(reference-rule)<=1,label+' divider '+rule+' vs '+reference)
        }
        // The reference Win95 sidebar leaves no usable column at phone widths.
        if (theme==='win95' && width<=900) continue
        const match = (a,b) => assert.ok(a.every((v,i)=>Math.abs(v-b[i])<=1),label+' '+a+' vs '+b)
        if (id==='switch' && theme==='neubrutalism' && width===320) {
          // The reader borrows padding so the long switch label stays inside its frame.
          assert.ok(actual.sample[3]<=expected.sample[3]+1,label+' extra rows')
        } else match(actual.sample,expected.sample)
        if (id==='input-otp') {
          assert.equal(actual.digits.length,6,label)
          actual.digits.forEach((digit,i)=>match(digit,expected.digits[i]))
        }
        if (id==='resizable') {
          assert.equal(actual.panels.length,2,label)
          actual.panels.forEach((panel,i)=>{
            match(panel.box,expected.panels[i].box)
            assert.deepEqual(panel.bar,expected.panels[i].bar,label+' pane scrollbar')
          })
        }
      }
    }
  } finally {await Promise.all(pages.map(p=>p.close()))}
}

async function run() {
  const browser = await chromium.launch({ignoreDefaultArgs:['--hide-scrollbars']})
  const failures = []
  try {
    for (const [id,styles] of Object.entries(cases)) {
      try {await check(browser,id,styles)}
      catch (error) {failures.push(error.message)}
    }
    assert.equal(failures.length,0,failures.join('\n'))
    console.log('Compact previews matched with visible scrollbars',colorScheme)
  } finally {await browser.close()}
}
run().catch(error=>{console.error(error);process.exitCode=1})
