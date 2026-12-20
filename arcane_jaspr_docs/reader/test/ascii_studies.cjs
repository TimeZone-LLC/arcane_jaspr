// node ascii_studies.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, colorScheme} = require('./style_pages.cjs')

async function studies(page, source, width) {
  await resize(page,width,900)
  return page.evaluate(source => {
    const root = document.querySelector(source ? '.kb-style-slot-active .ascii-showcase' : '[aria-label=Article]')
    const boxes = {}
    for (const el of root.querySelectorAll('h2, label, button')) {
      let name = (el.getAttribute('aria-label') || el.textContent)
        .trim().replace(/^(?:0[1-5]|▣)\s*/,'').toLowerCase()
      if (source && name === 'copy') name = 'copy code'
      const {x,y,width,height} = el.getBoundingClientRect()
      if (!height || boxes[name]) continue
      const style = getComputedStyle(el)
      if (el.tagName === 'H2') {
        // Original h2 includes the number and the dotted rule. The reader
        // puts those decorations outside the semantic heading.
        boxes[name] = {y,height}
      } else if (name === 'copy code' || name === 'hide code') {
        boxes[name] = {x,y,width,height}
        if (!source && name === 'hide code') {
          const frame = el.parentElement.textContent
          if (!frame.includes('╭─') || !frame.includes('[−]') || !frame.includes('▣')) {
            throw Error('Missing Ascii code controls at '+innerWidth+'px')
          }
        }
      } else {
        boxes[name] = {x,y,width,height,size:parseFloat(style.fontSize),ink:style.color}
      }
    }
    // Compare the visible glyphs, independently of the sampler's current frame.
    const meter = root.querySelector('[role=meter][aria-label="Traffic · live sample"]')
    const art = [...root.querySelectorAll('pre,span')].filter(node=>!node.childElementCount)
    const wave = art.find(node=>/^[\u2800-\u28ff]{32}(?:\n[\u2800-\u28ff]{32}){4}$/.test(node.textContent))
    const spark = art.find(node=>/^[▁-█]{32}$/.test(node.textContent))
    for (const [name,el] of Object.entries({wave,spark,meter:source ? meter?.querySelector('pre') : meter})) {
      if (!el) throw Error('Missing Relay station '+name+' in '+location.href)
      const {x,y,width,height} = el.getBoundingClientRect()
      const style = getComputedStyle(el)
      boxes[name] = {x,y,width,height,size:parseFloat(style.fontSize),ink:style.color}
    }
    return boxes
  },source)
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    const pages = await Promise.all([open(browser,original+'ascii/'),open(browser,reader+'#/jaspr')])
    await Promise.all(pages.map((p,i) => select(p,'ascii',i===0)))
    const failures = []
    for (const width of [320,375,768,1160,1440]) {
      const [expected,actual] = await Promise.all(pages.map((p,i) => studies(p,i===0,width)))
      const names = ['banner text','character family','copy art','living illustrations',
        'characters','pointer','copy frame','copy dart','image to text','shading','color',
        'copy image','component laboratory','83 examples','reset','hide code','copy code','relay station','wave','spark','meter']
      for (const name of names) {
        assert.ok(expected[name] && actual[name], width+' missing '+name)
        for (const [key,value] of Object.entries(expected[name])) {
          const got = actual[name][key]
          if (typeof value === 'string' ? got !== value : Math.abs(got-value)>1) {
            failures.push([width,name,key,got,value])
          }
        }
      }
    }
    assert.deepEqual(failures,[])
    console.log('Ascii study controls and section positions match from 320px to 1440px in '+colorScheme)
  } finally { await browser.close() }
}

main().catch(error => { console.error(error); process.exitCode = 1 })
