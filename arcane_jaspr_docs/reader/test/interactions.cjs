const assert = require('node:assert/strict')
const {execFileSync} = require('node:child_process')
const path = require('node:path')
const {chromium, webkit} = require('playwright')

const fs = require('node:fs')
const os = require('node:os')

function compileFixture() {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'arcane-press-'))
  const file = path.join(dir, 'interaction.js')
  try {
    execFileSync('dart', ['compile','js','-O1','test/interaction_fixture.dart','-o',file], {
      cwd: path.resolve(__dirname, '../web'), stdio: 'inherit'
    })
    return fs.readFileSync(file,'utf8')
  } finally {
    fs.rmSync(dir, {recursive:true,force:true})
  }
}
const content = compileFixture()

async function load(page) {
  await page.setContent('<!DOCTYPE html><meta name="viewport" content="width=device-width, initial-scale=1"><body></body>')
  await page.addScriptTag({content})
  await page.waitForSelector('#ascii', {timeout:5000})
}

async function state(control) {
  return control.evaluate(el => {
    for (const animation of el.getAnimations()) animation.finish()
    const s = getComputedStyle(el)
    return {
      card: el.dataset.arcaneControl === 'card',
      ornament: el.hasAttribute('data-ascii-label') ? getComputedStyle(el,'::after').content : null,
      color: s.color, fill: s.backgroundColor,
      shadow: s.boxShadow, filter: s.filter, opacity: Number(s.opacity),
      edge: getComputedStyle(el,'::after').boxShadow,
      translate: s.translate, scale: s.scale, select: s.userSelect
    }
  })
}

const checkPressed = {
  ascii: s => {
    if (s.card) return assert.match(s.shadow, /2px/)
    assert.equal(s.shadow, 'none')
    assert.match(s.ornament, /✓/)
    assert.equal(s.color, 'rgb(20, 117, 69)')
  },
  minimalism: s => assert.equal(s.filter, 'brightness(0.92)'),
  win95: s => assert.equal(s.shadow.match(/inset/g)?.length, 4),
  shadcn: s => {
    if (s.card) return assert.equal(s.opacity, 0.9)
    assert.equal(s.opacity, 1)
    assert.equal(s.fill, 'rgba(9, 9, 11, 0.9)')
  },
  neon: s => assert.equal(s.opacity, 0.88),
  neucomic: s => assert.equal(s.translate, s.card ? '2px 2px' : '3px 3px'),
  neubrutalism: s => assert.equal(parseFloat(s.translate), 2)
}

async function pointer(browser) {
  const page = await browser.newPage()
  await load(page)
  for (const [id, check] of Object.entries(checkPressed)) {
    for (const selector of ['#'+id, '[aria-label="'+id+'-card"]', '#'+id+'-disabled']) {
      const control = page.locator(selector)
      await control.scrollIntoViewIfNeeded()
      const rest = await state(control)
      const {x,y,width,height} = await control.boundingBox()
      await page.mouse.move(x+width/2, y+height/2)
      await page.mouse.down()
      const held = await state(control)
      assert.equal(held.scale, 'none', selector)
      if (selector.endsWith('-disabled')) {
        assert.deepEqual(held, rest, selector)
      } else {
        check(held)
        assert.notDeepEqual(held, rest, selector)
        if (id === 'neucomic') {
          await page.waitForTimeout(600)
          assert.deepEqual(await state(control), held, selector+' hold')
        }
      }
      await page.mouse.up()
      await page.mouse.move(0,0)
      assert.deepEqual(await state(control), rest, selector+' release')
    }
  }
  const bold = page.locator('#neubrutalism')
  await page.emulateMedia({reducedMotion: 'reduce'})
  await bold.focus()
  await page.keyboard.down('Space')
  const held = await state(bold)
  assert.equal(held.translate, 'none')
  assert.equal(held.shadow, 'none')
  await page.keyboard.up('Space')
  assert.notEqual((await state(bold)).shadow, 'none')
  for (const selector of ['#neucomic', '[aria-label="neucomic-card"]']) {
    const control = page.locator(selector)
    await control.scrollIntoViewIfNeeded()
    const {x,y,width,height} = await control.boundingBox()
    await page.mouse.move(x+width/2, y+height/2)
    await page.mouse.down()
    assert.equal((await state(control)).translate, 'none', selector+' reduced motion')
    await page.mouse.up()
  }
}

async function touch(browser) {
  const page = await browser.newPage({hasTouch:true, isMobile:true})
  await load(page)
  const session = await page.context().newCDPSession(page)
  for (const [id, check] of Object.entries(checkPressed)) {
    for (const selector of ['#'+id, '[aria-label="'+id+'-card"]']) {
      const control = page.locator(selector)
      await control.scrollIntoViewIfNeeded()
      const rest = await state(control)
      const {x,y,width,height} = await control.boundingBox()
      for (const end of ['touchCancel','touchEnd']) {
        const label = selector+' '+end
        await session.send('Input.dispatchTouchEvent', {
          type:'touchStart', touchPoints:[{x:x+width/2, y:y+height/2}]
        })
        await page.waitForSelector(selector+'[data-arcane-held]', {timeout:2000})
        const held = await state(control)
        check(held)
        assert.equal(held.select, 'none', label)
        if (selector.includes('-card') && held.shadow.includes('inset')) {
          assert.equal(held.edge, held.shadow, label+' edge above opaque child')
        }
        // Stay down past the platform long-press threshold before cancelling.
        if (end === 'touchCancel') {
          await page.waitForTimeout(600)
          assert.deepEqual(await state(control), held, label+' hold')
        }
        await session.send('Input.dispatchTouchEvent', {type:end, touchPoints:[]})
        await page.waitForFunction(() => !document.querySelector('button:active,[data-arcane-held]'), null, {timeout:2000})
        assert.deepEqual(await state(control), rest, label)
      }
    }
  }
}

async function run(engine) {
  const browser = await engine.launch(engine === chromium
    ? {executablePath: process.env.CHROME_EXECUTABLE} : {})
  try {
    await pointer(browser)
    if (engine === chromium) await touch(browser)
    console.log(engine.name()+' press and release passed')
  } finally {
    await browser.close()
  }
}
Promise.all([run(chromium),run(webkit)]).catch(error => {
  console.error(error)
  process.exitCode = 1
})
