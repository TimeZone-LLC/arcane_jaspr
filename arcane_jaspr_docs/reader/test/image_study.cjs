// node image_study.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,reader,colorScheme} = require('./style_pages.cjs')

// In-memory fixtures let us check exact glyphs without reading personal files.
async function fixture(page,format,white) {
  const mimeType = 'image/'+format
  const encoded = await page.evaluate(({mimeType,white})=>{
    const canvas = document.createElement('canvas')
    canvas.width = 96
    canvas.height = 48
    const context = canvas.getContext('2d')
    context.fillRect(0,0,96,48)
    context.fillStyle = 'white'
    context.fillRect(0,0,white,48)
    return canvas.toDataURL(mimeType,1)
  },{mimeType,white})
  assert.ok(encoded.startsWith('data:'+mimeType+';base64,'))
  return {name:'bands.'+format,mimeType,buffer:Buffer.from(encoded.split(',')[1],'base64')}
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    const page = await open(browser,reader+'#/jaspr')
    await select(page,'ascii',false)
    const article = page.getByRole('region',{name:'Article'})
    const button = name=>article.getByRole('button',{name,exact:true})
    const choose = button('Choose image')
    const sample = article.getByRole('img',{name:'A ringed planet drawn in characters'})
    const picture = article.getByRole('img',{name:'Your image drawn in characters'})
    const original = await sample.textContent()
    assert.deepEqual(original.split('\n').map(line=>line.length),Array(24).fill(96))
    const checkSize = async (image,width,height)=>{
      const box = await image.boundingBox()
      assert.ok(box && Math.abs(box.width-width)<=1 && Math.abs(box.height-height)<=1,
        'expected '+width+' × '+height+', measured '+JSON.stringify(box))
    }
    await checkSize(sample,960,452.6)
    await page.setViewportSize({width:375,height:900})
    await page.evaluate(()=>new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve))))
    await checkSize(sample,335,157.5)
    const invert = await button('Invert').boundingBox()
    const copy = await button('Copy image').boundingBox()
    assert.ok(Math.abs(copy.y-invert.y-53.63)<=1,'Copy image should wrap below Invert at 375px')
    await page.setViewportSize({width:1440,height:920})
    const pick = async files=>{
      const [chooser] = await Promise.all([page.waitForEvent('filechooser'),choose.click()])
      await chooser.setFiles(files)
      await choose.waitFor()
    }
    await page.evaluate(()=>Object.defineProperty(navigator,'clipboard',{
      value:{writeText:async text=>{window.copiedImage=text}},
    }))
    await page.context().setOffline(true)
    let expected
    for (const [format,white] of [['jpeg',16],['webp',32],['png',48]]) {
      await pick(await fixture(page,format,white))
      expected = Array(24).fill('@'.repeat(white)+' '.repeat(96-white)).join('\n')
      assert.equal(await picture.textContent(),expected,format)
    }

    await pick([])
    assert.equal(await picture.textContent(),expected,'cancel preserves the image')
    await pick({name:'invalid.png',mimeType:'image/png',buffer:Buffer.from('invalid')})
    const error = article.getByText(/Choose a readable PNG/)
    await error.waitFor()
    assert.equal(await picture.textContent(),expected,'invalid input preserves the image')

    await page.setViewportSize({width:320,height:840})
    await article.getByRole('combobox',{name:'Color',exact:true}).selectOption({label:'Source'})
    await button('Invert').click()
    assert.equal(await button('Invert').getAttribute('aria-pressed'),'true')
    const inverted = Array(24).fill(' '.repeat(48)+'@'.repeat(48)).join('\n')
    assert.equal(await picture.textContent(),inverted)
    await button('Copy image').click()
    assert.equal(await page.evaluate(()=>window.copiedImage),inverted)
    await button('Restore sample').click()
    assert.equal(await sample.textContent(),original)
    assert.equal(await error.count(),0)
    await checkSize(sample,280,131.6)
    assert.equal(await page.evaluate(()=>document.documentElement.scrollWidth),320)
    console.log(colorScheme,'offline image chooser, JPEG/WebP/PNG, cancel, error, invert, copy and restore passed')
  } finally {
    await browser.close()
  }
}

main().catch(error=>{console.error(error);process.exitCode=1})
