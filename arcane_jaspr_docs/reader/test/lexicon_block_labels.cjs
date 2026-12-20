// node lexicon_block_labels.cjs [original-root] [reader-root] [--dark] [--scrollbars]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,original,reader,colorScheme,select,resize} = require('./style_pages.cjs')

function measure(source) {
  const root = document.querySelector(source ? '.kb-style-slot-active .prose' : '[aria-label=Article]')
  const walker = document.createTreeWalker(root,NodeFilter.SHOW_TEXT)
  const labels = {}
  while (walker.nextNode()) {
    const n = walker.currentNode
    const key = n.data.trim().toLowerCase()
    if (!['preview','commands','content','index.md','guide/basics/installation.md','#3b82f6'].includes(key)) continue
    if (n.parentElement.closest('pre,code,.reader-listing-frame')) continue
    const range = document.createRange()
    range.selectNodeContents(n)
    const {x,width,height} = range.getBoundingClientRect()
    const s = getComputedStyle(n.parentElement)
    labels[key] = {x,width,height,spacing:s.letterSpacing,line:s.lineHeight}
  }
  const bar = root.querySelector(source ? '.tab-bar' : '[role=tablist]')
  const origin = bar.getBoundingClientRect()
  const boxes = [bar,...bar.children,bar.nextElementSibling].map(el=>{
    const {x,y,width,height} = el.getBoundingClientRect()
    const s = getComputedStyle(el)
    // A borderless ASCII tab has no painted edge, regardless of currentColor.
    const edge = s.borderBottomStyle==='none' ? null : s.borderBottom
    return [x-origin.x,y-origin.y,width,height,...(el.tagName==='BUTTON' ?
      [s.fontSize,s.fontWeight,s.lineHeight,s.color,s.backgroundColor,edge] : [])]
  })
  return {labels,boxes}
}

async function run() {
  const browser = await chromium.launch({
    ignoreDefaultArgs:process.argv.includes('--scrollbars') ? ['--hide-scrollbars'] : []
  })
  const failures = []
  try {
    const route = 'features/rich-markdown'
    const pages = await Promise.all([
      open(browser,new URL('/arcane_lexicon/'+route+'/',original).href),
      open(browser,reader+'#/lexicon/'+route),
    ])
    for (const theme of ['ascii','minimalism','neon','shadcn','neubrutalism']) {
      await Promise.all(pages.map(async (p,i)=>{
        await resize(p,1440,900)
        await select(p,theme,i===0)
      }))
      for (const width of [1440,375,320]) {
        const [before,after] = await Promise.all(pages.map(async (p,i)=>{
          await resize(p,width,900)
          return p.evaluate(measure,i===0)
        }))
        function check(label,expected,actual) {
          const ok = typeof expected==='number' ? Math.abs(expected-actual)<=1 : expected===actual
          if (!ok) failures.push([theme,colorScheme,width,label,expected,actual].join(' '))
        }
        for (const key of ['preview','commands','content','index.md','guide/basics/installation.md','#3b82f6']) {
          const a = before.labels[key], b = after.labels[key]
          for (const property of ['width','height','spacing','line']) {
            check(key+' '+property,a[property],b[property])
          }
        }
        const indent = ({labels})=>labels['index.md'].x-labels.content.x
        check('file indent',indent(before),indent(after))
        assert.equal(after.boxes.length,4)
        before.boxes.forEach((row,i)=>row.forEach((value,j)=>
          check('tabs '+i+' '+j,value,after.boxes[i][j])))
      }
      const tabs = pages[1].getByRole('tablist')
      const panel = pages[1].getByRole('tabpanel')
      await tabs.getByRole('tab',{name:'Second',exact:true}).click()
      await panel.getByText('Second tab content',{exact:true}).waitFor()
      await pages[1].keyboard.press('ArrowLeft')
      await panel.getByText('First tab content',{exact:true}).waitFor()
    }
    assert.equal(failures.length,0,failures.join('\n'))
    console.log('Lexicon code and frame labels, tree indentation, color values and document tabs matched in',colorScheme)
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
