const fs = require('fs');
const path = require('path');
const assert = require('assert/strict');
const { pathToFileURL } = require('url');
const { chromium } = require(
  path.join(process.env.USERPROFILE, '.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright')
);

async function renderSvgToPng(browser, svgPath, pngPath) {
  const page = await browser.newPage({ viewport: { width: 3000, height: 3000 }, deviceScaleFactor: 1 });
  const errs = [];
  page.on('pageerror', e => errs.push(e.message));
  page.on('console', msg => { if (msg.type() === 'error') errs.push(msg.text()); });
  await page.goto(pathToFileURL(svgPath).href, { waitUntil: 'load' });
  await page.evaluate(() => document.fonts ? document.fonts.ready : Promise.resolve());
  const box = await page.locator('svg').boundingBox();
  assert.ok(box && Math.round(box.width) === 3000 && Math.round(box.height) === 3000,
    `Expected 3000x3000 SVG box for ${path.basename(svgPath)}, got ${JSON.stringify(box)}`);
  await page.locator('svg').screenshot({ path: pngPath });
  assert.deepEqual(errs, [], `Errors rendering ${svgPath}`);
  await page.close();
}

(async () => {
  const outDir = path.resolve('docs/design/worldbuilding');
  const job30PinsPath = path.resolve('docs/design/job30/route-pins.json');
  const atlasPath = path.join(outDir, 'crown_ridges_worldbuilding_atlas.html');

  const browser = await chromium.launch({
    executablePath: 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
    headless: true,
  });

  // 1. Render 3000x3000 PNGs from SVGs
  await renderSvgToPng(browser, path.join(outDir, 'crown_ridges_clean_base.svg'), path.join(outDir, 'crown_ridges_clean_base.png'));
  await renderSvgToPng(browser, path.join(outDir, 'crown_ridges_full_reference.svg'), path.join(outDir, 'crown_ridges_full_reference.png'));
  console.log('Rendered both 3000x3000 PNGs cleanly.');

  // 2. Verify Interactive HTML Atlas
  const page = await browser.newPage({ viewport: { width: 1560, height: 1120 }, deviceScaleFactor: 1 });
  const errors = [];
  page.on('pageerror', e => errors.push('pageerror: ' + e.message));
  page.on('console', msg => { if (msg.type() === 'error') errors.push('console.error: ' + msg.text()); });

  await page.goto(pathToFileURL(atlasPath).href, { waitUntil: 'load' });
  const loc = (s, opts) => page.locator(s, opts);

  // Verify initial 4 Job 30 pins loaded
  assert.equal(await loc('#noteList li').count(), 4);

  // Verify ALL layer toggle checkboxes
  const chks = await loc('[data-layer]').all();
  assert.ok(chks.length >= 23, `Expected >=23 layer toggles, got ${chks.length}`);
  for (const chk of chks) {
    const id = await chk.getAttribute('data-layer');
    const start = await chk.isChecked();
    await chk.setChecked(!start);
    const visAfter = await loc('#' + id).evaluate(e => getComputedStyle(e).display !== 'none');
    assert.equal(visAfter, !start, `Layer ${id} failed toggle to ${!start}`);
    await chk.setChecked(start);
    const visBack = await loc('#' + id).evaluate(e => getComputedStyle(e).display !== 'none');
    assert.equal(visBack, start, `Layer ${id} failed toggle back to ${start}`);
  }
  console.log(`Verified all ${chks.length} layer toggles.`);

  // Verify site click inspection works on new layers (band, active shrine, glassfin)
  await loc('#bands .mark').first().click();
  const bandSiteText = await loc('#site').textContent();
  assert.ok(bandSiteText.includes('Wild Band') && bandSiteText.includes('members'), `Unexpected band #site text: ${bandSiteText}`);
  await loc('#glassfin .mark').first().click();
  const glassfinText = await loc('#site').textContent();
  assert.ok(glassfinText.includes('Glassfin'), `Unexpected glassfin #site text: ${glassfinText}`);

  // Delete initial 4 pins so we test clean creation + round-trip
  for (let i = 0; i < 4; i++) {
    await loc('#noteList button').first().click();
    await loc('#del').click();
  }
  assert.equal(await loc('#noteList li').count(), 0);

  const mapBox = await loc('#world').boundingBox();
  const clickAtSvg = async (sx, sy) => {
    const cx = mapBox.x + (sx / 1000) * mapBox.width;
    const cy = mapBox.y + (sy / 1000) * mapBox.height;
    await page.mouse.click(cx, cy);
  };

  // A. Create Point Pin (Wild Tribespeople)
  await loc('#add').click();
  await clickAtSvg(420, 360);
  await loc('#nt').fill('Forest Ambush Scout');
  await loc('#nc').selectOption('Wild Tribespeople');
  await loc('#nd').fill('Watch ridge approach near river crossing');
  await loc('#save').click();
  assert.equal(await loc('#noteList li').count(), 1);

  // B. Create Polyline Path (Route Unit / Migration)
  await loc('#addPath').click();
  await clickAtSvg(300, 420);
  await clickAtSvg(450, 450);
  await clickAtSvg(610, 520);
  await loc('#finishPath').click();
  await loc('#nt').fill('Mammoth Seasonal Migration');
  await loc('#nc').selectOption('Route Unit / Migration');
  await loc('#nd').fill('Valley to Shore summer corridor');
  await loc('#save').click();
  assert.equal(await loc('#noteList li').count(), 2);

  // C. Create Radius Zone (Ambush, 185 m)
  await loc('#addZone').click();
  await clickAtSvg(716.8, 698.9);
  await loc('#nt').fill('Splitstone Chokepoint');
  await loc('#nc').selectOption('Ambush');
  await loc('#nr').fill('185');
  await loc('#nd').fill('185 m ambush pocket at canyon mouth');
  await loc('#save').click();
  assert.equal(await loc('#noteList li').count(), 3);

  // Check SVG rendering of pin, path, and zone
  assert.equal(await loc('#pins [data-pin]').count(), 3);
  assert.equal(await loc('#pins polyline').count(), 2); // casing + colored stroke
  assert.equal(await loc('#pins circle').count(), 5);   // 3 path vertices + 2 zone circles (radius + center)

  // D. Export JSON & verify schema + world coords
  const dl1 = page.waitForEvent('download');
  await loc('#export').click();
  const exportPath = await (await dl1).path();
  const exported = JSON.parse(fs.readFileSync(exportPath, 'utf8'));
  assert.equal(exported.format, 'christ-fallow-map-pins-v1');
  assert.equal(exported.pins.length, 1);
  assert.equal(exported.paths.length, 1);
  assert.equal(exported.zones.length, 1);
  assert.equal(exported.paths[0].points.length, 3);
  assert.equal(exported.zones[0].radius_m, 185);
  assert.ok(Math.abs(exported.pins[0].world_x_m - (420 * 6 - 3000)) < 15, 'Pin world_x_m near clicked SVG');

  // E. Clear, re-import exported JSON + Job 30 route-pins.json + synthetic legacy 87b6bb7 JSON
  for (let i = 0; i < 3; i++) {
    await loc('#noteList button').first().click();
    await loc('#del').click();
  }
  assert.equal(await loc('#noteList li').count(), 0);

  await loc('#file').setInputFiles(exportPath);
  await page.waitForFunction(() => document.querySelectorAll('#noteList li').length === 3);

  await loc('#file').setInputFiles(job30PinsPath);
  await page.waitForFunction(() => document.querySelectorAll('#noteList li').length === 7);

  const legacy = {
    format: 'christ-fallow-map-pins-v1',
    layout: 'crown_ridges',
    revision: '87b6bb7',
    pins: [{ id: 'legacy-rt', title: 'Legacy v1 pin', x: 123.456, y: 876.543, world_x_m: -2259, world_z_m: 2259, category: 'Add', note: 'legacy note' }]
  };
  await loc('#file').setInputFiles({ name: 'legacy.json', mimeType: 'application/json', buffer: Buffer.from(JSON.stringify(legacy)) });
  await page.waitForFunction(() => document.querySelectorAll('#noteList li').length === 8);

  // Verify persistence across reload + second export round-trip
  await page.reload({ waitUntil: 'load' });
  assert.equal(await loc('#noteList li').count(), 8);

  const dl2 = page.waitForEvent('download');
  await loc('#export').click();
  const roundtrip = JSON.parse(fs.readFileSync(await (await dl2).path(), 'utf8'));
  assert.equal(roundtrip.pins.length, 6);  // 1 created + 4 Job 30 + 1 legacy
  assert.equal(roundtrip.paths.length, 1);
  assert.equal(roundtrip.zones.length, 1);
  const legOut = roundtrip.pins.find(q => q.id === 'legacy-rt');
  assert.equal(legOut.world_x_m, -2259);
  assert.equal(legOut.world_z_m, 2259);
  assert.equal(legOut.x, 123.456);
  assert.equal(legOut.y, 876.543);

  const routePins = JSON.parse(fs.readFileSync(job30PinsPath, 'utf8'));
  for (const rp of routePins.pins) {
    const actual = roundtrip.pins.find(q => q.id === rp.id);
    for (const k of ['x', 'y', 'world_x_m', 'world_z_m', 'title', 'category', 'note']) {
      assert.equal(actual[k], rp[k]);
    }
  }

  // Test editing an existing zone & path
  await loc('#noteList button', { hasText: 'Splitstone Chokepoint' }).click();
  await loc('#nr').fill('210');
  await loc('#nc').selectOption('Flying Wildlife');
  await loc('#save').click();
  const dl3 = page.waitForEvent('download');
  await loc('#export').click();
  const edited = JSON.parse(fs.readFileSync(await (await dl3).path(), 'utf8'));
  assert.equal(edited.zones[0].radius_m, 210);
  assert.equal(edited.zones[0].category, 'Flying Wildlife');

  assert.deepEqual(errors, []);
  console.log('HTML atlas interactive verification PASSED: 0 console/page errors, all layers & pin/path/zone + legacy v1 JSON round-trips verified.');
  await browser.close();
})().catch(e => {
  console.error(e);
  process.exit(1);
});
