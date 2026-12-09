// Renders every SVG in a folder to a PNG of the same name (transparent background), with the kit's fonts.
// Usage: node render.js <svg folder> <png folder>
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
(async () => {
  const [src, out] = process.argv.slice(2);
  const only = process.argv[4];
  const fonts = path.join(__dirname, 'fonts');
  const face = (n, f) => `@font-face{font-family:'${n}';font-weight:400 800;src:url('data:font/ttf;base64,${fs.readFileSync(path.join(fonts, f)).toString('base64')}')}`;
  const css = face('Titan One', 'TitanOne-Regular.ttf') + face('Baloo 2', 'Baloo2.ttf') + 'html,body{margin:0;background:transparent}svg{display:block}';
  const browser = await chromium.launch();
  const page = await browser.newPage();
  for (const f of fs.readdirSync(src).filter(f => f.endsWith('.svg') && (!only || f.includes(only)))) {
    const svg = fs.readFileSync(path.join(src, f), 'utf8');
    const m = svg.match(/width="(\d+)" height="(\d+)"/);
    await page.setViewportSize({ width: +m[1], height: +m[2] });
    await page.setContent(`<style>${css}</style>${svg}`);
    await page.evaluate(async () => { await document.fonts.load("800 20px 'Baloo 2'"); await document.fonts.load("20px 'Titan One'"); await document.fonts.ready; });
    await page.screenshot({ path: path.join(out, f.replace('.svg', '.png')), omitBackground: true });
  }
  await browser.close();
})();
