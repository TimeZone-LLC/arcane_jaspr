import assert from 'node:assert/strict';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { chromium } from 'playwright';

const base = (process.env.ARCANE_DOCS_URL ?? 'http://127.0.0.1:41737').replace(/\/$/, '');
const update = process.argv.includes('--update');
const directory = new URL('./ascii-snapshots/', import.meta.url);
if (update) await mkdir(directory, {recursive:true});
const browser = await chromium.launch({executablePath:process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE});

// Average small blocks of pixels so differences in font rasterization across
// hosts don't obscure changes to the composition, glyph density or palette.
async function check(page, locator, name) {
  const path = new URL(name+'.png', directory);
  const screenshot = await locator.screenshot({animations:'disabled',caret:'hide'});
  const expected = update ? null : (await readFile(path)).toString('base64');
  const result = await page.evaluate(async ([actual, expected]) => {
    const decode = data => createImageBitmap(new Blob([Uint8Array.from(atob(data), c=>c.charCodeAt(0))]));
    const image = await decode(actual);
    const canvas = document.createElement('canvas');
    canvas.width = Math.round(image.width / 10);
    canvas.height = Math.round(image.height / 10);
    const ctx = canvas.getContext('2d');
    ctx.imageSmoothingQuality = 'high';
    ctx.drawImage(image,0,0,canvas.width,canvas.height);
    if (!expected) return {png:canvas.toDataURL().split(',')[1]};
    const reference = await decode(expected);
    if (Math.abs(reference.width-canvas.width)>1 || Math.abs(reference.height-canvas.height)>1) {
      return {dimensions:[reference.width,reference.height,canvas.width,canvas.height]};
    }
    const pixels = () => ctx.getImageData(0,0,canvas.width,canvas.height).data;
    const a = pixels();
    ctx.drawImage(reference,0,0,canvas.width,canvas.height);
    const b = pixels();
    let changed=0, sum=0;
    for (let i=0;i<a.length;i+=4) {
      const delta = (Math.abs(a[i]-b[i])+Math.abs(a[i+1]-b[i+1])+Math.abs(a[i+2]-b[i+2]))/3;
      if (delta>26) changed++;
      sum+=delta;
    }
    return {mean:sum/(a.length/4),changed:changed/(a.length/4)};
  }, [screenshot.toString('base64'),expected]);
  if (update) return writeFile(path,Buffer.from(result.png,'base64'));
  console.log(name, result);
  if (!(result.mean < 4 && result.changed < .025)) {
    await writeFile(name+'-actual.png',screenshot);
    assert.fail(name+' changed. Inspect '+name+'-actual.png before running npm run update:ascii.');
  }
}

try {
  for (const [width,mode,scene] of [[1440,'dark','nebula'],[390,'light','cybercity']]) {
    const page = await browser.newPage({viewport:{width,height:900},reducedMotion:'reduce'});
    await page.route('**/*', route => route.request().url().startsWith(base) ? route.continue() : route.abort());
    await page.addInitScript(mode => {
      localStorage.setItem('arcane-theme-mode',mode);
      localStorage.setItem('ascii-motion','off');
    },mode);
    await page.goto(base+'/ascii/',{waitUntil:'networkidle'});
    await page.evaluate(()=>document.fonts.ready);
    const active = page.locator('#arcane-root.'+mode+' .kb-style-slot-active');
    await active.getByLabel('Background',{exact:true}).selectOption(scene);
    await page.evaluate(()=>document.activeElement.blur());
    await page.mouse.move(0,0);
    await check(page, active.locator('.ascii-observatory'),scene+'-'+mode);
    // Sticky chrome can otherwise cover the middle of a tall locator capture.
    await page.addStyleTag({content:'.kb-topbar{visibility:hidden!important}'});
    await check(page,active.locator('#alphabet'),'banner-'+mode);
    await check(page,active.locator('.ascii-image'),'planet-'+mode);
    await check(page,active.locator('.ascii-signal-plot'),'signal-'+mode);
    await page.close();
  }
} finally {
  await browser.close();
}
