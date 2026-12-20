const assert = require('node:assert/strict')
const args = process.argv.slice(2)
const [original = 'http://127.0.0.1:19848/arcane_jaspr/', reader = 'http://127.0.0.1:19848/reader/'] =
  args.filter(arg => !arg.startsWith('--')).map(url => url.replace(/\/?$/, '/'))
const colorScheme = args.includes('--dark') ? 'dark' : 'light'
const themes = {
  ascii:'Ascii', minimalism:'Minimalism', win95:'Windows 95', neon:'Neon',
  shadcn:'Shadcn', neucomic:'NeuComic', neubrutalism:'NeuBrutalism'
}
async function open(browser, url, {animate = false} = {}) {
  const page = await browser.newPage({viewport:{width:1440,height:920}, colorScheme})
  page.setDefaultTimeout(30000)
  const response = await page.goto(url, {waitUntil:'networkidle'})
  assert.ok(response.ok(), 'Cannot open '+url)
  await page.addStyleTag({content:
    '*,*::before,*::after{transition:none!important;scroll-behavior:auto!important;'+
      (animate ? '' : 'animation:none!important;')+'}'})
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
          // The outer sheet may be present while a palette or control
          // stylesheet it imports is still downloading.
          if (sheet?.media !== 'all' || !sheet.sheet) return false
          try {
            return [...sheet.sheet.cssRules].every(rule=>!(rule instanceof CSSImportRule) || rule.styleSheet)
          } catch (error) {
            // Chromium can expose the link while replacing its sheet. Wait
            // for the same-origin rules to be readable on the next frame.
            if (error.name === 'SecurityError' && new URL(sheet.href).origin === location.origin) return false
            throw error
          }
        })
    }, {id,colorScheme})
  } else {
    const dark = colorScheme === 'dark'
    const button = name => page.getByRole('button', {name,exact:true})
    const toggle = button(dark ? 'Dark mode' : 'Light mode')
    if (await toggle.isVisible()) await toggle.click()
    await button(dark ? 'Light mode' : 'Dark mode').waitFor()
    await button('Reader theme').click()
    const menu = page.getByRole('menu', {name:'Stylesheets'})
    await menu.getByRole('menuitemradio', {name:themes[id],exact:true}).click()
    await menu.waitFor({state:'hidden'})
  }
  await page.mouse.move(0,0)
  await page.evaluate(async () => {
    await new Promise(resolve => requestAnimationFrame(resolve))
    await document.fonts.ready
  })
}

// Responsive shells can replace links and listings during the resize.
// Wait for layout before resolving a locator so it cannot retain the old node.
async function resize(page,width,height) {
  await page.setViewportSize({width,height})
  await page.evaluate(async () => {
    const paint = () => new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)))
    await paint()
    await document.fonts.ready
    await paint()
  })
}

// Read the same options users see. The original sites still use native
// fields, while the reader mounts a themed listbox only when opened.
async function pickerLabels(field) {
  await field.click()
  const popup = field.page().getByRole('listbox')
  await popup.waitFor()
  const labels = await popup.getByRole('option').evaluateAll(rows=>
    rows.map(row=>row.getAttribute('aria-label')))
  await field.page().keyboard.press('Escape')
  await popup.waitFor({state:'hidden'})
  return labels
}

async function chooseOption(field,name) {
  await field.click()
  const popup = field.page().getByRole('listbox')
  await popup.getByRole('option',{name,exact:true}).click()
  await popup.waitFor({state:'hidden'})
}

async function registry(page) {
  return page.evaluate(() => {
    for (const script of document.scripts) {
      const match = script.textContent.match(/function getStylesheetOptions\(\)\s*{\s*return (\[.*?\]);/s)
      if (match) return JSON.parse(match[1])
    }
    throw Error('Missing stylesheet registry')
  })
}

module.exports = {registry, resize, original, reader, colorScheme, themes, open, select, chooseOption, pickerLabels}
