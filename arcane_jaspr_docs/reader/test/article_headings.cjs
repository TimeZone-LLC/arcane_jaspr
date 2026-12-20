// Compare actual line breaks. Equal heading heights can hide a hanging indent
// or a different balance between the first and second lines.
const assert = require('node:assert/strict')
const {chromium, webkit} = require('playwright')
const {open, select, resize, original, reader, colorScheme} = require('./style_pages.cjs')

function headings(source) {
  const root = document.querySelector(source ? '.kb-style-slot-active .kb-article-panel' : '[aria-label=Article]')
  return [...root.querySelectorAll('h1,h2,h3,h4')].map(el => {
    const style = getComputedStyle(el)
    const marker = getComputedStyle(el, '::before')
    const range = document.createRange()
    range.selectNodeContents(el)
    const left = el.getBoundingClientRect().left
    const lines = [...range.getClientRects()].map(rect => [rect.left - left, rect.width])
    return {
      title: el.innerText.trim(),
      type: [el.tagName, style.textWrap, style.fontSize, style.fontWeight, style.letterSpacing],
      prefix: marker.content === 'none' ? [] : [marker.content, marker.fontSize, marker.color],
      lines,
    }
  })
}

async function main() {
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const browser = await engine.launch(process.argv.includes('--scrollbars') ?
    {ignoreDefaultArgs:['--hide-scrollbars']} : {})
  try {
    for (const route of ['lexicon/features/rich-markdown', 'lexicon/reference/components', 'jaspr/docs/concepts/permeability']) {
      const pages = await Promise.all([
        open(browser, new URL('/arcane_' + route + '/', original).href),
        open(browser, reader + '#/' + route),
      ])
      for (const theme of ['ascii', 'minimalism']) {
        await Promise.all(pages.map(async (page, i) => {
          await resize(page, 1440, 900)
          await select(page, theme, i === 0)
        }))
        for (const width of [320, 375, 1440]) {
          const [expected, actual] = await Promise.all(pages.map(async (page, i) => {
            await resize(page, width, 900)
            return page.evaluate(headings, i === 0)
          }))
          const where = [route, theme, width].join(' ')
          assert.ok(expected.length > 1, where)
          assert.equal(actual.length, expected.length, where)
          for (const [i, {title, type, prefix, lines}] of expected.entries()) {
            const heading = actual[i]
            const label = where + ' ' + title
            assert.equal(heading.title, title, label)
            assert.deepEqual(heading.type, type, label)
            assert.deepEqual(heading.prefix, prefix, label)
            assert.equal(heading.lines.length, lines.length, label)
            lines.forEach(([x, width], j) => {
              const [left, advance] = heading.lines[j]
              assert.ok(Math.abs(left - x) < 1 && Math.abs(advance - width) < 1,
                label + ' line ' + (j + 1) + ' expected ' + [x,width] + ', got ' + [left,advance])
            })
          }
        }
      }
      await Promise.all(pages.map(page => page.close()))
    }
    console.log(engine.name(), colorScheme, 'Jaspr and Lexicon heading markers, type and lines matched.')
  } finally { await browser.close() }
}
main().catch(error => { console.error(error); process.exitCode = 1 })
