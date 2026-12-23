// Renders scripts/icon.svg into the app icon. Needs Playwright: node scripts/make_icon.js
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1024, height: 1024 } });
  await page.setContent('<body style="margin:0">' + fs.readFileSync(path.join(__dirname, 'icon.svg'), 'utf8'));
  await page.screenshot({ path: path.join(__dirname, '../App/Assets.xcassets/AppIcon.appiconset/AppIcon.png') });
  await browser.close();
})();
