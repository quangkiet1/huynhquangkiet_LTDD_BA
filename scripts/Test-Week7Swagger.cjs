// Optional UI verification: requires playwright (or WEEK7_PLAYWRIGHT_MODULE).
const { chromium } = require(process.env.WEEK7_PLAYWRIGHT_MODULE || 'playwright');
const { randomUUID } = require('node:crypto');
const baseUrl = process.argv[2] || 'http://127.0.0.1:5187';
let stage = 'launch browser';

(async () => {
  const browser = await chromium.launch({
    headless: true,
    ...(process.env.WEEK7_CHROMIUM_EXECUTABLE ? { executablePath: process.env.WEEK7_CHROMIUM_EXECUTABLE } : {})
  });
  try {
    const page = await browser.newPage();
    page.setDefaultTimeout(15000);
    await page.goto(`${baseUrl}/swagger/index.html`);
    await page.locator('.opblock').first().waitFor();

    async function execute(method, route, body, expected, label) {
      stage = `${label}: locate endpoint`;
      const routePattern = new RegExp(`${route.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}$`);
      const block = page.locator(`.opblock-${method.toLowerCase()}`).filter({
        has: page.locator('.opblock-summary-path').filter({ hasText: routePattern })
      });
      await block.locator('.opblock-summary').click();
      stage = `${label}: enable Try it out`;
      const modeButton = block.getByRole('button', { name: /^(Try it out|Cancel)$/ });
      await modeButton.waitFor();
      if ((await modeButton.innerText()).trim() === 'Try it out') await modeButton.click();
      stage = `${label}: edit request body`;
      if (body) await block.locator('textarea').fill(JSON.stringify(body));
      stage = `${label}: execute request`;
      const pending = page.waitForResponse(r => r.url() === `${baseUrl}${route}` && r.request().method() === method);
      await block.getByRole('button', { name: 'Execute', exact: true }).click();
      const response = await pending;
      stage = `${label}: HTTP ${response.status()} (expected ${expected})`;
      if (response.status() !== expected) throw new Error('Unexpected HTTP status');
      let result = null;
      try { result = await response.json(); } catch { }
      await block.locator('.opblock-summary').click();
      console.log(`PASS Swagger UI: ${label} (${expected})`);
      return result;
    }

    async function authorize(token) {
      stage = 'Swagger Bearer authorization: open dialog';
      await page.locator('.scheme-container button.authorize').click();
      const dialog = page.locator('.dialog-ux');
      await dialog.waitFor();
      const logout = dialog.locator('button').filter({ hasText: /^Logout$/ });
      if (await logout.isVisible()) await logout.click();
      stage = 'Swagger Bearer authorization: fill token';
      await dialog.locator('input[type="text"]').fill(token);
      stage = 'Swagger Bearer authorization: confirm';
      await dialog.getByRole('button', { name: 'Apply credentials', exact: true }).click();
      stage = 'Swagger Bearer authorization: close dialog';
      await dialog.getByRole('button', { name: 'Close', exact: true }).click();
    }

    const suffix = randomUUID().replaceAll('-', '').slice(0, 12);
    const username = `swagger_user_${suffix}`;
    const adminUsername = `swagger_admin_${suffix}`;
    const password = `W7!${randomUUID()}aA9`;
    await execute('GET', '/api/ProductApi', null, 401, 'No token rejected');
    await execute('POST', '/api/Authenticate/register', { username, password, email: `${username}@example.invalid`, initials: 'SW7', role: 'User' }, 200, 'User registration');
    await execute('POST', '/api/Authenticate/login', { username, password: `${password}wrong` }, 401, 'Wrong password rejected');
    const user = await execute('POST', '/api/Authenticate/login', { username, password }, 200, 'User login returns JWT');
    if (!user.token || user.token.split('.').length !== 3) throw new Error('Missing JWT');
    await authorize(user.token);
    await execute('GET', '/api/ProductApi', null, 200, 'User product listing');
    await execute('POST', '/api/ProductApi', { name: 'Forbidden Swagger product', price: 1 }, 403, 'User forbidden from product creation');
    await execute('POST', '/api/Authenticate/register', { username: adminUsername, password, email: `${adminUsername}@example.invalid`, initials: 'SW7', role: 'Admin' }, 200, 'Admin registration through local API');
    const admin = await execute('POST', '/api/Authenticate/login', {
      username: adminUsername,
      password
    }, 200, 'Admin login');
    await authorize(admin.token);
    await execute('GET', '/api/ProductApi', null, 200, 'Admin product listing');
    console.log('ALL 9 SWAGGER UI CHECKS PASSED. No secrets printed.');
  } finally {
    await browser.close();
  }
})().catch((error) => {
  console.error(`Swagger UI check failed at step: ${stage}. Response and credentials suppressed.`);
  console.error(String(error.message).split('\n')[0]);
  process.exitCode = 1;
});
