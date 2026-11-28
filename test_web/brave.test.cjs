const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { chromium, expect } = require('@playwright/test');
const http = require('node:http');
const path = require('node:path');
const { readFile } = require('node:fs/promises');
let browser, server;
const base = 'http://localhost:8080';
const emulator = 'http://127.0.0.1:9099';
const project = 'demo-pertoprof';
before(async () => {
  // Debug + localhost lets FlutterFire restore emulator Auth before SDK init.
  // Build with --debug --dart-define=USE_FIREBASE_EMULATORS=true.
  const root = path.resolve('build/web');
  const mime = { '.html': 'text/html', '.js': 'application/javascript', '.wasm': 'application/wasm',
    '.json': 'application/json', '.ttf': 'font/ttf', '.otf': 'font/otf', '.png': 'image/png' };
  server = http.createServer(async (req, res) => {
    const relative = decodeURIComponent(new URL(req.url, base).pathname).replace(/^\/+/, '') || 'index.html';
    const file = path.resolve(root, relative);
    if (!file.startsWith(root + path.sep)) { res.writeHead(403).end(); return; }
    try { const data = await readFile(file); res.setHeader('Content-Type', mime[path.extname(file)] || 'application/octet-stream'); res.end(data); }
    catch { res.writeHead(404).end(); }
  });
  await new Promise(resolve => server.listen(8080, '127.0.0.1', resolve));
  browser = await chromium.launch({ headless: true,
    executablePath: process.env.BRAVE_PATH || 'C:/Program Files/BraveSoftware/Brave-Browser/Application/brave.exe' });
});
after(async () => { await browser?.close(); if (server) await new Promise(resolve => server.close(resolve)); });
async function enableSemantics(page) {
  const placeholder = page.locator('flt-semantics-placeholder');
  await page.locator('flt-semantics-placeholder, flt-semantics[role]').first().waitFor({ state: 'attached', timeout: 60000 });
  if (await placeholder.count()) await placeholder.evaluate(element => element.click());
}
async function field(page, name, value) {
  const input = page.getByRole('textbox', { name, exact: true });
  await input.click();
  await page.keyboard.press('ControlOrMeta+A');
  await page.keyboard.insertText(value);
  await page.keyboard.press('Tab');
}
async function verifyEmail(email) {
  const response = await fetch(`${emulator}/emulator/v1/projects/${project}/oobCodes`);
  const { oobCodes } = await response.json();
  const code = oobCodes.find(item => item.email === email && item.requestType === 'VERIFY_EMAIL');
  assert.ok(code, 'Verification must be sent through the real Auth SDK to the emulator');
  const verified = await fetch(`${emulator}/identitytoolkit.googleapis.com/v1/accounts:update?key=12345`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ oobCode: code.oobCode }),
  });
  assert.equal(verified.status, 200);
}
test('Brave: real Auth and Firestore SDKs register, verify, restore, edit and logout', { timeout: 180000 }, async () => {
  const context = await browser.newContext({ viewport: { width: 390, height: 844 } });
  const page = await context.newPage();
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  try {
    await page.goto(base);
    await enableSemantics(page);
    await page.getByRole('button', { name: 'Encontrar meu professor', exact: true }).click();
    await page.getByRole('button', { name: 'Continuar como aluno', exact: true }).click();
    await field(page, 'Nome completo', 'Ana Silva');
    const email = `brave-${Date.now()}@example.com`;
    await field(page, 'E-mail', email);
    await field(page, 'Senha', 'Senha123!');
    await field(page, 'Confirmação de senha', 'Senha123!');
    await field(page, 'Cidade', 'Salvador');
    await page.getByRole('button', { name: /Estado/ }).click();
    await page.getByRole('menuitem', { name: 'BA', exact: true }).click();
    await page.getByRole('checkbox').click();
    await expect(page.getByRole('checkbox')).toBeChecked();
    await page.getByRole('button', { name: 'Concluir cadastro', exact: true }).click();
    await page.getByText('Falta só uma confirmação', { exact: true }).waitFor();
    await verifyEmail(email);
    await page.getByRole('button', { name: 'Já verifiquei meu e-mail', exact: true }).click();
    await page.getByText('O que vamos\naprender hoje?', { exact: true }).waitFor();
    await page.reload(); await enableSemantics(page);
    await page.getByText('O que vamos\naprender hoje?', { exact: true }).waitFor();
    await page.getByRole('tab', { name: 'Perfil', exact: true }).click();
    await page.getByRole('button', { name: 'Editar perfil', exact: true }).click();
    await field(page, 'Nome completo', 'Ana Souza');
    await page.getByRole('button', { name: 'Salvar alterações', exact: true }).click();
    await page.getByText('Perfil atualizado com sucesso.', { exact: true }).last().waitFor();
    await page.reload(); await enableSemantics(page);
    const restoredName = page.getByRole('textbox', { name: 'Nome completo', exact: true });
    await restoredName.click();
    await expect(restoredName).toHaveValue('Ana Souza');
    await page.keyboard.press('Tab');
    await page.screenshot({ path: 'docs/previews/parte2-perfil-brave.png' });
    await page.getByRole('button', { name: 'Sair da conta', exact: true }).click();
    await page.getByRole('button', { name: 'Encontrar meu professor', exact: true }).waitFor();
    await page.getByRole('button', { name: 'Encontrar meu professor', exact: true }).click();
    await page.getByRole('button', { name: 'Já tenho conta. Entrar', exact: true }).click();
    await page.getByRole('button', { name: 'Esqueci minha senha', exact: true }).click();
    await field(page, 'E-mail', email);
    await page.getByRole('button', { name: 'Enviar instruções', exact: true }).click();
    await page.getByText(/Se houver uma conta com esse e-mail/).last().waitFor();
    const resetCodes = await (await fetch(`${emulator}/emulator/v1/projects/${project}/oobCodes`)).json();
    assert.ok(resetCodes.oobCodes.some(code => code.email === email && code.requestType === 'PASSWORD_RESET'));
    await page.getByRole('button', { name: 'Voltar para o login', exact: true }).click();
    await field(page, 'E-mail', email); await field(page, 'Senha', 'Senha123!');
    await page.getByRole('button', { name: 'Entrar', exact: true }).click();
    await page.getByText('O que vamos\naprender hoje?', { exact: true }).waitFor();
    assert.deepEqual(errors, []);
  } catch (error) {
    await page.screenshot({ path: '.tools/brave-failure.png' });
    console.error((await page.locator('body').innerText()).slice(0, 3000));
    console.error((await page.locator('body').ariaSnapshot()).slice(0, 10000));
    throw error;
  } finally { await context.close(); }
});
