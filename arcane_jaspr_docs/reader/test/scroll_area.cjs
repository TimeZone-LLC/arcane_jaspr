// node scroll_area.cjs [original-root] [reader-root] [--dark]
const assert=require('node:assert/strict')
const {chromium}=require('playwright')
const {original,reader,open,resize,select,themes,colorScheme}=require('./style_pages.cjs')

async function measure(root) {
  const scroller=await root.evaluateHandle(el=>[...el.querySelectorAll('*')].find(node=>
    node.scrollHeight>node.clientHeight && ['auto','scroll'].includes(getComputedStyle(node).overflowY)))
  try {
    const metrics=()=>scroller.evaluate(el=>{
      const rect=el.getBoundingClientRect()
      const style=getComputedStyle(el)
      return {width:rect.width,height:rect.height,inside:el.clientWidth,
        bar:style.scrollbarWidth,color:style.scrollbarColor}
    })
    const rest=await metrics()
    await scroller.asElement().hover()
    const hover=await metrics()
    const scrollable=await scroller.evaluate(el=>{
      el.scrollTop=el.scrollHeight
      const moved=el.scrollTop>0
      el.scrollTop=0
      return moved
    })
    assert.ok(scrollable)
    return {rest,hover}
  } finally {
    await scroller.dispose()
  }
}

async function run() {
  const browser=await chromium.launch({ignoreDefaultArgs:['--hide-scrollbars']})
  try {
    const path='docs/components/scroll-area'
    const pages=await Promise.all([open(browser,original+path+'/'),open(browser,reader+'#/jaspr/'+path)])
    for(const theme of Object.keys(themes)) {
      const [source,app]=await Promise.all(pages.map(async(page,i)=>{
        await select(page,theme,!i)
        await resize(page,1440,900)
        return measure(page.locator(i?'[aria-label=Article] .arcane-ui':
          '.kb-style-slot-active .arcane-demo-preview-scope').first())
      }))
      for(const state of ['rest','hover']) {
        const expected=source[state],actual=app[state]
        const label=[theme,state,colorScheme].join(' ')
        assert.equal(actual.bar,expected.bar,label)
        assert.equal(actual.inside,expected.inside,label)
        assert.ok(Math.abs(actual.width-expected.width)<1,label)
        assert.equal(actual.height,expected.height,label)
        if(actual.bar!=='none') assert.equal(actual.color,expected.color,label)
      }
    }
    console.log(colorScheme,'Scroll areas match all seven themes with desktop scrollbars enabled.')
  } finally { await browser.close() }
}
run().catch(error=>{console.error(error);process.exitCode=1})
