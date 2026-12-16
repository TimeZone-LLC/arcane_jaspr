import assert from 'node:assert/strict';
import { mkdir } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { chromium } from 'playwright';

const base = (process.env.ARCANE_DOCS_URL ?? 'http://127.0.0.1:41737').replace(/\/$/, '');
const output = process.env.ARCANE_LAYOUT_SCREENSHOTS;
if (output) await mkdir(output, { recursive: true });
const browser = await chromium.launch({
  headless: true,
  executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE,
});
const page = await browser.newPage({viewport:{width:1440,height:900}});
page.setDefaultTimeout(6500);
const errors = [];
let stage;
page.on('pageerror', e => {
  console.error(stage,page.url(),e.stack);
  errors.push(e.message);
});
page.on('console',m=>{if(m.type()==='error'&&!m.text().includes('net::')) console.log(stage,m.text().slice(0,400))});

await page.route('**/*', route => route.request().url().startsWith(base) ? route.continue() : route.abort());
const active = page.locator('.kb-style-slot-active');
const demo = active.locator('.arcane-demo-preview-scope');
const hero = active.locator('.ascii-observatory');
const sky = hero.locator('.ascii-grid');
async function load(path) {
  stage=path;
  const res = await page.goto(base + path, {waitUntil:'domcontentloaded'});
  assert.ok(res.ok());
  await page.waitForLoadState('networkidle');
  await page.evaluate(() => document.fonts.ready);
}
async function capture(name) {
  if (output) await page.screenshot({path:output+'/'+name+'.png'});
}
async function fits() {
  const sizes = await page.evaluate(() => [document.documentElement.scrollWidth, innerWidth]);
  assert.ok(sizes[0] <= sizes[1]+1, 'horizontal overflow: '+sizes);
}
async function stationary() {
  await page.waitForTimeout(300);
  const before = await sky.textContent();
  await page.waitForTimeout(430);
  assert.equal((await sky.textContent()) === before, true, 'field kept changing');
}
try {
  await load('/ascii/');
  const payload = await page.evaluate(() => ({
    html:performance.getEntriesByType('navigation')[0].decodedBodySize,
    assets:performance.getEntriesByType('resource').filter(r=>r.name.includes('/assets/themes/')).length,
    sheets:[...document.querySelectorAll('link[data-kb-stylesheet-id]')].filter(l=>l.sheet && l.media==='all').length
  }));
  console.log('Initial document and theme files',payload);
  assert.ok(payload.html<1200000 && payload.assets===3 && payload.sheets===2);
  assert.equal(await sky.count(),1);
  assert.equal(await sky.getAttribute('aria-hidden'),'true');
  await sky.locator('.ascii-distant').first().waitFor({state:'attached'});
  for (const selector of ['p', '.ascii-field-content', '.ascii-field-content .ascii-button']) {
    assert.equal(await hero.locator(selector).first().evaluate(
      el => getComputedStyle(el).backgroundColor), 'rgba(0, 0, 0, 0)', selector);
  }
  await hero.dispatchEvent('pointermove',{clientX:125.375,clientY:246.625});
  await hero.locator('.ascii-field-art').dispatchEvent('pointermove',{clientX:125.375,clientY:246.625});
  const frames = await sky.evaluate(async el=>{
    let count=0;
    const observer=new MutationObserver(()=>count++);
    observer.observe(el,{subtree:true,characterData:true,childList:true});
    await new Promise(resolve=>setTimeout(resolve,1200));
    observer.disconnect();
    return count;
  });
  console.log('Nebula updates in 1.2 seconds',frames);
  assert.ok(frames>=5 && frames<=27);
  const interaction = await sky.evaluate(async grid => {
    const planes = Array.from(grid.children);
    const field = grid.parentElement;
    const bounds = field.getBoundingClientRect();
    let updates = 0, mutations = 0;
    const observer = new MutationObserver(records => {
      updates++;
      mutations += records.length;
    });
    observer.observe(grid,{subtree:true,characterData:true,childList:true});
    const start = performance.now();
    await new Promise(resolve => {
      function move(now) {
        const x = .5 + .32 * Math.sin((now - start) / 300);
        field.dispatchEvent(new PointerEvent('pointermove', {
          clientX:bounds.left + bounds.width * x,
          clientY:bounds.top + bounds.height * .25
        }));
        if(now - start < 1200) requestAnimationFrame(move);
        else resolve();
      }
      requestAnimationFrame(move);
    });
    observer.disconnect();
    field.dispatchEvent(new PointerEvent('pointerleave'));
    return {updates, mutations, layers: planes.length,
      stable: planes.every((el,i)=>grid.children[i]===el)};
  });
  console.log('Nebula pointer movement in 1.2 seconds',interaction);
  assert.ok(interaction.stable && interaction.layers === 19);
  assert.ok(interaction.updates > 12 && interaction.mutations <= interaction.updates * interaction.layers);
  const backgrounds = hero.getByRole('combobox',{name:'Background'});
  const names = ['nebula','aurora','tide','rain','terrain','bloom','meteors','blackHole','ocean','cybercity','dna','topography','fireflies','constellations','vortex'];
  assert.deepEqual(await backgrounds.locator('option').evaluateAll(opts=>opts.map(o=>o.value)),names);
  await hero.getByRole('button',{name:'Pause motion'}).click();
  assert.equal(await hero.getByRole('button',{name:'Play motion'}).getAttribute('aria-pressed'),null);
  await stationary();
  const stills = new Set();
  for(const name of names) {
    await backgrounds.selectOption(name);
    await page.waitForTimeout(70);
    const still = await sky.textContent();
    assert.ok(still.trim().length > 0 && !stills.has(still),name);
    stills.add(still);
    await capture('scene-'+name);
  }
  await hero.getByRole('button',{name:'Next background'}).press('Enter');
  await backgrounds.locator('option[value=nebula][selected]').waitFor({state:'attached'});
  assert.equal(await backgrounds.inputValue(),'nebula');
  await hero.getByRole('button',{name:'Previous background'}).press('Space');
  await backgrounds.locator('option[value=vortex][selected]').waitFor({state:'attached'});
  assert.equal(await backgrounds.inputValue(),'vortex');
  await stationary();
  await page.reload({waitUntil:'networkidle'});
  await hero.getByRole('button',{name:'Play motion'}).waitFor();
  await stationary();
  for (const mode of ['light','dark']) {
    if (mode==='dark') await hero.getByText('Dark',{exact:true}).click();
    await page.waitForSelector('#arcane-root.'+mode);
    for (const width of [320,390,768,1440]) {
      await page.setViewportSize({width,height:900});
      await page.evaluate(()=>scrollTo(0,0));
      await page.waitForTimeout(250);
      await fits();
      await capture(mode+'-'+width);
      if(width===320) {
        await backgrounds.selectOption('terrain');
        await fits();
        const bounds = await backgrounds.boundingBox();
        assert.ok(bounds.x >= 0 && bounds.x + bounds.width <= width);
        await backgrounds.selectOption('nebula');
      }
      const align=await hero.evaluate(el=>{
        const probe=document.createElement('span');
        probe.style.cssText='position:absolute;white-space:pre;font:16px ArcaneMono,monospace';
        el.append(probe);
        const sizes=Array.from('0⣿│░╭█✦',c=>{probe.textContent=c.repeat(10);return probe.getBoundingClientRect().width});
        probe.remove();
        return Math.max(...sizes)-Math.min(...sizes);
      });
      assert.ok(align<1,'glyph advance mismatch: '+align);
    }
  }
  await page.evaluate(()=>document.documentElement.style.zoom='200%');
  await fits();
  await capture('zoom-200');
  await page.evaluate(()=>document.documentElement.style.zoom='');
  await hero.getByRole('button',{name:'Play motion'}).click();
  await page.context().grantPermissions(['clipboard-read','clipboard-write']);
  const alphabet=active.locator('#alphabet');
  const entry=alphabet.getByLabel('Banner text',{exact:true});
  const family=alphabet.getByLabel('Character family');
  const copyArt=alphabet.getByRole('button',{name:'Copy art',exact:true});
  const art=alphabet.locator('.ascii-art');
  const illustration=active.getByLabel('Illustration',{exact:true});
  await page.setViewportSize({width:320,height:840});
  await entry.fill('HELLO12345');
  for (const option of await family.locator('option').allTextContents()) {
    await family.selectOption({label:option});
    const label = 'HELLO12345 in ' + option;
    await alphabet.getByRole('img',{name:label,exact:true}).waitFor();
    const {scrollWidth,clientWidth} = await art.evaluate(el => ({
      scrollWidth: el.scrollWidth, clientWidth: el.clientWidth,
    }));
    assert.ok(scrollWidth <= clientWidth + 1, `${label}: ${scrollWidth}px in ${clientWidth}px`);
  }
  await family.selectOption('Braille');
  await alphabet.getByRole('button',{name:'violet'}).click();
  assert.equal(await alphabet.locator('.ascii-swatches [aria-pressed=true]').textContent(),'violet');
  await copyArt.click();
  await alphabet.getByRole('button',{name:'Copied',exact:true}).waitFor();
  const banner=await page.evaluate(()=>navigator.clipboard.readText());
  assert.equal(banner,await art.textContent());
  assert.equal(banner.split('\n').length,7);
  assert.match(banner,/[⠁-⣿]/);
  await entry.fill('A?');
  await alphabet.getByText('Use A–Z, numbers or spaces.').waitFor();
  assert.ok(await copyArt.isDisabled());
  await entry.fill('');
  assert.ok(await copyArt.isDisabled());
  await entry.fill('Hello');
  await art.waitFor();
  await capture('lettering');
  await illustration.selectOption('terrain');
  await page.setViewportSize({width:1440,height:900});
  const effects=active.locator('.ascii-effects .ascii-button');
  assert.equal(await effects.count(),23);
  for(const name of ['rain','bloom','ripple','trace']) {
    const button=active.locator('.ascii-effects').getByRole('button',{name,exact:true});
    await button.click();
    await active.locator('.ascii-effects .ascii-button[aria-pressed=true]').getByText(name,{exact:true}).waitFor();
  }
  await page.setViewportSize({width:320,height:840});
  assert.equal(await illustration.inputValue(),'trace');
  await page.setViewportSize({width:1440,height:900});
  const palette = active.locator('.kb-topbar .kb-palette-select');
  const strength = active.getByRole('slider',{name:'Interaction strength'});
  const intensity = active.getByRole('slider',{name:'Motion intensity'});
  await intensity.press('Home');
  await page.waitForSelector('html[data-ascii-intensity=gentle]');
  assert.equal(await page.evaluate(()=>localStorage.getItem('ascii-intensity')), '0.1');
  assert.equal(await intensity.getAttribute('aria-valuetext'),'10%');
  await intensity.press('End');
  assert.equal(await intensity.getAttribute('aria-valuetext'),'100%');
  await page.waitForSelector('html[data-ascii-intensity=normal]');
  await strength.press('Home');
  assert.equal(Number(await strength.getAttribute('aria-valuenow')),0);
  assert.equal(await strength.getAttribute('aria-valuetext'),'0%');
  await strength.press('End');
  // Switching colors must leave the layout rules mounted in WebKit.
  assert.ok(await page.evaluate(() => {
    const shared = document.getElementById('arcane-kb-styles').sheet;
    const color = document.getElementById('arcane-component-styles-ascii-original').sheet;
    return [...shared.cssRules].some(r=>r.cssText.includes('.ascii-observatory')) &&
      ![...color.cssRules].some(r=>r.cssText.includes(':has('));
  }));
  await palette.selectOption('phosphor');
  await hero.getByText(/PHOSPHOR GREEN/).waitFor();
  await page.setViewportSize({width:1153,height:850});
  assert.ok(await active.locator('.kb-topbar .kb-style-switcher').evaluate(el=>el.offsetHeight<=56));
  await page.setViewportSize({width:320,height:850});
  await active.locator('.kb-hamburger').click();
  const mobilePalette = active.locator('.kb-sidebar.open .kb-palette-select');
  await mobilePalette.waitFor();
  assert.ok(await mobilePalette.evaluate(el=>{
    const style = getComputedStyle(el);
    const ctx = document.createElement('canvas').getContext('2d');
    ctx.font = style.fontSize+' '+style.fontFamily;
    return el.clientWidth - parseFloat(style.paddingLeft) - parseFloat(style.paddingRight)
      >= ctx.measureText(el.selectedOptions[0].label).width - 1;
  }),'palette name is truncated');
  await active.locator('.kb-hamburger').click();
  await page.setViewportSize({width:1440,height:900});
  await palette.selectOption('deepOcean');
  await hero.getByText(/DEEP OCEAN/).waitFor();
  await active.getByLabel('Pointer',{exact:true}).selectOption('disperse');
  await active.getByLabel('Characters',{exact:true}).selectOption('binary');
  await active.getByRole('button',{name:'Copy Dart',exact:true}).click();
  const config = await page.evaluate(()=>navigator.clipboard.readText());
  for (const token of ['AsciiScheme.deepOcean','AsciiEffect.trace','AsciiInteraction.disperse','AsciiGlyphs.binary']) {
    assert.ok(config.includes(token),token);
  }
  await active.getByRole('button',{name:'Copy frame',exact:true}).click();
  const frame = await page.evaluate(()=>navigator.clipboard.readText());
  assert.ok(frame.trim() && frame.split('\n').length >= 18);
  await palette.selectOption('original');
  await hero.getByText(/DEEP SPACE/).waitFor();
  const study = active.locator('#image-study');
  const file = study.getByLabel('Choose image');
  const picture = study.getByRole('img');
  const sample = await picture.textContent();
  await file.setInputFiles({name:'broken.png',mimeType:'image/png',buffer:Buffer.from('broken')});
  await study.getByRole('alert').waitFor();
  assert.equal(await picture.textContent(),sample);
  await file.setInputFiles({name:'scene.png',mimeType:'image/png',buffer:await hero.screenshot()});
  await study.getByRole('img',{name:'Your image drawn in characters'}).waitFor();
  await study.getByLabel('Shading').selectOption('Dots');
  await study.getByLabel('Color',{exact:true}).selectOption('Source');
  await study.getByRole('slider',{name:'Columns'}).press('Home');
  await study.getByRole('button',{name:'Invert'}).click();
  const converted = await picture.textContent();
  assert.equal(converted.split('\n')[0].length,24);
  assert.match(converted,/[⠁-⣿]/);
  await study.getByRole('button',{name:'Copy image'}).click();
  assert.equal(await page.evaluate(()=>navigator.clipboard.readText()),converted);
  await study.getByRole('button',{name:'Restore sample'}).click();
  await study.getByRole('img',{name:'A ringed planet drawn in characters'}).waitFor();
  assert.equal(await study.getByRole('alert').count(),0);
  await hero.getByText('Components',{exact:true}).click();
  await stationary();
  const lab=active.locator('#component-lab');
  const picker=lab.locator('select').first();
  const examples=await picker.locator('option').evaluateAll(nodes=>nodes.map(n=>n.value).filter(Boolean));
  assert.ok(examples.length>70);
  await demo.getByText('Clicked 0',{exact:true}).first().click();
  await demo.getByText('Clicked 1',{exact:true}).first().waitFor();
  await lab.getByRole('button',{name:'Copy',exact:true}).click();
  await lab.getByRole('button',{name:'Copied',exact:true}).waitFor();
  const snippet=await page.evaluate(()=>navigator.clipboard.readText());
  assert.equal(snippet,await lab.locator('.arcane-demo-code code').textContent());
  await lab.getByText('Hide code',{exact:true}).click();
  await lab.locator('.arcane-demo-code').waitFor({state:'hidden'});
  await lab.getByText('View code',{exact:true}).click();
  await lab.locator('.arcane-demo-code').waitFor();
  await demo.getByRole('button',{name:'Outline',exact:true}).click();
  await lab.getByText('Outline selected.',{exact:true}).waitFor();
  await page.addScriptTag({path:createRequire(import.meta.url).resolve('axe-core/axe.min.js')});
  const violations = [];
  async function checkAccessibility(region, name) {
    const issues = await region.evaluate(async element => {
      const result = await axe.run(element,{
        runOnly:{type:'tag',values:['wcag2a','wcag2aa','wcag21a','wcag21aa']},
      });
      return result.violations.map(v=>[v.id,v.nodes.map(n=>n.target)]);
    });
    if (issues.length) violations.push([name,issues]);
  }
  await checkAccessibility(active,'showcase');
  for(const key of examples) {
    stage=key;
    await picker.selectOption(key);
    await lab.locator('.arcane-demo-widget-meta').getByText('Component: '+key,{exact:true}).waitFor({state:'attached'});
    assert.ok(await demo.locator('>*').count(),key);
    await checkAccessibility(lab.locator('[data-ascii-demo="'+key+'"]'),key);
    if (key==='dropdown-menu') {
      const trigger = demo.getByRole('button',{name:'Open menu'});
      await trigger.press('Enter');
      await demo.getByRole('menu').waitFor();
      assert.equal(await trigger.getAttribute('aria-expanded'),'true');
      await page.keyboard.press('Escape');
      await demo.getByRole('menu').waitFor({state:'hidden'});
      assert.equal(await trigger.getAttribute('aria-expanded'),'false');
    }
    if (key==='checkbox') assert.ok(await demo.getByRole('checkbox',{name:'Unavailable option'}).isDisabled());
    if (key==='empty') await demo.getByRole('heading',{name:'No results found'}).waitFor();
    if (key==='spinner') await demo.getByRole('status',{name:'Loading'}).waitFor();
    if (key==='scroll-area') {
      await picker.focus();
      await page.keyboard.press('Tab');
      const scroll = demo.locator('.ascii-scroll-area').first();
      await scroll.focus();
      assert.ok(await scroll.evaluate(el=>el.matches(':focus-visible') && getComputedStyle(el).outlineStyle!=='none'));
    }
    if (['select','checkbox','radio-group','toggle-switch','slider','progress','table','calendar','pricing-card','chart','tabs','alert'].includes(key)) {
      await demo.evaluate(e=>e.scrollIntoView({block:'center'}));
      await capture('lab-'+key);
    }
  }
  assert.deepEqual(violations,[]);
  console.log('Examples rendered',examples.length);
  for (const width of [320,360,768]) {
    await page.setViewportSize({width,height:850});
    for (const key of examples) {
      stage=key+' at '+width;
      await picker.selectOption(key);
      const preview = lab.locator('[data-ascii-demo="'+key+'"]');
      await preview.waitFor();
      const excess=await preview.evaluate(el=>el.scrollWidth-el.clientWidth);
      assert.ok(excess<=1,stage+' overflow: '+excess);
      await fits();
      if(key==='chart') assert.ok(await preview.locator('.ascii-chart').evaluate(el=>el.clientWidth>180));
      if(key==='flexi-cards') {
        await preview.getByRole('button',{name:'Structure'}).first().press('Enter');
        await preview.getByText('Structure selected',{exact:true}).waitFor();
      }
      if(key==='gutter') {
        assert.ok(await preview.locator('.ascii-separator').evaluate(el=>getComputedStyle(el).color!=='rgba(0, 0, 0, 0)'));
      }
      if(key==='input-group') {
        await preview.getByRole('textbox',{name:'Search'}).fill('button');
        await preview.getByRole('button',{name:'Go'}).click();
        await lab.locator('.arcane-demo-feedback').getByText(/button-group/).waitFor();
      }
    }
    console.log('All examples fit at',width);
  }
  await page.setViewportSize({width:1440,height:900});
  await picker.selectOption('checkbox');
  const box=demo.locator('[role=checkbox]:not([aria-disabled=true])').first();
  const checked=await box.getAttribute('aria-checked');
  await box.press('Space');
  assert.notEqual(await box.getAttribute('aria-checked'),checked);
  await active.getByLabel('Station name',{exact:true}).fill('Vega');
  await active.getByText('Rename',{exact:true}).click();
  const dialog=active.getByRole('dialog');
  await dialog.waitFor();
  await page.waitForTimeout(450);
  await capture('dialog');
  await page.keyboard.press('Escape');
  await dialog.waitFor({state:'hidden'});
  await active.getByText('Rename',{exact:true}).click();
  await dialog.getByText('Confirm',{exact:true}).click();
  await active.getByText('●  Vega online',{exact:true}).waitFor();
  await active.getByText('Latency',{exact:true}).click();
  await active.getByText('42 ms median',{exact:true}).waitFor();
  await active.getByRole('meter',{name:'Latency · live sample'}).waitFor();
  await capture('dashboard');
  const copy=active.locator('.prose .copy-code-btn').last();
  await copy.click();
  const text=await page.evaluate(()=>navigator.clipboard.readText());
  assert.match(text,/AsciiStylesheet/);
  assert.doesNotMatch(text,/[⠁-⣿]/);
  const docsLink=active.getByRole('link',{name:'Read the docs',exact:true});
  for (const link of await active.locator('.prose a[href^="/"]').all()) {
    assert.ok((await link.evaluate(a=>a.href)).startsWith(base+'/'));
  }
  await page.evaluate(() => {
    new MutationObserver(records => {
      for (const record of records) for (const node of record.addedNodes) {
        if (node.classList?.contains('ascii-page-veil') && node.getAttribute('aria-hidden')==='true'
            && getComputedStyle(node).pointerEvents==='none') {
          sessionStorage.setItem('observed-transition','true');
        }
      }
    }).observe(document.querySelector('#arcane-root'),{childList:true});
  });
  await docsLink.click();
  await page.waitForURL(base+'/docs/');
  await page.waitForLoadState('networkidle');
  await fits();
  assert.equal(await page.evaluate(()=>sessionStorage.getItem('observed-transition')),'true');
  assert.equal(await page.locator('.ascii-page-veil').count(),0);
  await capture('docs');
  await page.setViewportSize({width:320,height:820});
  await fits();
  await active.locator('.kb-hamburger').click();
  await active.locator('.kb-sidebar .sidebar-link').first().waitFor();
  const sidebar=active.locator('.kb-sidebar.open');
  const bounds=await sidebar.boundingBox();
  assert.ok(Math.abs(bounds.y+bounds.height-820)<1,'mobile menu leaves a gap');
  await capture('docs-mobile');
  for (const [route,label,content] of [
    ['navigation-menu','Products','Templates'],
    ['tooltip','Hover target','This is a tooltip'],
    ['hover-card','Hover card','A lightweight profile or preview.'],
  ]) {
    await page.mouse.move(0,0);
    await load('/docs/components/'+route+'/');
    await demo.getByText(label,{exact:true}).hover();
    const target=demo.getByText(content,{exact:true});
    await target.waitFor();
    await page.waitForTimeout(300);
    assert.ok(await target.evaluate(el=>{
      // The center of a multiline span can fall in the gap between lines.
      const lines=[...el.getClientRects()];
      return lines.length>0 && lines.every(b=>
        el.contains(document.elementFromPoint(b.x+b.width/2,b.y+b.height/2)));
    }),route+' content is clipped');
    await fits();
  }
  await page.setViewportSize({width:1440,height:900});
  await load('/docs/concepts/tokens/');
  const article = active.locator('.kb-article-panel');
  const index = active.locator('.ascii-index');
  const motion = active.locator('.kb-topbar .ascii-motion-toggle');
  await motion.click();
  await page.waitForSelector('html[data-ascii-motion=off]');
  assert.equal(await motion.getAttribute('aria-label'),'Play motion');
  assert.equal(await motion.getAttribute('aria-pressed'),null);
  assert.equal(await active.locator('.arcane-demo-meta').evaluate(
    el => getComputedStyle(el, '::before').animationName), 'none');
  await motion.click();
  await page.waitForSelector('html[data-ascii-motion=on]');
  for (const width of [2500, 1440, 1024, 768, 390, 320]) {
    await page.setViewportSize({width, height: 900});
    await page.waitForTimeout(200);
    await fits();
    const layout = await article.boundingBox();
    if (width <= 768) {
      assert.ok(layout.width >= width * .85, 'index squeezed the article at '+width);
      assert.equal(await index.evaluate(el => el.open), false);
    }
    if (width === 2500) {
      const sidebar = await active.locator('.kb-sidebar').boundingBox();
      assert.ok(layout.x - (sidebar.x + sidebar.width) < 64);
    }
    await capture('tokens-'+width);
  }
  const token = article.locator('.prose tbody td').first();
  assert.equal(await token.getAttribute('data-ascii-column'), 'Token');
  assert.equal(await token.evaluate(el => getComputedStyle(el).display), 'block');
  await index.locator('summary').press('Enter');
  await index.locator('a').first().waitFor();
  await index.locator('summary').click();
  assert.equal(await index.evaluate(el => el.open), false);
  await page.setViewportSize({width:1440,height:900});
  await index.locator('a').first().waitFor();
  await index.locator('a').first().click();
  await page.waitForFunction(()=>location.hash.length>1);
  assert.ok(page.url().startsWith(base+'/docs/concepts/tokens'));
  assert.ok(await active.locator('.prose h1').first().evaluate(
    el => getComputedStyle(el).fontFamily.includes('ArcaneCells')));
  for (const selector of ['.toc', '.arcane-demo-preview-scope', '.ascii-button', '.sidebar-summary']) {
    assert.equal(await active.locator(selector).first().evaluate(
      el => getComputedStyle(el).backgroundColor), 'rgba(0, 0, 0, 0)', selector);
  }
  const code = active.locator('.arcane-demo-code code');
  assert.equal(await code.isVisible(),false);
  // The Clipboard API may be unavailable outside a secure browsing context.
  await page.evaluate(()=>Object.defineProperty(navigator,'clipboard',{value:undefined}));
  await active.locator('.arcane-demo-code-label').getByRole('button',{name:'Copy',exact:true}).click();
  await active.getByRole('button',{name:'Select text to copy',exact:true}).waitFor();
  await code.waitFor();
  await active.getByText('Hide code',{exact:true}).click();
  await active.getByText('View code',{exact:true}).click();
  await code.waitFor();
  assert.ok((await code.getAttribute('data-lines')).startsWith('01'));
  assert.ok((await code.textContent()).startsWith('ArcaneBox('));
  await load('/docs/components/button/');
  for(const [style,button] of [['neucomic','neubrutalism'],['neubrutalism','neubrutalism'],['minimalism','arcane'],['win95','win95'],['neon','neon'],['shadcn','arcane'],['ascii','ascii']]){
    await active.locator('select[data-kb-stylesheet-select]').first().selectOption(style);
    await page.waitForSelector('#arcane-root.kb-style-'+style);
    await page.waitForFunction(id=>{
      const sheets=[...document.querySelectorAll('link[data-kb-stylesheet-id][media=all]')];
      return sheets.length===2 && sheets.every(s=>s.sheet && s.dataset.kbStylesheetId===id);
    },style);
    await demo.locator('.'+button+'-button').first().waitFor();
    assert.equal(await page.locator('#arcane-root.neucomic').count(),Number(style==='neucomic'));
    await capture('theme-'+style);
  }
  const palettes=await page.locator('link[id^="arcane-theme-vars-"]').evaluateAll(
    links=>links.map(l=>[l.dataset.kbStylesheetId,l.dataset.kbPaletteId]));
  assert.ok(palettes.length>=33);
  for(const [style,palette] of palettes) {
    await page.evaluate(([s,p])=>localStorage.setItem('arcane-palette-id-'+s,p),[style,palette]);
    await active.locator('select[data-kb-stylesheet-select]').first().selectOption(style);
    await page.waitForFunction(([s,p])=>{
      const sheets=[...document.querySelectorAll('link[data-kb-stylesheet-id][media=all]')];
      return sheets.length===2 && sheets.every(l=>l.sheet?.cssRules.length &&
        l.dataset.kbStylesheetId===s && l.dataset.kbPaletteId===p);
    },[style,palette]);
  }
  console.log('Palettes loaded',palettes.length);
  await load('/minimalism/');
  await active.locator('.minimalism-workbench').waitFor();
  assert.equal(await active.getAttribute('data-kb-style-slot'),'minimalism');
  await page.emulateMedia({reducedMotion:'reduce'});
  await load('/ascii/');
  await hero.getByRole('button',{name:'Reduced motion'}).waitFor();
  await backgrounds.selectOption('rain');
  await hero.locator('.ascii-field-art').dispatchEvent('pointermove',{clientX:310,clientY:240});
  await stationary();
  assert.deepEqual(errors,[]);
  console.log('All Ascii browser checks passed');
} finally {
  await browser.close();
}
