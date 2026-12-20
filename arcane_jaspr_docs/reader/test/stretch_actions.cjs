// node stretch_actions.cjs [original-root] [reader-root] [--dark] [--hidden-scrollbars]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,resize,original,reader,themes,colorScheme} = require('./style_pages.cjs')

function measure(sample) {
  const rect = el => {
    const {x,y,width,height} = el.getBoundingClientRect()
    return {x,y:y+scrollY,width,height}
  }
  return {
    panel:rect(sample),
    overflow:document.documentElement.scrollWidth-document.documentElement.clientWidth,
    actions:[...sample.querySelectorAll('button')].map(button=>{
      const range = document.createRange()
      range.selectNodeContents(button)
      return {label:button.textContent.trim(),box:rect(button),text:rect(range)}
    })
  }
}

function compare(source,app,name,compactWin95) {
  const near = (a,b,key) => assert.ok(Math.abs(a-b)<1,name+' '+key+' '+a+' vs '+b)
  const geometry = (a,b,key) => {
    for (const prop of ['x','y','width','height']) near(a[prop],b[prop],key+' '+prop)
  }
  assert.ok(app.overflow<=1,name+' page overflow')
  // The old Win95 sidebar stays open on phones and pushes the demo off screen.
  if (!compactWin95) geometry(app.panel,source.panel,'panel')
  assert.ok(source.actions.length,name+' missing actions')
  assert.equal(app.actions.length,source.actions.length,name+' count')
  app.actions.forEach(({label,box,text},i)=>{
    const expected = source.actions[i]
    assert.equal(label,expected.label,name+' label')
    if (!compactWin95) geometry(box,expected.box,label)
    near(box.x,app.panel.x+25,'left inset')
    near(box.width,app.panel.width-50,'action width')
    assert.ok(text.x>=box.x-1 && text.x+text.width<=box.x+box.width+1 &&
      text.y>=box.y-1 && text.y+text.height<=box.y+box.height+1,name+' clipped '+label)
  })
}

async function check(browser,id) {
  const path = 'docs/styles/'+id
  const pages = await Promise.all([open(browser,original+path+'/'),open(browser,reader+'#/jaspr/'+path)])
  try {
    const samples = [pages[0].locator('.kb-style-slot-active .arcane-demo-preview-scope .arcane-box > *').first(),
      pages[1].locator('[aria-label=Article] .arcane-ui section').first()]
    for (const theme of Object.keys(themes)) {
      await Promise.all(pages.map(async (page,i)=>{
        await resize(page,1440,900)
        await select(page,theme,i===0)
      }))
      for (const width of [912,390,375,320]) {
        const name = [id,theme,width,colorScheme].join(' ')
        await Promise.all(pages.map(page=>resize(page,width,900)))
        const [source,app] = await Promise.all(samples.map(sample=>sample.evaluate(measure)))
        const compactWin95 = theme==='win95' && width<900
        compare(source,app,name,compactWin95)
        if (id==='effects' && width===320) {
          for (const next of ['Increase elevation','Reduce elevation']) {
            await Promise.all(samples.map(sample=>sample.locator('button').first().press('Enter')))
            const [before,after] = await Promise.all(samples.map(sample=>sample.evaluate(measure)))
            assert.equal(after.actions[0].label,next,name+' toggle')
            compare(before,after,name,compactWin95)
          }
        }
      }
    }
  } finally {
    await Promise.all(pages.map(page=>page.close()))
  }
}

async function main() {
  const browser = await chromium.launch({
    executablePath:process.env.CHROME_EXECUTABLE,
    ignoreDefaultArgs:process.argv.includes('--hidden-scrollbars') ? [] : ['--hide-scrollbars'],
  })
  try {
    for (const id of ['effects','spacing']) await check(browser,id)
    console.log('Spacing and effects action layouts matched',colorScheme)
  } finally {
    await browser.close()
  }
}

main().catch(error=>{console.error(error);process.exitCode=1})
