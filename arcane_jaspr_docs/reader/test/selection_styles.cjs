// node selection_styles.cjs [original-root] [reader-root] [--dark] [--original-only]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')

const {original, reader, colorScheme, themes, open, select, resize} = require('./style_pages.cjs')

const cases = [
  {name:'Compact control', checked:false},
  {name:'Enable notifications', checked:true},
  {name:'Include detailed activity in the weekly report', checked:true},
  {name:'Unavailable option', checked:false, disabled:true},
  {name:'Required option', checked:true, disabled:true}
]

function measure(el) {
  for (const animation of el.getAnimations()) {
    if (animation instanceof CSSTransition) animation.finish()
  }
  const {width,height} = el.getBoundingClientRect()
  const s = getComputedStyle(el)
  // CSS color-mix and explicit colors can serialize differently in Chromium.
  const ctx = new OffscreenCanvas(1,1).getContext('2d', {willReadFrequently:true})
  function rgba(color) {
    ctx.clearRect(0,0,1,1)
    ctx.fillStyle = color
    ctx.fillRect(0,0,1,1)
    return [...ctx.getImageData(0,0,1,1).data]
  }
  const edge = parseFloat(s.borderTopWidth)
  return {
    width,height,edge,radius:s.borderRadius,shadow:s.boxShadow,
    fill:rgba(s.backgroundColor), border:edge ? rgba(s.borderTopColor) : null
  }
}

// Keep the active example mounted when the dotted frame gains or loses
// its corner art. Depending on sidebar width this can happen more than once.
async function resizeChecked(page, box) {
  await box.click()
  try {
    for (const width of [375,900,1024,1440]) {
      await resize(page,width,920)
      assert.ok(await box.isChecked(),'ASCII checkbox lost its value at '+width)
    }
  } finally {
    await resize(page,1440,920)
    if (await box.isChecked()) await box.click()
    await page.mouse.move(0,0)
  }
}

async function hoverAndHold(page, box, disabled) {
  const face = () => box.evaluate(el=>{
    const s = getComputedStyle(el)
    return [s.transform,s.boxShadow]
  })
  const rest = await face()
  await box.scrollIntoViewIfNeeded()
  const {x,y,width,height} = await box.boundingBox()
  await page.mouse.move(x + width / 2,y + height / 2)
  const hover = await face()
  if (disabled) assert.deepEqual(hover,rest,'disabled checkbox moved')
  else assert.notDeepEqual(hover,rest,'missing checkbox hover')
  await page.mouse.down()
  try {
    assert.deepEqual(await face(),hover,'press replaced the hover treatment')
  } finally {
    await page.mouse.move(1,1)
    await page.mouse.up()
  }
  assert.deepEqual(await face(),rest,'checkbox stayed raised after cancellation')
  return hover
}

async function probe(page, id, source) {
  await select(page,id,source)
  const scope = source ? page.locator('.kb-style-slot-active') : page.getByRole('region',{name:'Article'})
  const boxes = scope.getByRole('checkbox')
  assert.equal(await boxes.count(), cases.length, id+' checkbox count')
  const values = []
  for (const {name,checked,disabled = false} of cases) {
    const box = scope.getByRole('checkbox', {name,exact:true})
    const label = id+' '+name
    assert.equal(await box.count(),1,label+' accessible name')
    assert.equal(await box.isChecked(),checked,label+' initial value')
    assert.equal(await box.isDisabled(),disabled,label+' disabled state')
    const metrics = await box.evaluate(measure)
    assert.ok(metrics.width > 0 && metrics.height > 0,label+' empty indicator')
    if (id === 'neubrutalism') {
      const [transform,shadow] = await hoverAndHold(page,box,disabled)
      metrics.hoverTransform = transform
      metrics.hoverShadow = shadow
    }
    values.push(metrics)
  }
  const compact = scope.getByRole('checkbox',{name:cases[0].name,exact:true})
  if (id === 'ascii') await resizeChecked(page,compact)
  if (!source) {
    await compact.press('Space')
    await scope.getByRole('checkbox',{name:cases[0].name,checked:true}).waitFor()
    await compact.click()
    await scope.getByRole('checkbox',{name:cases[0].name,checked:false}).waitFor()
  }
  return values
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    const reference = await open(browser,original+'docs/components/checkbox/')
    const preview = process.argv.includes('--original-only') ? null :
      await open(browser,reader+'#/jaspr/docs/components/checkbox')
    const failures = []
    for (const id of Object.keys(themes)) {
      const expected = await probe(reference,id,true)
      if (preview) {
        const actual = await probe(preview,id,false)
        for (const [i,box] of expected.entries()) {
          for (const [key,value] of Object.entries(box)) {
            const found = actual[i][key]
            const ok = key === 'width' || key === 'height' ? Math.abs(value-found) <= 1 :
              Array.isArray(value) ? value.every((v,j) => Math.abs(v-found?.[j]) <= 1) : value === found
            if (!ok) failures.push(id+' '+cases[i].name+' '+key+' expected '+value+', got '+found)
          }
        }
      }
      console.log(id+' '+colorScheme+' sampled '+cases.length+' checkboxes')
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
