// Compare the navigation rail with system scrollbars enabled in Chromium.
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,original,reader,themes,colorScheme} = require('./style_pages.cjs')

function measure(e) {
  const s = getComputedStyle(e)
  const part = name=>getComputedStyle(e,'::-webkit-scrollbar'+name)
  const thumb = part('-thumb')
  const button = part('-button')
  const track = part('-track')
  const gutter = e.offsetWidth-e.clientWidth-parseFloat(s.borderLeftWidth)-parseFloat(s.borderRightWidth)
  return {
    gutter, width:s.scrollbarWidth, colors:s.scrollbarColor, bar:part('').width,
    thumb:[thumb.backgroundColor,thumb.borderRadius,thumb.boxShadow,thumb.borderWidth,thumb.backgroundClip],
    track:[track.backgroundColor,track.backgroundImage.includes('linear-gradient')],
    buttons:[button.width,button.display,button.backgroundColor,button.boxShadow],
  }
}

async function check(browser,slug) {
  const pages = await Promise.all([
    open(browser,new URL('/arcane_'+slug+'/',original).href),
    open(browser,reader+'#/'+slug),
  ])
  try {
    const rails = [pages[0].locator('.kb-style-slot-active .kb-sidebar'),
      pages[1].getByRole('region',{name:'Documentation navigation'})]
    for(const theme of Object.keys(themes)){
      if(slug.startsWith('lexicon/') && ['win95','neucomic'].includes(theme)) continue
      await Promise.all(pages.map(async(p,i)=>{
        await select(p,theme,i===0)
        await p.mouse.move(900,400)
      }))
      for(const state of ['idle','hover']){
        if(state==='hover') await Promise.all(rails.map(rail=>rail.hover()))
        const [expected,actual] = await Promise.all(rails.map(rail=>rail.evaluate(measure)))
        assert.ok(expected.gutter>0,theme+' reference scrollbar hidden')
        assert.deepEqual(actual,expected,slug+' '+theme+' '+state)
      }
      const scroll = await rails[1].evaluate(e=>{
        e.scrollTop=80
        const y=e.scrollTop
        e.scrollTop=0
        return y
      })
      assert.equal(scroll,80,theme+' sidebar scrolling')
    }
    console.log(slug,colorScheme,'sidebar scrollbar styling and scrolling matched')
  } finally {
    await Promise.all(pages.map(p=>p.close()))
  }
}

async function run(){
  const browser=await chromium.launch({ignoreDefaultArgs:['--hide-scrollbars']})
  try {
    await check(browser,'jaspr/docs/components/button')
    await check(browser,'lexicon/features/rich-markdown')
  } finally {await browser.close()}
}
run().catch(error=>{console.error(error);process.exitCode=1})
