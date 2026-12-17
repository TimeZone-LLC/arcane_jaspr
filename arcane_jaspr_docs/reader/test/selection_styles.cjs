// node selection_styles.cjs [original-root] [reader-root] [--dark] [--original-only]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')

const args = process.argv.slice(2)
const [original = 'http://127.0.0.1:19848/arcane_jaspr/', reader = 'http://127.0.0.1:19848/reader/'] =
  args.filter(arg => !arg.startsWith('--')).map(url => url.replace(/\/?$/, '/'))
const colorScheme = args.includes('--dark') ? 'dark' : 'light'
const themes = {
  ascii:'Ascii', minimalism:'Minimalism', win95:'Windows 95', neon:'Neon',
  shadcn:'Shadcn', neucomic:'NeuComic', neubrutalism:'NeuBrutalism'
}
const cases = [
  {name:'Compact control', checked:false},
  {name:'Enable notifications', checked:true},
  {name:'Include detailed activity in the weekly report', checked:true},
  {name:'Unavailable option', checked:false, disabled:true},
  {name:'Required option', checked:true, disabled:true}
]

async function open(browser, url) {
  const page = await browser.newPage({viewport:{width:1440,height:920}, colorScheme})
  page.setDefaultTimeout(8000)
  const response = await page.goto(url, {waitUntil:'networkidle'})
  assert.ok(response.ok(), 'Cannot open '+url)
  await page.addStyleTag({content:
    '*,*::before,*::after{transition:none!important;animation:none!important;scroll-behavior:auto!important}'})
  return page
}

async function select(page, id, source) {
  if (source) {
    const active = page.locator('.kb-style-slot-active')
    await active.locator('[data-kb-stylesheet-select]').first().selectOption(id)
    await page.evaluate(mode => {
      if (!document.documentElement.classList.contains(mode)) {
        document.querySelector('.kb-style-slot-active [data-kb-theme-toggle]').click()
      }
    }, colorScheme)
    await page.waitForFunction(({id,colorScheme}) => {
      const root = document.getElementById('arcane-root')
      return root.dataset.arcaneTheme === id && root.classList.contains(colorScheme) &&
        ['arcane-theme-vars-', 'arcane-component-styles-'].every(prefix => {
          const sheet = document.getElementById(prefix+id+'-'+root.dataset.arcanePalette)
          return sheet?.media === 'all' && !!sheet.sheet
        })
    }, {id,colorScheme})
  } else {
    const dark = colorScheme === 'dark'
    const button = name => page.getByRole('button', {name,exact:true})
    const toggle = button(dark ? 'Dark mode' : 'Light mode')
    if (await toggle.isVisible()) await toggle.click()
    await button(dark ? 'Light mode' : 'Dark mode').waitFor()
    await button('Reader theme').click()
    const menu = page.getByRole('region', {name:'Stylesheets'})
    await menu.getByRole('button', {name:themes[id],exact:true}).click()
    await menu.waitFor({state:'hidden'})
  }
  await page.mouse.move(0,0)
  await page.evaluate(async () => {
    await new Promise(resolve => requestAnimationFrame(resolve))
    await document.fonts.ready
  })
}

function measure(el) {
  for (const animation of el.getAnimations()) {
    if (animation instanceof CSSTransition) animation.finish()
  }
  const {width,height} = el.getBoundingClientRect()
  const s = getComputedStyle(el)
  // CSS color-mix and explicit colors can serialize differently in Chromium.
  const ctx = new OffscreenCanvas(1,1).getContext('2d', {willReadFrequently:true})
  function rgba(color) {
    ctx.clearRect(0,0,1,1)
    ctx.fillStyle = color
    ctx.fillRect(0,0,1,1)
    return [...ctx.getImageData(0,0,1,1).data]
  }
  const edge = parseFloat(s.borderTopWidth)
  return {
    width,height,edge,radius:s.borderRadius,shadow:s.boxShadow,
    fill:rgba(s.backgroundColor), border:edge ? rgba(s.borderTopColor) : null
  }
}

async function probe(page, id, source) {
  await select(page,id,source)
  const scope = source ? page.locator('.kb-style-slot-active') : page.getByRole('region',{name:'Article'})
  const boxes = scope.getByRole('checkbox')
  assert.equal(await boxes.count(), cases.length, id+' checkbox count')
  const values = []
  for (const {name,checked,disabled = false} of cases) {
    const box = scope.getByRole('checkbox', {name,exact:true})
    const label = id+' '+name
    assert.equal(await box.count(),1,label+' accessible name')
    assert.equal(await box.isChecked(),checked,label+' initial value')
    assert.equal(await box.isDisabled(),disabled,label+' disabled state')
    const metrics = await box.evaluate(measure)
    assert.ok(metrics.width > 0 && metrics.height > 0,label+' empty indicator')
    values.push(metrics)
  }
  if (!source) {
    const compact = scope.getByRole('checkbox',{name:cases[0].name,exact:true})
    await compact.press('Space')
    await scope.getByRole('checkbox',{name:cases[0].name,checked:true}).waitFor()
    await compact.click()
    await scope.getByRole('checkbox',{name:cases[0].name,checked:false}).waitFor()
  }
  return values
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    const reference = await open(browser,original+'docs/components/checkbox/')
    const preview = args.includes('--original-only') ? null :
      await open(browser,reader+'#/jaspr/docs/components/checkbox')
    const failures = []
    for (const id of Object.keys(themes)) {
      const expected = await probe(reference,id,true)
      if (preview) {
        const actual = await probe(preview,id,false)
        for (const [i,box] of expected.entries()) {
          for (const [key,value] of Object.entries(box)) {
            const found = actual[i][key]
            const ok = key === 'width' || key === 'height' ? Math.abs(value-found) <= 1 :
              Array.isArray(value) ? value.every((v,j) => Math.abs(v-found?.[j]) <= 1) : value === found
            if (!ok) failures.push(id+' '+cases[i].name+' '+key+' expected '+value+', got '+found)
          }
        }
      }
      console.log(id+' '+colorScheme+' sampled '+cases.length+' checkboxes')
    }
    assert.equal(failures.length,0,failures.join('\n'))
  } finally {
    await browser.close()
  }
}

main().catch(error => {
  console.error(error)
  process.exitCode = 1
})
