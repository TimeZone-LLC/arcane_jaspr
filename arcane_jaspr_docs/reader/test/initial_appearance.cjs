// node initial_appearance.cjs [original-root] [reader-root] [--webkit]
const assert = require('node:assert/strict')
const {chromium, webkit} = require('playwright')
const {original, reader, resize} = require('./style_pages.cjs')

// Each page needs its own storage. Selecting a style or mode before measuring
// would mask an incorrect first visit, including on a direct article link.
async function fresh(browser, url, colorScheme) {
  const page = await browser.newPage({colorScheme, viewport:{width:1440,height:900}})
  const response = await page.goto(url, {waitUntil:'networkidle'})
  assert.ok(response.ok(), url)
  await resize(page,1440,900)
  assert.ok(await page.evaluate(scheme =>
    matchMedia('(prefers-color-scheme: '+scheme+')').matches, colorScheme))
  return page
}

function appearance(source) {
  const root = document.querySelector(source ? '.kb-style-slot-active' : '[aria-label=Article]')
  const heading = root.querySelector('h1')
  const selected = name => root.querySelector('[data-kb-'+name+'-select]')?.selectedOptions[0].label
  const picker = name => document.querySelector('[aria-label="'+name+'"]')?.innerText.split('\n')[0]
  const mode = document.querySelector('button[aria-label="Light mode"],button[aria-label="Dark mode"]')
  // Lexicon Neon has no palette picker. Its active navigation label shows
  // the green accent, even when the title is just white on black.
  const active = document.querySelector(source
    ? '.kb-style-slot-active .sidebar-link[aria-current=page]'
    : '[aria-label="Documentation navigation"] a[aria-current=page]')
  const label = [...active.querySelectorAll('span')].findLast(el => el.textContent.trim())
  let surface = heading
  while (surface && getComputedStyle(surface).backgroundColor === 'rgba(0, 0, 0, 0)') {
    surface = surface.parentElement
  }
  return {
    theme:source ? selected('stylesheet') : picker('Reader theme'),
    palette:source ? selected('palette') : picker('Palette'),
    toggle:source ? (document.documentElement.classList.contains('dark') ? 'Light mode' : 'Dark mode')
      : mode.getAttribute('aria-label'),
    ink:getComputedStyle(heading).color,
    accent:getComputedStyle(label).color,
    fill:surface && getComputedStyle(surface).backgroundColor,
  }
}

async function checkSaved(page, initial) {
  const button = name => page.getByRole('button',{name,exact:true})
  for (const [picker,title,label] of [
    ['Reader theme','Stylesheets','Shadcn'], ['Palette','Palettes','Rose'],
  ]) {
    await button(picker).click()
    const menu = page.getByRole('menu',{name:title,exact:true})
    await menu.getByRole('menuitemradio',{name:label,exact:true}).click()
    await menu.waitFor({state:'hidden'})
  }
  await button(initial.toggle).click()
  const toggle = initial.toggle === 'Light mode' ? 'Dark mode' : 'Light mode'
  await button(toggle).waitFor()
  await resize(page,1440,900)
  const saved = await page.evaluate(appearance,false)
  assert.deepEqual([saved.theme,saved.palette,saved.toggle],['Shadcn','Rose',toggle])
  await page.reload({waitUntil:'networkidle'})
  await resize(page,1440,900)
  assert.deepEqual(await page.evaluate(appearance,false),saved,'Saved choices after reload')
}

async function main() {
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const browser = await engine.launch()
  const failures = []
  try {
    for (const [site,route] of [['jaspr','docs'],['lexicon','guide/basics/installation']]) {
      for (const scheme of ['light','dark']) {
        const pages = await Promise.all([
          fresh(browser,new URL('/arcane_'+site+'/'+route+'/',original).href,scheme),
          fresh(browser,reader+'#/'+site+'/'+route,scheme),
        ])
        try {
          const [expected,actual] = await Promise.all(pages.map((page,i)=>page.evaluate(appearance,i===0)))
          if (Object.keys(expected).some(key => actual[key] !== expected[key])) {
            failures.push({site,scheme,expected,actual})
          }
          await checkSaved(pages[1],actual)
        } finally {
          await Promise.all(pages.map(page=>page.close()))
        }
      }
    }
    assert.deepEqual(failures,[],'Initial appearance ('+engine.name()+')')
    console.log(engine.name()+' matched both sites in light and dark profiles and restored saved choices.')
  } finally {
    await browser.close()
  }
}

main().catch(error=>{ console.error(error); process.exitCode = 1 })
