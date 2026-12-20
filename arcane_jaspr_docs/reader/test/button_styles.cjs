// Serve both builds locally. The optional arguments are the original site
// root and the reader root (including any deployment path).
// node button_styles.cjs http://127.0.0.1:19848/arcane_jaspr/ http://127.0.0.1:19848/reader/
// Use --original-only to check reference probing, or --dark for dark mode.
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {resize} = require('./style_pages.cjs')

const args = process.argv.slice(2)
const [original = 'http://127.0.0.1:19848/arcane_jaspr/', reader = 'http://127.0.0.1:19848/reader/'] =
  args.filter(arg => !arg.startsWith('--'))
const originalOnly = args.includes('--original-only')
const touch = args.includes('--touch')
const colorScheme = args.includes('--dark') ? 'dark' : 'light'
const themes = {
  ascii:'Ascii', minimalism:'Minimalism', win95:'Windows 95', neon:'Neon',
  shadcn:'Shadcn', neucomic:'NeuComic', neubrutalism:'NeuBrutalism'
}
const labels = ['Clicked 0', 'Secondary', 'Outline']

async function open(browser, url) {
  // Separate contexts keep theme and palette preferences at their defaults.
  const page = await browser.newPage({viewport:{width:1440,height:920}, colorScheme, hasTouch:touch, isMobile:touch})
  page.setDefaultTimeout(12000)
  const response = await page.goto(url, {waitUntil:'networkidle'})
  assert.ok(response.ok(), 'Cannot open '+url)
  // Preserve the original motion preference, including press translations.
  // Only suppress intermediate frames while sampling the end states.
  await page.addStyleTag({content:
    '*,*::before,*::after{transition:none!important;animation:none!important;scroll-behavior:auto!important}'})
  return page
}

async function choose(page, id, source) {
  if (source) {
    await page.locator('.kb-style-slot-active [data-kb-stylesheet-select]').first().selectOption(id)
    // The source site's explicit default can override prefers-color-scheme.
    await page.evaluate(mode => {
      if (!document.documentElement.classList.contains(mode)) {
        document.querySelector('.kb-style-slot-active [data-kb-theme-toggle]').click()
      }
    }, colorScheme)
    await page.waitForFunction(({id,colorScheme}) => {
      const root = document.getElementById('arcane-root')
      return root.dataset.arcaneTheme === id && root.classList.contains(colorScheme) &&
        ['arcane-theme-vars-', 'arcane-component-styles-'].every(prefix => {
          const node = document.getElementById(prefix+id+'-'+root.dataset.arcanePalette)
          return node?.media === 'all' && node.sheet &&
            [...node.sheet.cssRules].every(rule => !(rule instanceof CSSImportRule) || rule.styleSheet)
        })
    }, {id,colorScheme})
  } else {
    // The button names the mode it switches to, so its opposite confirms the
    // requested appearance is active even when a saved preference was read.
    const dark = colorScheme === 'dark'
    const mode = name => page.getByRole('button', {name,exact:true})
    const toggle = mode(dark ? 'Dark mode' : 'Light mode')
    if (await toggle.isVisible()) await toggle.click()
    await mode(dark ? 'Light mode' : 'Dark mode').waitFor()
    const picker = page.getByRole('button', {name:'Reader theme',exact:true})
    await picker.click()
    const menu = page.getByRole('menu', {name:'Stylesheets'})
    await menu.getByRole('menuitemradio', {name:themes[id],exact:true}).click()
    await menu.waitFor({state:'hidden'})
    assert.ok((await picker.innerText()).includes(themes[id]), 'Reader did not select '+id)
  }
  await page.evaluate(async () => {
    await new Promise(resolve => requestAnimationFrame(resolve))
    await document.fonts.ready
  })
}

function measure(el) {
  // Several source themes set transition with a higher-specificity !important
  // rule. Complete those transitions before sampling their final colors.
  for (const animation of el.getAnimations()) {
    if (animation instanceof CSSTransition) animation.finish()
  }
  const s = getComputedStyle(el)
  const rect = el.getBoundingClientRect()
  // CSS color-mix may serialize as oklab(), color(srgb ...) or rgba().
  // Compare the rendered sRGB channels, including alpha, in the same browser.
  const ctx = new OffscreenCanvas(1,1).getContext('2d', {willReadFrequently:true})
  function rgba(color) {
    ctx.clearRect(0,0,1,1)
    ctx.fillStyle = color
    ctx.fillRect(0,0,1,1)
    return [...ctx.getImageData(0,0,1,1).data]
  }
  // The original uses transform:translate(), the reader uses the individual
  // translate property. Both contribute to the final displacement.
  const matrix = s.transform === 'none' ? new DOMMatrix() : new DOMMatrix(s.transform)
  const [x = 0, y = 0] = s.translate === 'none' ? [] : s.translate.split(' ').map(parseFloat)
  return {
    width:rect.width, height:rect.height, color:rgba(s.color), fill:rgba(s.backgroundColor),
    border:s.borderWidth, borderStyle:s.borderStyle,
    borderColor:parseFloat(s.borderWidth) ? rgba(s.borderTopColor) : null,
    radius:s.borderRadius, shadow:s.boxShadow, opacity:Number(s.opacity), filter:s.filter,
    translate:[x+matrix.e, y+matrix.f], scale:s.scale,
    linear:[matrix.a,matrix.b,matrix.c,matrix.d]
  }
}

