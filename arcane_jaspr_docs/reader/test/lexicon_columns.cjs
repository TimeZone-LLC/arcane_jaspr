// node lexicon_columns.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, original, reader, colorScheme} = require('./style_pages.cjs')

async function measure(page, source, width) {
  await page.setViewportSize({width,height:900})
  return page.evaluate(async source => {
    await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)))
    await document.fonts.ready
    const article = document.querySelector(source ? '.kb-style-slot-active .prose' : '[aria-label=Article]')
    // Find the rendered panels, excluding the literal Markdown example above.
    const panel = value => [...article.querySelectorAll('*')].findLast(el =>
      el.textContent.trim() === value && !el.closest('pre, code'))
    const left = panel('Column layout is responsive and stacks on mobile.')
    const right = panel('Use this for side-by-side comparisons.')
    if (!left || !right) throw new Error('Missing live Columns example in ' + location.href)
    let group = left.parentElement
    while (!group.contains(right)) group = group.parentElement
    const items = [...group.children].filter(el => el.contains(left) || el.contains(right))
    const [a,b] = items.map(el => el.getBoundingClientRect())
    const stacked = Math.abs(a.left - b.left) <= 1
    const container = group.getBoundingClientRect()
    return {
      columns: stacked ? 1 : 2,
      gap: stacked ? b.top - a.bottom : b.left - a.right,
      alignment: stacked ? b.left - a.left : b.top - a.top,
      widths: [a.width,b.width],
      width: container.width,
      outside: Math.max(-container.left,container.right - innerWidth),
    }
  },source)
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    const pages = await Promise.all([
      open(browser,new URL('/arcane_lexicon/reference/components/',original).href),
      open(browser,reader + '#/lexicon/reference/components'),
    ])
    for (const theme of ['shadcn','neon','minimalism','neubrutalism','ascii']) {
      await Promise.all(pages.map(async (page,i) => {
        await page.setViewportSize({width:1440,height:900})
        await select(page,theme,i === 0)
      }))
      for (const width of [1440,901,900,375]) {
        const name = [theme,colorScheme,width].join(' ')
        const [expected,actual] = await Promise.all(pages.map((p,i) => measure(p,i === 0,width)))
        assert.equal(expected.columns,width <= 900 ? 1 : 2,name + ' reference columns')
        assert.equal(actual.columns,expected.columns,name + ' reader columns')
        assert.ok(Math.abs(actual.gap - expected.gap) <= 1,
          name + ' gap ' + actual.gap + ' expected ' + expected.gap)
        assert.ok(Math.abs(actual.alignment) <= 1,name + ' panel alignment')
        assert.ok(actual.width > 0 && actual.outside <= 1,name + ' grid offscreen')
        const cell = (actual.width - (actual.columns - 1) * expected.gap) / actual.columns
        for (const value of actual.widths) {
          assert.ok(Math.abs(value - cell) <= 1,name + ' panel width ' + value + ' expected ' + cell)
        }
      }
    }
    console.log('Lexicon Columns follow the 900px breakpoint across five styles (' + colorScheme + ').')
  } finally {
    await browser.close()
  }
}

main().catch(error => { console.error(error); process.exitCode = 1 })
