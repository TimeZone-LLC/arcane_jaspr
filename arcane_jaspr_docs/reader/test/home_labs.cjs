// node home_labs.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,original,reader,colorScheme} = require('./style_pages.cjs')

async function checkLab(browser,theme) {
  const ascii = theme === 'ascii'
  const [source,page] = await Promise.all([
    open(browser,original+theme+'/'), open(browser,reader+'#/jaspr'),
  ])
  try {
    await Promise.all([select(source,theme,true),select(page,theme,false)])
    const lab = source.locator('.kb-style-slot-active #component-lab')
    const article = page.getByRole('region',{name:'Article'})
    const button = name=>article.getByRole('button',{name,exact:true})
    const picker = article.getByRole('combobox',{name:ascii?'Component':'Controls',exact:true})
    const reset = button(ascii?'Reset':'Reset example')
    const code = article.locator('code').filter({hasText:'int count = 0;'})
    const originalCode = await lab.locator('.arcane-demo-code code').textContent()
    // Keep the user's clipboard untouched while checking the copied snippet.
    await page.evaluate(()=>Object.defineProperty(navigator,'clipboard',{
      value:{writeText:async text=>{window.copiedSnippet=text}},
    }))

    for (const width of [1440,375,320]) {
      const size = {width,height:900}
      await Promise.all([source.setViewportSize(size),page.setViewportSize(size)])
      await button('Clicked 0').scrollIntoViewIfNeeded()
      await code.waitFor()
      assert.equal(await code.textContent(),originalCode)
      assert.equal(await article.getByRole('combobox',{name:'Preview theme'}).count(),0)
      const frame = lab.locator(ascii?'.ascii-preview':'.arcane-demo-preview-scope')
      const expected = await frame.boundingBox()
      const actual = await button('Clicked 0').evaluate((el,ascii)=>{
        const stage = ascii ? el.closest('[data-ascii-dotted]') : el.closest('section').parentElement
        const {width,height} = stage.getBoundingClientRect()
        return {width,height}
      },ascii)
      for (const key of ['width','height']) {
        assert.ok(Math.abs(actual[key]-expected[key])<=1,
          theme+' '+width+' stage '+key+' '+actual[key]+' vs '+expected[key])
      }
      if (ascii) {
        const sourcePicker = lab.locator('select').first()
        const options = el=>Array.from(el.options,o=>o.label)
        assert.deepEqual(await picker.evaluate(options),await sourcePicker.evaluate(options))
        const controlBox = async (select,reset) => {
          const [field,action] = await Promise.all([select.boundingBox(),reset.boundingBox()])
          return {field:field.width,action:action.width,gap:action.x-field.x-field.width,
            aligned:width<=720 ? action.y+action.height-field.y-field.height : action.y-field.y}
        }
        const before = await controlBox(sourcePicker,lab.getByRole('button',{name:'Reset',exact:true}))
        const now = await controlBox(picker,reset)
        for(const key of Object.keys(before)) {
          assert.ok(Math.abs(now[key]-before[key])<=1,
            'Ascii '+width+' '+key+' '+now[key]+' vs '+before[key])
        }
      } else {
        const summary = article.getByText('Browse all 83 examples',{exact:true})
        const sourceSummary = lab.locator('summary')
        await Promise.all([sourceSummary.click(),summary.click()])
        const index = async (root,selector) => {
          const titles = root.locator(selector)
          await titles.first().waitFor()
          return titles.evaluateAll(nodes=>{
            const start = nodes[0].getBoundingClientRect()
            return nodes.map(n=>{
              const r = n.getBoundingClientRect()
              return [n.textContent,r.x,Math.round(r.y-start.y),r.height]
            })
          })
        }
        const expectedTitles = await index(lab,'.minimalism-showcase-index h3')
        assert.equal(expectedTitles.length,8)
        assert.deepEqual((await index(article,'h3')).slice(0,8),expectedTitles)
        await Promise.all([sourceSummary.click(),summary.click()])
      }
      await button('Clicked 0').click()
      await button('Clicked 1').waitFor()
      if (ascii) {
        await button('Hide code').click()
        await code.waitFor({state:'hidden'})
        await button('View code').click()
        await code.waitFor()
        await button('Hide code').locator('..').getByRole('button',{name:'Copy code'}).click()
        await page.waitForFunction(()=>window.copiedSnippet!==undefined)
        assert.equal(await page.evaluate(()=>window.copiedSnippet),originalCode)
        await page.evaluate(()=>delete window.copiedSnippet)
        assert.ok(await button('Clicked 1').isVisible())
      }
      if (!ascii) {
        // Replaying the studies resets the active example without restarting
        // the orbit or changing the selected component.
        const orbit = await article.locator('.au-orbit').elementHandle()
        await button('Replay motion').click()
        await button('Clicked 0').waitFor()
        assert.ok(await orbit.evaluate(el => el.isConnected),'Replay replaced the hero orbit')
        await button('Clicked 0').click()
        await button('Clicked 1').waitFor()
      }
      await reset.click()
      await button('Clicked 0').waitFor()
      await picker.selectOption({label:ascii?'checkbox':'Checkbox'})
      await article.locator('code').filter({hasText:'ArcaneCheckbox('}).waitFor()
      await code.waitFor({state:'hidden'})
      const check = article.getByRole('checkbox',{name:/Enable notifications/})
      assert.equal(await check.isChecked(),true)
      await check.click()
      assert.equal(await check.isChecked(),false)
      await reset.click()
      assert.equal(await check.isChecked(),true)
      await picker.selectOption({label:ascii?'button':'Button'})
      await button('Clicked 0').waitFor()
      await code.waitFor()
      assert.equal(await page.evaluate(()=>document.documentElement.scrollWidth),width)
      console.log(theme,colorScheme,width,'lab stage, source, interaction and reset passed')
    }
  } finally {
    await Promise.all([source.close(),page.close()])
  }
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    for (const theme of ['ascii','minimalism']) await checkLab(browser,theme)
  } finally {
    await browser.close()
  }
}

main().catch(error=>{console.error(error);process.exitCode=1})
