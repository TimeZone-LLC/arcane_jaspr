// node field_styles.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {original, reader, colorScheme, themes, open, select, chooseOption, resize} = require('./style_pages.cjs')

async function groupedFields(browser) {
  const route = 'docs/components/input-group'
  const pages = await Promise.all([
    open(browser,original+route+'/'), open(browser,reader+'#/jaspr/'+route),
  ])
  try {
    for (const id of Object.keys(themes)) {
      await Promise.all(pages.map(async (p,i) => {
        await p.setViewportSize({width:1440,height:900})
        await select(p,id,i===0)
      }))
      for (const width of [1440,375,320]) {
        const [expected,actual] = await Promise.all(pages.map(async (p,i) => {
          await resize(p,width,900)
          return p.evaluate(reader => {
            const root = document.querySelector(reader ? '[aria-label=Article] .arcane-ui' :
              '.kb-style-slot-active .arcane-demo-preview-scope')
            return ['input','button'].map(selector => {
              const {x,y,width,height} = root.querySelector(selector).getBoundingClientRect()
              return [x,y,width,height]
            })
          },i===1)
        }))
        const name = id+' '+colorScheme+' '+width+'px grouped field'
        const [field,action] = actual
        assert.ok(Math.abs(field[1]-action[1])<1 && action[0]>field[0] &&
          action[0]+action[2]<=width, name+' must stay on one line')
        // The original Windows 95 navigation consumes the phone's left column.
        if (id==='win95' && width<600) continue
        for (const [i,box] of actual.entries()) {
          assert.ok(box.every((value,j)=>Math.abs(value-expected[i][j])<1),
            name+' expected '+expected[i]+', got '+box)
        }
      }
    }
    console.log('Grouped input and action matched all seven styles in '+colorScheme)
  } finally {
    await Promise.all(pages.map(p=>p.close()))
  }
}

// Compare rendered colors. The originals mix translucent CSS variables while
// the shared theme also has to represent them as ARGB values for native apps.
function measure(node) {
  const ctx = new OffscreenCanvas(1,1).getContext('2d',{willReadFrequently:true})
  const rgba = color => {
    ctx.clearRect(0,0,1,1)
    ctx.fillStyle = color
    ctx.fillRect(0,0,1,1)
    return Array.from(ctx.getImageData(0,0,1,1).data)
  }
  const s = getComputedStyle(node)
  const r = node.getBoundingClientRect()
  const edge = parseFloat(s.borderTopWidth)
  return {
    width:r.width, height:r.height, radius:s.borderRadius, edge,
    border:edge ? rgba(s.borderTopColor) : null, fill:rgba(s.backgroundColor),
    ink:rgba(s.color), font:s.fontFamily.split(',')[0].replaceAll('"',''),
    size:s.fontSize, weight:s.fontWeight,
    hint:node.placeholder ? rgba(getComputedStyle(node,'::placeholder').color) : null,
    // Browsers may retain the last specified width on an unpainted outline.
    outline:s.outlineStyle, outlineWidth:s.outlineStyle==='none'?null:s.outlineWidth,
    shadow:s.boxShadow!=='none'
  }
}

async function run() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  const failures = []
  try {
    await groupedFields(browser)
    for (const type of ['input','textarea','select']) {
      const path = 'docs/components/'+type
      const [reference, preview] = await Promise.all([
        open(browser,original+path+'/'),open(browser,reader+'#/jaspr/'+path)
      ])
      const selector = type === 'select' ? 'select, [role=combobox]' : type
      const before = reference.locator('.kb-style-slot-active .arcane-demo-preview-scope').locator(selector).first()
      const after = preview.getByRole('region',{name:'Article'}).locator(selector).first()
      for (const id of Object.keys(themes)) {
        await Promise.all([select(reference,id,true),select(preview,id,false)])
        const label = [colorScheme,type,id].join(' ')
        for (const state of ['rest','focus']) {
          if (state === 'focus') await Promise.all([before.focus(),after.focus()])
          const [expected,actual] = await Promise.all([before.evaluate(measure),after.evaluate(measure)])
          for (const [key,value] of Object.entries(expected)) {
            const found = actual[key]
            const matches = Array.isArray(value) ? value.every((v,i)=>Math.abs(v-found?.[i])<=1) :
              typeof value==='number' ? Math.abs(value-found)<.5 : value===found
            if (!matches) failures.push(label+' '+state+' '+key+' expected '+value+', got '+found)
          }
        }
        if (type === 'select') {
          await chooseOption(after,'Enterprise')
          assert.equal(await after.getAttribute('value'),'enterprise',label)
          await chooseOption(after,'Pro')
        } else {
          const text = type==='textarea' ? 'One\nTwo' : 'name@example.com'
          await after.fill(text)
          assert.equal(await after.inputValue(),text,label)
          await after.fill('')
        }
        await Promise.all([before.blur(),after.blur()])
        console.log(label+' compared at rest and on focus')
      }
      await Promise.all([reference.close(),preview.close()])
    }
    assert.equal(failures.length,0,failures.join('\n'))
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
