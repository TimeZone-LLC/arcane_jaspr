// Compare Lexicon's reference tables in the reader and original theme sheets.
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {open,select,resize,original,reader,colorScheme} = require('./style_pages.cjs')

function measure(source) {
  const root = document.querySelector(source ? '.kb-style-slot-active' : '[aria-label=Article]')
  const tables = root.querySelectorAll('table')
  const table = tables[0]
  const th = table.querySelector('th')
  const td = table.querySelector('td:nth-child(2)')
  const ink = cell=>getComputedStyle(cell.querySelector('span') ?? cell).color
  // Compare the rendered colors, including translucent CSS color-mix rules.
  const ctx = document.createElement('canvas').getContext('2d',{willReadFrequently:true})
  function rgb(color) {
    ctx.fillStyle = '#000'
    ctx.fillRect(0,0,1,1)
    ctx.fillStyle = '#fff'
    ctx.fillRect(1,0,1,1)
    ctx.fillStyle = color
    ctx.fillRect(0,0,2,1)
    return [...ctx.getImageData(0,0,2,1).data]
  }
  function rule(cell) {
    const s = getComputedStyle(cell)
    return s.borderBottomWidth==='0px' ? [] : [parseFloat(s.borderBottomWidth),...rgb(s.borderBottomColor)]
  }
  return {
    count:[tables.length],
    table:rgb(getComputedStyle(table).backgroundColor),
    heading:rgb(getComputedStyle(th).backgroundColor),
    headingInk:rgb(ink(th)),
    headingWeight:[Number(getComputedStyle(th.querySelector('span') ?? th).fontWeight)],
    bodyInk:rgb(ink(td)),
    headingRule:rule(th),
    bodyRule:rule(td),
  }
}

async function run(){
  const engine=process.argv.includes('--webkit') ? webkit : chromium
  const browser=await engine.launch()
  try {
    const pages=await Promise.all([open(browser,new URL('/arcane_lexicon/reference/icons/',original).href),
      open(browser,reader+'#/lexicon/reference/icons')])
    for(const theme of ['minimalism','shadcn','ascii','neon','neubrutalism']){
      await Promise.all(pages.map(async(p,i)=>{
        await resize(p,1440,900)
        await select(p,theme,i===0)
      }))
      for(const width of [320,1440]){
        const [expected,actual]=await Promise.all(pages.map(async(p,i)=>{
          await resize(p,width,900)
          return p.evaluate(measure,i===0)
        }))
        for(const [key,values] of Object.entries(expected)){
          const got=actual[key]
          const where=theme+' '+width+' '+key
          assert.equal(got.length,values.length,where)
          const tolerance=key==='count' ? 0 : 1
          assert.ok(values.every((v,i)=>Math.abs(v-got[i])<=tolerance),where+' '+values+' vs '+got)
        }
      }
    }
    console.log(engine.name(),colorScheme,'Lexicon reference table fills, text and borders matched')
  } finally {await browser.close()}
}
run().catch(error=>{console.error(error);process.exitCode=1})
