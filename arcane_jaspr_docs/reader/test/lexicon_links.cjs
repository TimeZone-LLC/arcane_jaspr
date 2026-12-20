// Compare wrapping and external-link marks in Lexicon's authored prose.
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {open,select,resize,original,reader,colorScheme} = require('./style_pages.cjs')

function measure(source) {
  const root = document.querySelector(source ? '.kb-style-slot-active' : '[aria-label=Article]')
  const edit = root.querySelector(source ? '.kb-edit-link a' : 'a[aria-label="Edit this page"]')
  const links = ['Typography','Lucide Icons','reference-style links'].map(label=>{
    const anchor = [...root.querySelectorAll('a')].find(a=>
      (source ? a.textContent.trim() : a.getAttribute('aria-label'))===label)
    const text = source ? anchor : [...anchor.querySelectorAll('span')].find(e=>e.textContent===label)
    const arrow = source ? getComputedStyle(anchor,'::after').content==='""' :
      !!anchor.querySelector('[aria-hidden=true]')
    const {width,height} = anchor.getBoundingClientRect()
    return [getComputedStyle(text).textDecorationLine,arrow,width,height]
  })
  return {links,top:edit.getBoundingClientRect().top}
}

async function run(){
  const engine=process.argv.includes('--webkit') ? webkit : chromium
  const browser=await engine.launch()
  try {
    const pages=await Promise.all([open(browser,new URL('/arcane_lexicon/features/links/',original).href),
      open(browser,reader+'#/lexicon/features/links')])
    for(const theme of ['ascii','minimalism','neon','shadcn','neubrutalism']){
      await Promise.all(pages.map(async(p,i)=>{
        await resize(p,1440,900)
        await select(p,theme,i===0)
      }))
      for(const width of [320,375,1440]){
        const [expected,actual]=await Promise.all(pages.map(async(p,i)=>{
          await resize(p,width,900)
          return p.evaluate(measure,i===0)
        }))
        const where=theme+' '+width
        assert.ok(Math.abs(expected.top-actual.top)<=1,where+' edit link '+expected.top+' vs '+actual.top)
        expected.links.forEach((link,i)=>link.forEach((value,j)=>{
          const got=actual.links[i][j]
          if(typeof value==='number')assert.ok(Math.abs(value-got)<=1,where+' '+value+' vs '+got)
          else assert.equal(got,value,where)
        }))
      }
    }
    console.log(engine.name(),colorScheme,'Lexicon link marks, wrapping and article height matched')
  } finally {await browser.close()}
}
run().catch(error=>{console.error(error);process.exitCode=1})
