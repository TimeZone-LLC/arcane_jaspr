// node preview_origins.cjs [original-root] [reader-root] [--dark] [--scrollbars]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, colorScheme, themes} = require('./style_pages.cjs')

// offsetTop and screenshots round away the subpixel differences that move
// centered text and 1px borders onto adjacent rows.
function measure(sample) {
  const rect = node => {
    const {x, y, width, height} = node.getBoundingClientRect()
    return {x, y, width, height}
  }
  const frame = sample.closest('.ascii-preview') ||
    sample.closest('.arcane-demo-preview-scope') || sample.closest('.arcane-ui')
  return {frame: rect(frame), sample: rect(sample)}
}

function actions(sample, id) {
  const heading = document.querySelector('.kb-style-slot-active .prose h1, [aria-label="Article"] h1')
  const left = sample.getBoundingClientRect().left
  const buttons = Array.from(sample.querySelectorAll(id === 'breadcrumb' ? 'a' : 'button'), button => {
    const {x, y, width, height} = button.getBoundingClientRect()
    return [x - left, y, width, height]
  })
  return {left, buttons, heading: heading.getBoundingClientRect().top}
}

async function run() {
  const browser = await chromium.launch({executablePath: process.env.CHROME_EXECUTABLE,
    ignoreDefaultArgs:process.argv.includes('--scrollbars') ? ['--hide-scrollbars'] : []})
  try {
    const responsive = ['button-group', 'toggle-group', 'empty', 'breadcrumb']
    for (const id of ['checkbox', 'item', 'skeleton', ...responsive]) {
      const route = 'docs/components/' + id
      const [source, app] = await Promise.all([
        open(browser, original + route + '/'), open(browser, reader + '#/jaspr/' + route)
      ])
      const reference = source.locator('.kb-style-slot-active .arcane-demo-preview-scope .arcane-box > *').first()
      const sample = app.locator('[aria-label="Article"] .arcane-ui section').first()
      await app.getByRole('button', {name: 'Reader theme', exact: true}).waitFor()
      for (const theme of Object.keys(themes)) {
        await Promise.all([select(source, theme, true), select(app, theme, false)])
        const [expected, actual] = await Promise.all([reference.evaluate(measure), sample.evaluate(measure)])
        const name = [id, theme, colorScheme].join('-')
        if (['checkbox', 'item', 'skeleton', 'button-group'].includes(id)) {
          assert.deepEqual(actual, expected, name)
        }
        console.log(name, actual.frame.y, actual.sample.y)
        const print = ['neucomic', 'neubrutalism'].includes(theme)
        if (responsive.includes(id) && (print || ['minimalism', 'shadcn'].includes(theme))) {
          const pair = [source, app]
          for (const width of [912, 640, 639, 375, 320]) {
            await Promise.all(pair.map(page => resize(page, width, 900)))
            const [target, rendered] = await Promise.all([reference.evaluate(actions, id), sample.evaluate(actions, id)])
            // A narrow column can occur on either side of the sidebar breakpoint.
            // Check the whole sample as well as each action inside it.
            const [before, after] = await Promise.all([reference.evaluate(measure), sample.evaluate(measure)])
            for (const key of ['x', 'y', 'width', 'height']) {
              assert.ok(Math.abs(before.sample[key] - after.sample[key]) <= 1,
                name + ' at ' + width + ' ' + key + ' ' + JSON.stringify([before.sample, after.sample]))
            }
            if (id !== 'button-group' || !print || width > 375) {
              assert.equal(target.buttons.length, {'button-group':6, 'toggle-group':3, empty:1, breadcrumb:2}[id], name)
              assert.equal(rendered.buttons.length, target.buttons.length, name)
              for (const [i, box] of target.buttons.entries()) {
                assert.ok(box.every((n, j) => Math.abs(n - rendered.buttons[i][j]) <= 1),
                  name + ' at ' + width + ' control ' + i + ' ' + JSON.stringify([box, rendered.buttons[i]]))
              }
              continue
            }
            // Allow one Chromium layout unit for rounding fractional margins.
            for (const key of ['left', 'heading']) {
              assert.ok(Math.abs(rendered[key] - target[key]) <= 1 / 64, name + ' ' + key + ' at ' + width)
            }
            assert.equal(rendered.buttons.length, 6, name)
            assert.deepEqual(rendered.buttons, target.buttons, name + ' at ' + width)
            assert.ok(await sample.evaluate(root => [...root.querySelectorAll('button')].every(button => {
              const {left, top, width, height} = button.getBoundingClientRect()
              return button.contains(document.elementFromPoint(left + width / 2, top + height / 2))
            })), name + ' exposed actions at ' + width)
          }
          await Promise.all(pair.map(page => resize(page, 1440, 920)))
        }
      }
      await Promise.all([source.close(), app.close()])
    }
  } finally {
    await browser.close()
  }
}

run().catch(error => {
  console.error(error)
  process.exitCode = 1
})
