// A real browser and an isolated database. Nothing is written to the live list.
import assert from 'node:assert/strict';
import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { chromium } from 'playwright-core';
import { startMarketing } from './server.mjs';

test('desktop and mobile marketing flows', { timeout: 60000 }, async (t) => {
  const dir = await mkdtemp(join(tmpdir(), 'harbor-browser-'));
  const server = await startMarketing({ port: 0, db: join(dir, 'test.sqlite') });
  t.after(async () => {
    await new Promise((resolve) => server.close(resolve));
    await rm(dir, { recursive: true, force: true });
  });
  const browser = await chromium.launch({ channel: process.env.BROWSER_CHANNEL || 'chrome' });
  t.after(() => browser.close());
  for (const [width, height] of [
    [1440, 900],
    [390, 844],
  ]) {
    const page = await browser.newPage({ viewport: { width, height }, reducedMotion: 'reduce' });
    page.setDefaultTimeout(5000);
    const errors = [];
    page.on('pageerror', (e) => errors.push(e.message));
    page.on('response', (r) => {
      if (r.status() >= 400) errors.push(r.status() + ' ' + r.url());
    });
    await page.goto('http://127.0.0.1:' + server.address().port);
    const fits = () => page.evaluate(() => document.documentElement.scrollWidth <= innerWidth);
    assert(await fits());
    await page.click('.intro [data-wishlist]');
    await page.fill('#email', 'test@invalid');
    await page.click('#signup button');
    await page.waitForSelector('#email[aria-invalid=true]');
    await page.fill('#email', 'night-train@example.org');
    await page.click('#signup button');
    await page.waitForSelector('#saved:visible');
    await page.keyboard.press('Escape');
    await page.reload();
    await page.waitForSelector('header .is-saved');
    await page.click('header .is-saved');
    await page.click('#remove');
    await page.waitForSelector('#signup:visible');
    await page.keyboard.press('Escape');
    await page.click('#sound');
    await page.waitForFunction(() => document.querySelector('audio').currentTime > 0);
    await page.click('#watch');
    await page.waitForFunction(() => document.querySelector('video').currentTime > 0.25);
    assert(await page.locator('audio').evaluate((el) => el.paused));
    await page.keyboard.press('Escape');
    await page.waitForFunction(() => !document.querySelector('audio').paused);
    await page.click('#sound');
    if (width < 900) await page.click('#menu-toggle');
    await page.click('nav a[href="#world"]');
    for (const stop of await page.getByRole('tab').all()) {
      await stop.click();
      await page.locator('#district img').evaluate((el) => el.decode());
      assert.equal(await stop.innerText(), await page.innerText('#district h3'));
      assert(await fits());
    }
    await page.click('.photos button');
    await page.keyboard.press('ArrowLeft');
    const last = await page
      .locator('.photos img')
      .last()
      .evaluate((el) => el.src);
    assert.equal(await page.locator('#lightbox img').getAttribute('src'), last);
    await page.click('#next-photo');
    await page.keyboard.press('Escape');
    await page.locator('summary').last().click();
    assert.equal(await page.locator('details[open]').count(), 1);
    assert.deepEqual(errors, []);
    await page.close();
  }
});
