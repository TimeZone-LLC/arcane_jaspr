// node lexicon_endings.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {open,select,resize,original,reader,colorScheme} = require('./style_pages.cjs')

function measure({source,print}) {
  const root = document.querySelector(source ? '.kb-style-slot-active' : '[aria-label=Article]')
  const find = (text,scope=root)=>[...scope.querySelectorAll('*')].findLast(e=>
    !e.closest('pre,code,.reader-listing-frame') && e.textContent.trim().toLowerCase()===text)
  const edit = root.querySelector(source ? '.kb-edit-link a' : 'a[aria-label="Edit this page"]')
  const pager = root.querySelector('nav[aria-label="Previous and next page"]')
  const footer = source ? root.querySelector('.kb-footer-link') :
    document.querySelector('nav[aria-label=Footer] a')
  const top = edit.getBoundingClientRect().top
  const ctx = document.createElement('canvas').getContext('2d',{willReadFrequently:true})
  const rgb = value=>{
    ctx.clearRect(0,0,1,1)
    ctx.fillStyle = value
    ctx.fillRect(0,0,1,1)
    return [...ctx.getImageData(0,0,1,1).data]
  }
  const ink = e=>rgb(getComputedStyle(e).color)
  const y = e=>e.getBoundingClientRect().top-top
  const frame = e=>{
    while(e && !parseFloat(getComputedStyle(e).borderTopWidth)) e=e.parentElement
    if (!e) return null
    const s = getComputedStyle(e)
    const {x,width,height}=e.getBoundingClientRect()
    return [x,width,height,s.borderTopWidth,s.borderTopColor,s.boxShadow,s.backgroundColor]
  }
  const banner = root.querySelector(source ? '.kb-banner' : 'a[aria-label="Read the Guide"]')
  const repo = root.querySelector(source ? '.kb-card[href*="github.com"]' : 'a[aria-label=GitHub]')
  const label = source ? root.querySelector('.kb-tags-footer-label') : find('tags')
  const title = find('commands')
  const result = {
    edit:edit.textContent.trim()[0],
    footer:ink(source ? footer : footer.querySelector('span')),
    banner:getComputedStyle(source ? banner : find('read the guide',banner)).textDecorationLine,
    repository:repo.querySelector('[aria-hidden=true]').textContent,
    field:ink(find('query')),
    tagTop:y(label),finalTag:y(find('showcase')),pagination:y(pager),
  }
  if(print) {
    result.tags = frame(label)
    result.nav = frame(source ? pager : pager.firstElementChild)
    result.group = frame(title)
    result.strip = getComputedStyle(title.parentElement).backgroundColor
    result.underline = getComputedStyle(source ? edit : find('edit this page',edit)).textDecorationLine
    result.footerLine = getComputedStyle(source ? footer : footer.querySelector('span')).textDecorationLine
  }
  return result
}

async function run(){
  const engine=process.argv.includes('--webkit') ? webkit : chromium
  const browser=await engine.launch()
  const failures=[]
  try {
    const path='features/rich-markdown'
    const pages=await Promise.all([open(browser,new URL('/arcane_lexicon/'+path+'/',original).href),
      open(browser,reader+'#/lexicon/'+path)])
    for(const theme of ['ascii','minimalism','neon','shadcn','neubrutalism']){
      await Promise.all(pages.map(async(p,i)=>{
        await resize(p,1440,900)
        await select(p,theme,i===0)
      }))
      for(const width of [320,375,1440]){
        const [expected,actual]=await Promise.all(pages.map(async(p,i)=>{
          await resize(p,width,900)
          return p.evaluate(measure,{source:i===0,print:theme==='neubrutalism'})
        }))
        function compare(a,b,path){
          if(Array.isArray(a) && Array.isArray(b)) return a.forEach((value,i)=>compare(value,b[i],path+'.'+i))
          if(typeof a==='number' ? !(Math.abs(a-b)<=1) : a!==b)
            failures.push([theme,width,path,'expected',a,'got',b].join(' '))
        }
        for(const [key,value] of Object.entries(expected))compare(value,actual[key],key)
      }
    }
    assert.deepEqual(failures,[])
    console.log(engine.name(),colorScheme,'Lexicon article links, field accents, tags, code groups and pagination matched')
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