async function probe(page, label, source) {
  const button = source
    ? page.locator('.kb-style-slot-active button').filter({hasText:label}).first()
    : page.getByRole('button', {name:label,exact:true})
  await page.mouse.move(1,1)
  await button.scrollIntoViewIfNeeded()
  const idle = await button.evaluate(measure)
  assert.ok(idle.width > 0 && idle.height > 0, 'Empty control '+label)
  await button.hover()
  const hover = await button.evaluate(measure)
  await page.mouse.down()
  assert.ok(await button.evaluate(el => el.matches(':active')), 'Press missed '+label)
  const press = await button.evaluate(measure)
  // Releasing outside cancels the action. No synthetic event or click should
  // change the counter or leave a pressed style behind.
  await page.mouse.move(1,1)
  await page.mouse.up()
  assert.ok(await button.evaluate(el => !el.matches(':active,:hover,[data-arcane-held]')), label+' stuck')
  const cancel = await button.evaluate(measure)
  assert.deepEqual(cancel,idle,label+' did not return to idle')
  return {idle,hover,press,cancel}
}

function compare(expected, actual, label, failures) {
  for (const [state, properties] of Object.entries(expected)) {
    for (const [key, value] of Object.entries(properties)) {
      const found = actual[state][key]
      // Layout can round to adjacent CSS pixels. Color conversion between
      // spaces can differ by a single 8-bit channel step.
      const matches = key === 'height' || key === 'width' ? Math.abs(value-found) <= 1 :
        ['color','fill','borderColor'].includes(key) && value && found
          ? value.every((v,i) => Math.abs(v-found[i]) <= 1)
          : JSON.stringify(value) === JSON.stringify(found)
      if (!matches) failures.push(label+' '+state+' '+key+': expected '+
        JSON.stringify(value)+', got '+JSON.stringify(found))
    }
  }
}

// A small mouse window does not exercise touch-only stylesheet rules.
async function touchSizes(page,source,width,height) {
  await resize(page,width,height)
  return page.evaluate(({source,labels})=>{
    const root = document.querySelector(source ? '.kb-style-slot-active' : '[aria-label=Article]')
    const controls = [...root.querySelectorAll('button')]
    return labels.map(label=>{
      const button = controls.find(el=>el.textContent.includes(label))
      const {width,height,left,right} = button.getBoundingClientRect()
      if (!width || !height || (!source && (left<0 || right>innerWidth+1))) {
        throw Error('Missing or clipped touch control '+label)
      }
      return {width,height}
    })
  },{source,labels})
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    const reference = await open(browser, original.replace(/\/?$/, '/')+'docs/components/button/')
    const preview = originalOnly ? null :
      await open(browser, reader.replace(/\/?$/, '/')+'#/jaspr/docs/components/button')
    const failures = []
    for (const id of Object.keys(themes)) {
      await choose(reference,id,true)
      if (preview) await choose(preview,id,false)
      if (touch) {
        for (const [width,height] of [[320,568],[375,812],[568,320],[844,390],[1024,768]]) {
          const expected = await touchSizes(reference,true,width,height)
          if (!preview) continue
          const actual = await touchSizes(preview,false,width,height)
          for (const [index,label] of labels.entries()) {
            compare({touch:expected[index]},{touch:actual[index]},id+' '+width+' '+label,failures)
          }
        }
        for (const page of [reference,preview]) if (page) await resize(page,1440,920)
        console.log(id+' '+colorScheme+' sampled '+labels.length+' buttons at five touch sizes')
        continue
      }
      for (const label of labels) {
        const expected = await probe(reference,label,true)
        if (preview) {
          const actual = await probe(preview,label,false)
          compare(expected,actual,id+' '+label,failures)
        }
      }
      console.log(id+' '+colorScheme+' sampled '+labels.length+' buttons in four states')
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
