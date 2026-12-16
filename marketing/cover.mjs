// Render the repository cover from the same responsive art and SVG as the site.
import { chromium } from 'playwright-core';
import { startMarketing } from './server.mjs';
import { mkdtemp, rm } from 'node:fs/promises';
import { join } from 'node:path';
import { tmpdir } from 'node:os';

const dir = await mkdtemp(join(tmpdir(), 'harbor-cover-'));
const server = await startMarketing({ db: join(dir, 'preview.sqlite'), port: 0 });
try {
  const browser = await chromium.launch({ channel: process.env.BROWSER_CHANNEL || 'chrome' });
  try {
    const page = await browser.newPage({ viewport: { width: 1600, height: 800 }, reducedMotion: 'reduce' });
    await page.goto('http://127.0.0.1:' + server.address().port);
    await page.evaluate(async () => {
      document.querySelector('header').remove();
      for (const element of document.querySelectorAll('.intro > :not(h1), .scroll')) element.remove();
      for (const img of document.querySelectorAll('#home img')) await img.decode();
    });
    await page.locator('#home').screenshot({ path: 'marketing/public/assets/cover.png' });
  } finally {
    await browser.close();
  }
} finally {
  await new Promise((resolve) => server.close(resolve));
  await rm(dir, { recursive: true, force: true });
}
