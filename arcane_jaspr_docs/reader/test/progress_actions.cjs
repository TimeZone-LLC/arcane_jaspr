// node progress_actions.cjs [original-root] [reader-root] [--dark] [--hidden-scrollbars]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, colorScheme} = require('./style_pages.cjs')

function measure(button) {
  const sample = button.parentElement
  const range = document.createRange()
  range.selectNodeContents(button)
  const rect = element => {
    const {x,y,width,height} = element.getBoundingClientRect()
    return {x,y:y+scrollY,width,height}
  }
  const indicators = [...sample.querySelectorAll('[role=progressbar]')]
  return {
    sample:rect(sample),
    action:rect(button),
    text:rect(range),
    indicators:indicators.map(rect),
    value:indicators[0].getAttribute('aria-valuenow'),
    label:button.textContent.trim(),
    overflow:document.documentElement.scrollWidth-document.documentElement.clientWidth,
  }
}

function compare(expected,actual,label) {
  const near = (a,b,key) => assert.ok(Math.abs(a-b)<1,label+' '+key+' '+a+' vs '+b)
  const geometry = (a,b,key) => {
    for (const prop of ['x','y','width','height']) near(a[prop],b[prop],key+' '+prop)
  }
  assert.equal(actual.value,expected.value,label+' progress')
  assert.equal(actual.label,expected.label,label+' label')
  assert.ok(actual.overflow<=1,label+' page overflow')
  geometry(actual.sample,expected.sample,'sample')
  geometry(actual.text,expected.text,'label')
  // The original printed circular meter has no progressbar role.
  if (label.startsWith('ascii ')) {
    assert.equal(actual.indicators.length,2,label+' indicator count')
    actual.indicators.forEach((rect,i)=>geometry(rect,expected.indicators[i],'indicator '+i))
  }
  near(actual.action.y,expected.action.y,'button top')
  near(actual.action.height,expected.action.height,'button height')
  // The original printed labels can cross the border. Keep the label in
  // place and allow the centered action to extend into the preview inset.
  const extra = actual.action.width-expected.action.width
  assert.ok(extra>=-1 && extra<=40.1,label+' unexpected action width')
  near(actual.action.x+extra/2,expected.action.x,'action alignment')
  assert.ok(actual.text.x>=actual.action.x &&
    actual.text.x+actual.text.width<=actual.action.x+actual.action.width,label+' clipped label')
}

async function main() {
  const hidden = process.argv.includes('--hidden-scrollbars')
  const browser = await chromium.launch({
    executablePath:process.env.CHROME_EXECUTABLE,
    ignoreDefaultArgs:hidden ? [] : ['--hide-scrollbars'],
  })
  try {
    const path = 'docs/components/progress'
    const pages = await Promise.all([open(browser,original+path+'/'),open(browser,reader+'#/jaspr/'+path)])
    const buttons = pages.map((page,i)=>page.locator(i ? '[aria-label=Article] .arcane-ui' :
      '.kb-style-slot-active .arcane-demo-preview-scope').first().locator('button').first())
    for (const theme of ['ascii','neubrutalism','neucomic']) {
      await Promise.all(pages.map(async (page,i)=>{
        await resize(page,1440,900)
        await select(page,theme,i===0)
      }))
      for (const width of [912,501,500,390,375,320]) {
        const label = [theme,width,colorScheme].join(' ')
        await Promise.all(pages.map(page=>resize(page,width,900)))
        for (let step=0; step<(width===320 ? 7 : 1); step++) {
          const [expected,actual] = await Promise.all(buttons.map(button=>button.evaluate(measure)))
          compare(expected,actual,label)
          if (width!==320) break
          assert.equal(actual.value,['40','60','80','100','0','20','40'][step],label+' progress transition')
          if (step===3) assert.match(actual.label,/restart/i,label)
          if (step<6) {
            await Promise.all(buttons.map(async button=>{
              await button.click()
              await button.page().mouse.move(0,0)
            }))
          }
        }
      }
    }
    console.log('Progress actions and indicators matched',colorScheme,hidden?'hidden':'visible','scrollbars')
  } finally {
    await browser.close()
  }
}

main().catch(error=>{console.error(error);process.exitCode=1})
