/**
 * robot_create_account/create_account.js
 * Crea una nueva cuenta Plan Asesor en el portal de Partners de Holded
 * Si detecta pantalla de login, pulsa Sign in (credenciales ya guardadas en Chrome)
 *
 * Uso:
 * docker exec naipex-n8n sh -c 'cd /home/operador/proyectos/robot_create_account && node create_account.js "{\"nombre_empresa\":\"TEST SL\",\"email_cliente\":\"test@test.com\",\"tipo_cliente\":\"sl\"}"'
 */
const { chromium } = require('/home/operador/proyectos/robot_kpi/node_modules/playwright');
(async () => {
  const arg = process.argv[2];
  if (!arg) {
    console.log(JSON.stringify({ success: false, error: 'Falta argumento JSON' }));
    process.exit(0);
  }
  let datos;
  try {
    datos = JSON.parse(arg);
  } catch (e) {
    console.log(JSON.stringify({ success: false, error: 'JSON inválido: ' + e.message }));
    process.exit(0);
  }
  const { nombre_empresa, email_cliente, tipo_cliente } = datos;
  const tipoBoton = (tipo_cliente || '').toLowerCase() === 'autonomo' ? 'Autónomo' : 'Empresa';
  try {
    const browser = await chromium.connectOverCDP('http://172.19.0.1:9222');
    const context = browser.contexts()[0];
    const page = context.pages().length > 0 ? context.pages()[0] : await context.newPage();

    await page.setViewportSize({ width: 1280, height: 800 }); // ← AÑADE

    // 1. Navegar al portal de Partners
    await page.goto('https://app.holded.com/partners/accounts', { waitUntil: 'load', timeout: 60000 });
    await page.waitForTimeout(5000);
    await page.screenshot({ path: '/tmp/holded_nav.png' });

    // 2. Auto-login si la sesión ha caducado (credenciales guardadas en Chrome)
    const necesitaLogin = await page.evaluate(() => {
      return !!document.querySelector('button[data-ref="login-submit"]');
    });
    if (necesitaLogin) {
      await page.evaluate(() => {
        document.querySelector('button[data-ref="login-submit"]').click();
      });
      await page.waitForTimeout(8000); // esperar carga tras login
    }

    // 3. Pulsar "+ Nuevo cliente" (texto en el botón directamente)
    await page.evaluate(() => {
      const btns = Array.from(document.querySelectorAll('button'));
      const btn  = btns.find(b => b.innerText.trim() === 'Nuevo cliente');
      if (!btn) throw new Error('Botón Nuevo cliente no encontrado');
      btn.click();
    });
    await page.waitForTimeout(2000);

    // 4. Seleccionar "Plan Asesor" y pulsar Continuar
    await page.evaluate(() => {
      const els = Array.from(document.querySelectorAll('h5'));
      const el  = els.find(e => e.innerText.trim() === 'Plan Asesor');
      if (!el) throw new Error('Opción Plan Asesor no encontrada');
      el.click();
    });
    await page.waitForTimeout(500);
    await page.evaluate(() => {
      const btns = Array.from(document.querySelectorAll('button'));
      const btn  = btns.find(b => b.innerText.trim() === 'Continuar');
      if (!btn) throw new Error('Botón Continuar no encontrado');
      btn.click();
    });
    await page.waitForTimeout(2000);

    // 5. Seleccionar tipo Empresa / Autónomo
    await page.evaluate((tipo) => {
      const btns = Array.from(document.querySelectorAll('button'));
      const btn  = btns.find(b => b.innerText.trim() === tipo);
      if (!btn) throw new Error(`Botón tipo ${tipo} no encontrado`);
      btn.click();
    }, tipoBoton);
    await page.waitForTimeout(500);

    // 6. Rellenar nombre empresa
    await page.fill('input[placeholder="Nombre de la empresa"]', nombre_empresa);
    await page.waitForTimeout(500);
    await page.keyboard.press('Escape');
    await page.waitForTimeout(300);

    // 7. Rellenar email
    if (email_cliente) {
      await page.fill('input[name="email"]', email_cliente);
      await page.waitForTimeout(300);
    }

    // Screenshot debug
    await page.screenshot({ path: '/tmp/holded_antes_crear.png' });

    // 8. Pulsar Crear
    await page.evaluate(() => {
      const btns = Array.from(document.querySelectorAll('button[type="submit"]'));
      const btn  = btns.find(b => b.innerText.trim() === 'Crear');
      if (!btn) throw new Error('Botón Crear no encontrado');
      btn.click();
    });
    await page.waitForTimeout(4000);
    await page.screenshot({ path: '/tmp/holded_resultado.png' });

    console.log(JSON.stringify({ success: true, nombre_empresa, email_cliente }));
    process.exit(0);
  } catch (e) {
    console.log(JSON.stringify({ success: false, error: e.message }));
    process.exit(0);
  }
})();
