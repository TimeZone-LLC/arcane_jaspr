// The selected control must still show its own keyboard focus indicator.
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, reader, select, colorScheme} = require('./style_pages.cjs')

async function run() {
  const browser = await chromium.launch({executablePath: process.env.CHROME_EXECUTABLE})
  try {
    for (const [id, theme] of [['calendar','win95'], ['sidebar','win95'], ['sidebar','neon']]) {
      const page = await open(browser, reader + '#/jaspr/docs/components/' + id)
      await select(page, theme, false)
      const selected = page.locator('[aria-label=Article] .arcane-ui section').first().locator(
        id === 'calendar' ? '[data-calendar][aria-pressed=true]' : '[data-sidebar-selected]'
      ).first()
      let target = selected
      if (id === 'sidebar') {
        // The docs sidebar sample has no callbacks. Keep its disabled
        // state intact and exercise keyboard focus on an enabled copy.
        assert.ok(await selected.isDisabled())
        await selected.evaluate(node => {
          const button = node.cloneNode(true)
          button.disabled = false
          button.dataset.focusExample = ''
          node.after(button)
        })
        target = page.locator('[data-focus-example]')
      }
      const outline = () => target.evaluate(node => {
        const style = getComputedStyle(node)
        return [style.outlineStyle, style.outlineWidth, style.outlineOffset]
      })
      const rest = await outline()
      assert.equal(rest[1], '1px')
      await target.focus()
      await page.keyboard.press('Tab')
      await page.keyboard.press('Shift+Tab')
      assert.ok(await target.evaluate(node => node.matches(':focus-visible')))
      const focused = await outline()
      assert.notDeepEqual(focused, rest)
      assert.ok(parseFloat(focused[1]) >= 2)
      await page.keyboard.press('Tab')
      assert.deepEqual(await outline(), rest)
      console.log(theme, id, colorScheme, rest, focused)
      await page.close()
    }
  } finally {
    await browser.close()
  }
}

run().catch(error => {
  console.error(error)
  process.exitCode = 1
})
