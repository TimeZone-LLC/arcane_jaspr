// node lexicon_prose.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, colorScheme} = require('./style_pages.cjs')

// Compare distances between headings so the toolbar and article intro do not
// affect measurements of the lists, quote, alerts and rich callout tags.
const routes = {
  'features/typography': ['Unordered Lists', 'Ordered Lists', 'Blockquotes', 'Horizontal Rules'],
  'features/callouts': ['Note', 'Rich Callout Tags', 'Syntax'],
  // Search ends with a nested list. Typography nests lists between items.
  'reference/search': ['Runtime UI Search', 'Configuration'],
  'reference/theming': ['NeubrutalismTheme Options', 'Examples'],
}

async function measure(page, source, width, titles) {
  await resize(page, width, 900)
  return page.evaluate(({source, titles}) => {
    const root = document.querySelector(source ? '.kb-style-slot-active .prose' : '[aria-label=Article]')
    const headings = [...root.querySelectorAll('h2,h3')]
    let index = -1
    return titles.map(title => {
      // The theme reference repeats "Examples" under each theme.
      index = headings.findIndex((el, i) => i > index &&
        el.textContent.trim().toLowerCase() === title.toLowerCase())
      if (index < 0) throw Error('Missing heading ' + title + ' at ' + location.href)
      return headings[index].getBoundingClientRect().top
    })
  }, {source, titles})
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  const failures = []
  try {
    for (const [route, titles] of Object.entries(routes)) {
      const pages = await Promise.all([
        open(browser, new URL('/arcane_lexicon/' + route + '/', original).href),
        open(browser, reader + '#/lexicon/' + route),
      ])
      const styles = route === 'reference/theming' ? ['shadcn'] :
        ['minimalism', 'shadcn', 'neubrutalism', 'ascii', 'neon']
      for (const id of styles) {
        await Promise.all(pages.map(async (page, i) => {
          await page.setViewportSize({width:1440, height:900})
          await select(page, id, i === 0)
        }))
        for (const width of [1440, 375]) {
          const [expected, actual] = await Promise.all(pages.map((page, i) =>
            measure(page, i === 0, width, titles)))
          if (route === 'features/typography' && id === 'neubrutalism') {
            const weights = await Promise.all(pages.map((page, i) =>
              page.locator(i === 0 ? '.kb-style-slot-active .prose' : '[aria-label=Article]')
                .getByText('They can span multiple paragraphs.', {exact:true})
                .evaluate(el => getComputedStyle(el).fontWeight)))
            if (weights[0] !== weights[1]) {
              failures.push(`${id} ${width}px quote weight ${weights[1]}, expected ${weights[0]}`)
            }
          }
          for (let i = 1; i < titles.length; i++) {
            const delta = actual[i] - actual[i-1] - (expected[i] - expected[i-1])
            if (Math.abs(delta) > 1) {
              failures.push(`${route} ${id} ${width}px after ${titles[i-1]}: ${delta.toFixed(2)}px`)
            }
          }
        }
      }
      await Promise.all(pages.map(page => page.close()))
    }
    assert.deepEqual(failures, [], 'Lexicon section spacing (' + colorScheme + ')')
    console.log('Lexicon lists, quotes, callouts and theming table matched at 375px and 1440px.')
  } finally {
    await browser.close()
  }
}

main().catch(error => { console.error(error); process.exitCode = 1 })
