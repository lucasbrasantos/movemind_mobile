// Optional maintenance check. Requires Node and Playwright; never starts the backend.
const { chromium } = require('playwright');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { pathToFileURL } = require('node:url');
const root = path.resolve(__dirname, '..');
const url = pathToFileURL(path.join(root, 'index.html')).href;
const checks = [];
async function check(name, action) { await action(); checks.push(name); console.log('PASS', name); }
(async () => {
  const browser = await chromium.launch({ headless: true, ...(process.env.MOVEMIND_BROWSER_PATH ? { executablePath: process.env.MOVEMIND_BROWSER_PATH } : { channel: 'msedge' }) });
  try {
    const context = await browser.newContext({ viewport: { width: 1440, height: 1000 }, acceptDownloads: true });
    const page = await context.newPage();
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    await context.route(/^https?:/, route => route.abort());
    await page.goto(url);
    await page.evaluate(() => localStorage.clear());
    await page.reload();
    await page.evaluate(() => document.fonts.ready);
    await check('curation, unique records, six apps and local paths', async () => {
      assert.equal(await page.locator('.card').count(), 8);
      const data = await page.evaluate(() => window.NUTRITION_RESEARCH);
      assert.equal(data.references.length, 21);
      assert.equal(new Set(data.references.map(ref => ref.id)).size, 21);
      assert.equal(new Set(data.references.filter(ref => ref.app !== 'MoveMind').map(ref => ref.app)).size, 6);
      for (const ref of data.references) { assert.ok(data.sources[ref.source]); assert.ok(fs.existsSync(path.resolve(root, ref.image))); }
    });
    await page.screenshot({ path: path.join(__dirname, 'desktop-dark.png') });
    await check('combined filters and recoverable empty state', async () => {
      await page.selectOption('#stage', 'analise'); await page.selectOption('#app', 'Cronometer');
      assert.equal(await page.locator('#empty').isVisible(), true);
      await page.click('#show-all'); assert.equal(await page.locator('.card').count(), 21);
      await page.selectOption('#app', 'MyFitnessPal'); assert.equal(await page.locator('.card').count(), 3);
      await page.click('#reset');
    });
    await check('favorites persist; export contains only selected references', async () => {
      await page.locator('[data-favorite="R01"]').click(); await page.reload();
      assert.equal(await page.locator('#favorite-count').textContent(), '1 favorita');
      const downloaded = page.waitForEvent('download'); await page.click('#export'); const download = await downloaded;
      const content = fs.readFileSync(await download.path(), 'utf8');
      assert.match(content, /R01 — YAZIO/); assert.match(content, /https:\/\/www.yazio.com\/en/); assert.doesNotMatch(content, /## R02/);
      await page.selectOption('#selection', 'favorites'); assert.equal(await page.locator('.card').count(), 1);
    });
    await check('removing filtered favorite preserves focus', async () => {
      await page.locator('[data-favorite="R01"]').click(); assert.equal(await page.locator('.card').count(), 0);
      assert.equal(await page.evaluate(() => document.activeElement.id), 'show-all'); await page.click('#show-all');
    });
    await check('compare across filters with MoveMind; reject third selection', async () => {
      await page.locator('[data-compare="R01"]').click(); await page.selectOption('#selection', 'movemind');
      await page.locator('[data-compare="M01"]').click(); await page.locator('[data-compare="M02"]').click();
      assert.match(await page.locator('#announcement').textContent(), /Já há duas/);
      await page.click('#compare'); assert.equal(await page.locator('.compare-panel').count(), 2);
      assert.match(await page.locator('#viewer-content').textContent(), /YAZIO/); assert.match(await page.locator('#viewer-content').textContent(), /MoveMind/);
      await page.screenshot({ path: path.join(__dirname, 'comparison-desktop.png') });
      await page.keyboard.press('Escape'); assert.equal(await page.evaluate(() => document.activeElement.id), 'compare');
      await page.click('#clear-compare'); assert.equal(await page.locator('#compare').isDisabled(), true);
    });
    await check('zoom; keyboard stays in modal; Escape restores focus', async () => {
      await page.click('#reset'); await page.locator('.card-image[data-open="R13"]').click(); await page.locator('[data-zoom]').click();
      assert.equal(await page.locator('.viewer-figure').evaluate(el => el.classList.contains('zoomed')), true);
      for (let i = 0; i < 12; i++) { await page.keyboard.press('Tab'); assert.equal(await page.evaluate(() => !!document.activeElement.closest('dialog')), true); }
      await page.keyboard.press('Escape'); assert.equal(await page.evaluate(() => document.activeElement.dataset.open), 'R13');
    });
    await check('21 reference images decode without network', async () => {
      const results = await page.evaluate(async () => Promise.all(window.NUTRITION_RESEARCH.references.map(ref => new Promise(resolve => {
        const image = new Image(); image.onload = () => resolve({ id: ref.id, ok: image.naturalWidth > 0 }); image.onerror = () => resolve({ id: ref.id, ok: false }); image.src = ref.image;
      }))));
      assert.ok(results.every(result => result.ok), JSON.stringify(results));
    });
    await check('theme persists; no overflow on desktop, mobile and landscape', async () => {
      await page.click('#theme'); await page.reload(); assert.equal(await page.locator('html').getAttribute('data-theme'), 'light');
      await page.screenshot({ path: path.join(__dirname, 'desktop-light.png') });
      for (const [width, height] of [[320,740],[390,844],[768,1024],[844,390],[1440,1000]]) {
        await page.setViewportSize({width,height});
        assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), `Overflow at ${width}x${height}`);
        assert.ok(await page.locator('#export').evaluate(el => el.getBoundingClientRect().right <= innerWidth));
      }
      await page.setViewportSize({width:390,height:844}); await page.evaluate(() => scrollTo(0,0));
      await page.screenshot({ path: path.join(__dirname, 'mobile-light.png') }); await page.click('#theme');
      await page.screenshot({ path: path.join(__dirname, 'mobile-dark.png') });
      await page.selectOption('#selection', 'all'); await page.locator('.card-image[data-open="R01"]').click();
      await page.screenshot({ path: path.join(__dirname, 'mobile-detail.png') }); await page.keyboard.press('Escape');
    });
    await check('reduced motion and enlarged text', async () => {
      await page.emulateMedia({ reducedMotion: 'reduce' });
      assert.equal(await page.evaluate(() => getComputedStyle(document.documentElement).scrollBehavior), 'auto');
      await page.addStyleTag({ content: 'body{font-size:32px}h3{font-size:30px}button,select{font-size:20px!important}' });
      assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
      await page.screenshot({ path: path.join(__dirname, 'mobile-large-text.png') });
    });
    await check('missing image keeps analysis and source available', async () => {
      await page.evaluate(() => { document.querySelector('.card-image img').src = 'missing-reference.png'; });
      await page.locator('.image-unavailable').first().waitFor(); await page.locator('.card-image').first().click();
      assert.equal(await page.locator('#viewer').isVisible(), true); await page.keyboard.press('Escape');
    });
    await check('blocked storage preserves session selection and export', async () => {
      const isolated = await browser.newContext();
      await isolated.addInitScript(() => { Object.defineProperty(window, 'localStorage', { get() { throw new DOMException('blocked', 'SecurityError'); } }); });
      const p = await isolated.newPage(); await p.goto(url); await p.locator('[data-favorite="R01"]').click();
      assert.equal(await p.locator('#favorite-count').textContent(), '1 favorita');
      assert.match(await p.locator('#storage-note').textContent(), /indisponível/); assert.equal(await p.locator('#export').isEnabled(), true); await isolated.close();
    });
    await check('corrupt storage does not prevent initialization', async () => {
      const isolated = await browser.newContext(); await isolated.addInitScript(() => localStorage.setItem('movemind.nutrition-research.v1', '{broken'));
      const p = await isolated.newPage(); await p.goto(url); assert.equal(await p.locator('.card').count(), 8);
      assert.equal(await p.locator('#favorite-count').textContent(), '0 favoritas'); await isolated.close();
    });
    assert.deepEqual(errors, []);
    fs.writeFileSync(path.join(__dirname, 'results.json'), JSON.stringify({ generatedAt: new Date().toISOString(), browser: await browser.version(), url, checks, pageErrors: errors }, null, 2));
    console.log(`Completed ${checks.length} checks.`); await context.close();
  } finally { await browser.close(); }
})().catch(error => { console.error(error); process.exitCode = 1; });
