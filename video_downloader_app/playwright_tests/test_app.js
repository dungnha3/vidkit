const { chromium } = require('@playwright/test');
const fs = require('fs');

(async () => {
  console.log('Starting Playwright test...');
  const browser = await chromium.launch({ headless: true });
  const page = await browser.newPage();
  
  // Set viewport to a mobile size
  await page.setViewportSize({ width: 390, height: 844 }); // iPhone 12/13 size

  console.log('Navigating to http://localhost:8082');
  try {
    await page.goto('http://localhost:8082', { waitUntil: 'commit', timeout: 30000 });
    
    // Wait for the Flutter app to render (it takes a few seconds for CanvasKit to initialize)
    console.log('Waiting for Flutter app to render...');
    await page.waitForTimeout(5000); 

    console.log('Taking screenshot of initial screen...');
    await page.screenshot({ path: 'screenshot_initial.png' });
    
    console.log('Waiting a bit more and taking another screenshot...');
    await page.waitForTimeout(3000);
    await page.screenshot({ path: 'screenshot_delayed.png' });

  } catch (e) {
    console.error('Error during test:', e);
  } finally {
    await browser.close();
    console.log('Test complete. Screenshots saved if successful.');
  }
})();
