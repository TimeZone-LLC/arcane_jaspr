// node lexicon_breadcrumbs.cjs [original-root] [reader-root] [--dark] [--jaspr]
const assert = require('node:assert/strict')
const { chromium } = require('playwright')
const { open, select, original, reader, colorScheme } = require('./style_pages.cjs')

const jaspr = process.argv.includes('--jaspr')
const route = jaspr ? 'jaspr/docs/components/alert-dialog' : 'lexicon/guide/advanced/keyboard-shortcuts'
const trail = page => page.getByRole('navigation', { name: 'Breadcrumb', exact: true })

async function measure(page, width, source) {
  await page.setViewportSize({ width, height: 900 })
  await page.mouse.move(0, 0)
  return trail(page).evaluate(async (nav, source) => {
    await document.fonts.ready
    await new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)))
    // Resolve CSS color-mix and sRGB notation to the same channel values.
    const canvas = document.createElement('canvas').getContext('2d')
    function rgb(value) {
      canvas.clearRect(0, 0, 1, 1)
      canvas.fillStyle = value
      canvas.fillRect(0, 0, 1, 1)
      return Array.from(canvas.getImageData(0, 0, 1, 1).data)
    }
    function paint(style) {
      return {
        color: rgb(style.color),
        weight: style.fontWeight,
        size: style.fontSize,
        height: style.lineHeight,
        decoration: style.textDecorationLine,
        ...(style.textDecorationLine.includes('underline') && {
          thickness: style.textDecorationThickness,
          offset: style.textUnderlineOffset,
        }),
      }
    }
    // Measure from the first line of text. Win95 places its frame
    // padding outside the nav in the original and inside in the reader.
    const top = nav.querySelector(source ? 'a' : 'a span').getBoundingClientRect().top
    const links = [...nav.querySelectorAll('a')]
    const labels = source
      ? [...links, nav.querySelector('[aria-current=page]')]
      : [...links.map(link => link.querySelector('span')), [...nav.querySelectorAll('span')].at(-1)]
    const separators = source
      ? [...nav.querySelectorAll('li')].slice(1).map(item => {
          const before = getComputedStyle(item, '::before')
          return { glyph: before.content.split('"')[1], ...paint(before) }
        })
      : [...nav.querySelectorAll('span')]
          .filter(el => !labels.includes(el))
          .map(el => ({ glyph: el.textContent, ...paint(getComputedStyle(el)) }))
    return {
      separators,
      labels: labels.map((el, index) => {
        const link = links[index]
        const path = link && (source
          ? link.pathname.replace(/^\/arcane_/, '').replace(/\/$/, '')
          : link.hash.slice(2))
        const {x, y, width, height} = el.getBoundingClientRect()
        return { text: el.textContent.trim(), path, ...paint(getComputedStyle(el)),
          box: [x, y - top, width, height] }
      }),
    }
  }, source)
}

async function hoverStyle(page, source) {
  const link = trail(page).getByRole('link', { name: jaspr ? 'Documentation' : 'Guide', exact: true })
  await link.hover()
  return link.evaluate((link, source) => {
    const style = getComputedStyle(source ? link : link.querySelector('span'))
    return [style.color, style.backgroundColor, style.textDecorationLine,
      style.textDecorationThickness, style.textUnderlineOffset]
  }, source)
}

async function check() {
  const browser = await chromium.launch({ executablePath: process.env.CHROME_EXECUTABLE })
  try {
    const pages = await Promise.all([
      open(browser, new URL('/arcane_' + route + '/', original).href),
      open(browser, reader + '#/' + route),
    ])
    for (const theme of ['ascii', 'minimalism', 'shadcn', 'neon', 'neubrutalism', ...(jaspr ? ['neucomic', 'win95'] : [])]) {
      await Promise.all(pages.map(async (page, i) => {
        await page.setViewportSize({ width: 1440, height: 900 })
        await select(page, theme, i === 0)
      }))
      for (const width of [1440, 320]) {
        const [expected, actual] = await Promise.all(pages.map((p, i) => measure(p, width, i === 0)))
        const name = [theme, colorScheme, width].join(' ')
        assert.equal(expected.labels.length, 4, name)
        assert.equal(actual.labels.length, expected.labels.length, name)
        assert.deepEqual(actual.separators, expected.separators, name + ' separators')
        for (const [index, {box, ...style}] of expected.labels.entries()) {
          const {box: measured, ...rendered} = actual.labels[index]
          // The reader exposes the components index under its book slug.
          if (style.path === 'jaspr/docs/components') style.path += '-catalog'
          assert.deepEqual(rendered, style, name + ' ' + style.text)
          // The Win95 reader puts the desktop rail in a drawer on phones.
          if (theme === 'win95' && width === 320) {
            assert.ok(measured[0] >= 0 && measured[0] + measured[2] <= width + 1, name)
            continue
          }
          assert.ok(box.every((v, i) => Math.abs(v - measured[i]) <= 1),
            name + ' ' + style.text + ' expected ' + box + ', got ' + measured)
          assert.ok(measured[0] >= 0 && measured[0] + measured[2] <= width + 1, name)
        }
        if (width === 1440) {
          const [before, after] = await Promise.all(pages.map((p, i) => hoverStyle(p, i === 0)))
          assert.deepEqual(after, before, name + ' hover')
        }
      }
      console.log(theme, colorScheme, 'breadcrumb styles, links and wrapping passed')
    }
  } finally {
    await browser.close()
  }
}

check().catch(error => { console.error(error); process.exitCode = 1 })
