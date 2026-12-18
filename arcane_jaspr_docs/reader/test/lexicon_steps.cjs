// node lexicon_steps.cjs [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, reader, colorScheme} = require('./style_pages.cjs')
const root = process.argv.slice(2).filter(arg => !arg.startsWith('--')).at(-1) || reader

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    const page = await open(browser, root.replace(/\/?$/, '/') + '#/lexicon/features/rich-markdown')
    await select(page, 'minimalism', false)
    const first = page.getByRole('region', {name:'Article'})
      .getByText('Define content structure', {exact:true})
    const failures = []
    for (const width of [375,1440]) {
      await resize(page, width, 900)
      const {indent, stacked, lines} = await first.evaluate(title => {
        // Scope the measurements to the three published steps.
        let group = title
        while (!group.textContent.includes('Build and verify')) group = group.parentElement
        const box = title.getBoundingClientRect()
        const marker = [...group.querySelectorAll('span')].find(el => el.textContent === '1')
        const number = marker.getBoundingClientRect()
        const lines = [...group.querySelectorAll('div')].filter(el => {
          const style = getComputedStyle(el)
          const rect = el.getBoundingClientRect()
          return style.position === 'absolute' && rect.width === 1 && rect.height > 0
        }).length
        return {indent:box.left - group.getBoundingClientRect().left, stacked:number.bottom < box.top, lines}
      })
      const phone = width <= 700
      if (stacked !== phone || Math.abs(indent - (phone ? 0 : 50.4)) > 1 || lines !== (phone ? 0 : 2)) {
        failures.push({width, indent, stacked, lines})
      }
    }
    assert.deepEqual(failures, [], 'Step positions or connectors differ from Lexicon')
    console.log('Lexicon steps stack at 375px and connect at 1440px (' + colorScheme + ').')
  } finally {
    await browser.close()
  }
}

main().catch(error => { console.error(error); process.exitCode = 1 })
