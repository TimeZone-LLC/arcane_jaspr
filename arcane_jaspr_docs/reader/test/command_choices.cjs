// node command_choices.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium, webkit} = require('playwright')
const {original, reader, themes, colorScheme, select, resize, open} = require('./style_pages.cjs')
const engine = process.argv.includes('--webkit') ? webkit : chromium

async function inspect(page, source, width) {
  await resize(page,width,920)
  const demo = page.locator(source ? '.kb-style-slot-active .arcane-demo-preview-scope' :
    '[aria-label=Article] .arcane-ui').first()
  await demo.getByText('Open command',{exact:true}).click()
  const rows = page.locator(source ? '[data-arcane-command-item]:visible' : 'dialog[open] [data-command-item]')
  await rows.first().waitFor({timeout:4500})
  await resize(page,width,920)
  const metrics = await rows.evaluateAll(items => items.map(row => {
    const label = row.querySelector('span')
    const font = getComputedStyle(label)
    const shortcut = row.lastElementChild
    const box = row.getBoundingClientRect()
    return {
      name:label.textContent, height:box.height,
      size:font.fontSize, weight:font.fontWeight, line:font.lineHeight,
      shortcut:shortcut===label ? null : shortcut.textContent,
      fits:box.left>=0 && box.right<=innerWidth+1 && row.scrollWidth<=row.clientWidth+1 &&
        (shortcut===label || label.getBoundingClientRect().right<=shortcut.getBoundingClientRect().left+1),
    }
  }))
  if (source) {
    await page.keyboard.press('Escape')
  } else {
    const dialog = page.locator('dialog[open]').filter({has:page.locator('[data-command-choices]')})
    const field = dialog.locator('input')
    await field.fill('missing command')
    await dialog.getByText('No results found.',{exact:true}).waitFor()
    await field.fill('settings')
    await rows.first().waitFor()
    assert.equal(await rows.count(),1)
    await field.press('ArrowDown')
    assert.ok(await rows.first().evaluate(row=>row===document.activeElement),'Search to first result')
    await page.keyboard.press('Enter')
    await dialog.waitFor({state:'hidden'})
  }
  return metrics
}

async function main() {
  const browser = await engine.launch()
  try {
    const route = 'docs/components/command'
    const pages = await Promise.all([open(browser,original+route+'/'),open(browser,reader+'#/jaspr/'+route)])
    const failures = []
    for (const theme of Object.keys(themes)) {
      await Promise.all(pages.map(async (page,index)=>{
        await resize(page,1440,920)
        await select(page,theme,index===0)
        page.setDefaultTimeout(5000)
      }))
      for (const width of [1440,375]) {
        const [reference,actual] = await Promise.all(pages.map((page,index)=>inspect(page,index===0,width)))
        const label = [theme,width,colorScheme].join(' ')
        assert.equal(reference.length,2,label)
        assert.equal(actual.length,reference.length,label)
        reference.forEach(({height,fits,...expected},i)=>{
          const {height:rowHeight,fits:visible,...got} = actual[i]
          if (!visible || Math.abs(rowHeight-height)>1 || JSON.stringify(got)!==JSON.stringify(expected)) {
            failures.push(label+' '+JSON.stringify([reference[i],actual[i]]))
          }
        })
      }
    }
    assert.equal(failures.length,0,failures.join('\n'))
    console.log(engine.name(),colorScheme,'command rows, shortcuts, filtering and keyboard activation passed in seven themes')
  } finally {
    await browser.close()
  }
}
main().catch(error=>{console.error(error);process.exitCode=1})
