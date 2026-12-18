// node choice_styles.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')

const {original, reader, colorScheme, themes, open, select} = require('./style_pages.cjs')

// Original styles draw some indicators on siblings of a visually hidden input.
// The reader draws on the real input, keeping browser keyboard interactions.
function measure(inputs, {id,role,source}) {
  const ctx = new OffscreenCanvas(1,1).getContext('2d',{willReadFrequently:true})
  function rgba(color) {
    ctx.clearRect(0,0,1,1)
    ctx.fillStyle = color
    ctx.fillRect(0,0,1,1)
    const sample = ctx.getImageData(0,0,1,1).data
    return sample[3] ? [...sample] : [0,0,0,0]
  }
  function box(el,pseudo = null) {
    const s = getComputedStyle(el,pseudo)
    const edge = parseFloat(s.borderTopWidth)
    return {
      width:parseFloat(s.width),height:parseFloat(s.height),
      radius:s.borderRadius,edge,shadow:s.boxShadow,
      fill:rgba(s.backgroundColor),border:edge ? rgba(s.borderTopColor) : null
    }
  }
  return inputs.map(input => {
    const radio = role === 'radio'
    const checked = input.checked ?? input.getAttribute('aria-checked') === 'true'
    const disabled = input.disabled ?? input.getAttribute('aria-disabled') === 'true'
    const outer = input.closest('label') || input.parentElement
    let indicator = input
    if (source && radio && id !== 'win95') {
      indicator = outer.querySelector('[class*="radio-circle"],.ascii-radio-mark')
    }
    const result = {
      checked,disabled,face:box(indicator),gap:parseFloat(getComputedStyle(outer).columnGap),
      opacity:parseFloat(getComputedStyle(outer).opacity) * parseFloat(getComputedStyle(indicator).opacity)
    }
    if (radio && (id === 'shadcn' || id === 'win95')) {
      const top = outer.getBoundingClientRect().top
      result.indicatorTop = indicator.getBoundingClientRect().top - top
      const description = outer.querySelector('small,.win95-radio-description,.arcane-radio-content > span')
      if (description) {
        const range = document.createRange()
        range.selectNodeContents(description)
        result.descriptionTop = range.getBoundingClientRect().top - top
      }
    }
    if (id === 'win95' && radio) {
      if (disabled) {
        const style = getComputedStyle(outer)
        result.disabledLabel = {ink: rgba(style.color), shadow: style.textShadow}
      }
      result.hasRing = getComputedStyle(indicator).backgroundImage.includes('data:image/svg+xml')
    }
    if (id === 'ascii') {
      const el = source && !radio ? input.querySelector('.ascii-toggle-thumb') : indicator
      const s = getComputedStyle(el,'::before')
      result.glyph = {text:s.content,ink:rgba(s.color)}
    } else if (!radio) {
      result.thumb = source && id !== 'neucomic'
        ? box(input.firstElementChild) : box(input,'::before')
    } else if (checked && id !== 'win95' && id !== 'neon') {
      result.dot = source ? box(indicator.firstElementChild) : box(indicator,'::after')
    }
    return result
  })
}

function compare(expected,actual,path,failures) {
  if (expected && typeof expected === 'object' && !Array.isArray(expected)) {
    for (const key of Object.keys(expected)) compare(expected[key],actual?.[key],path+'.'+key,failures)
    return
  }
  const match = Array.isArray(expected)
    ? expected.every((v,i)=>Math.abs(v-actual?.[i])<=1)
    : typeof expected === 'number' ? Math.abs(expected-actual) < (path.endsWith('.opacity') ? .01 : .5) : expected === actual
  if (!match) failures.push(path+' expected '+expected+', got '+actual)
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  const failures = []
  try {
    for (const role of ['switch','radio']) {
      const path = 'docs/components/'+(role==='radio'?'radio-group':role)
      const reference = await open(browser,original+path+'/')
      const preview = await open(browser,reader+'#/jaspr/'+path)
      const before = reference.locator('.kb-style-slot-active').getByRole(role)
      const after = preview.getByRole('region',{name:'Article'}).getByRole(role)
      for (const id of Object.keys(themes)) {
        const label = [colorScheme,role,id].join(' ')
        await Promise.all([select(reference,id,true),select(preview,id,false)])
        const count = role === 'radio' ? 3 : 5
        assert.equal(await before.count(),count,label+' original count')
        assert.equal(await after.count(),count,label+' reader count')
        const expected = await before.evaluateAll(measure,{id,role,source:true})
        const actual = await after.evaluateAll(measure,{id,role,source:false})
        expected.forEach((value,i) => compare(value,actual[i],label+' '+i,failures))
        const first = after.first()
        await first.press(role === 'radio' ? 'ArrowRight' : 'Space')
        const active = role === 'radio' ? after.nth(1) : first
        assert.equal(await active.isChecked(),true,label+' keyboard selection')
        await first.click()
        assert.equal(await first.isChecked(),role === 'radio',label+' pointer selection')
        assert.equal(await after.last().isDisabled(),true,label+' disabled option')
        console.log(label+' compared '+count+' indicators')
      }
      await Promise.all([reference.close(),preview.close()])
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
