import assert from 'node:assert/strict';
import { test } from 'node:test';
import { pathToFileURL } from 'node:url';
import { chromium } from 'playwright-core';

test('offline room inspection loads every room and its collision overlay', async (t) => {
  const browser = await chromium.launch({ channel: process.env.BROWSER_CHANNEL || 'chrome' });
  t.after(() => browser.close());
  const page = await browser.newPage({ viewport: { width: 1480, height: 830 } });
  const errors = [];
  page.on('pageerror', (error) => errors.push(error.message));
  await page.goto(pathToFileURL('dist/NeonHarbor-Rooms.html').href);
  await page.waitForFunction(() => document.querySelector('#detail').textContent);
  const canvas = page.locator('canvas');
  const box = await canvas.boundingBox();
  await canvas.click({ position: { x: (120 * box.width) / 1440, y: (151 * box.height) / 320 } });
  assert.match(await page.textContent('#detail'), /obj_street_door.*x 120.*y 174/);
  const count = await page.evaluate(async () => {
    for (let i = 0; i < rooms.length; i++) {
      await show(i);
      const room = rooms[i];
      if (!hits.length || !ctx.getImageData(100, 100, 1, 1).data[3]) throw Error(room.name);
      for (const hit of hits) {
        if (!hit.image.naturalWidth || !hit.image.naturalHeight) throw Error(hit.obj.name);
      }
      const toggle = [...document.querySelectorAll('.layers label')]
        .find((node) => node.textContent.startsWith('Collisions'))
        .querySelector('input');
      const before = hits.length;
      toggle.click();
      if (hits.length === before) throw Error('Collision toggle failed ' + room.name);
      toggle.click();
    }
    return rooms.length;
  });
  assert.equal(count, 113);
  await page.selectOption('#district', { label: 'Central Station' });
  await page.selectOption('#place', { label: '03 · 1F · Central Station' });
  await page.keyboard.press('ArrowRight');
  assert.equal(await page.textContent('#name'), 'rm_central_station_03_2f_signal_office');
  await page.setViewportSize({ width: 390, height: 780 });
  assert.equal(await page.evaluate(() => document.body.scrollWidth), 390);
  assert.deepEqual(errors, []);
});
