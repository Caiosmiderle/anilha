/**
 * On a computer, Enter sends the request and Shift+Enter breaks the line. On a touch screen
 * the return key keeps adding lines (the mobile project), and the button sends.
 */
import { expect, test } from '@playwright/test';
import { API, login, onboard, uniqueEmail } from './helpers';

test.describe('no computador', () => {
  test.use({ isMobile: false, hasTouch: false, viewport: { width: 1280, height: 860 } });

  test('Enter envia e Shift+Enter quebra a linha', async ({ page }) => {
    const email = uniqueEmail('agente-enter');
    await login(page, email);
    await onboard(page, 'Bia', { gym: 3, run: 0 });
    await page.request.get(`${API}/dev/admin?email=${encodeURIComponent(email)}`);
    await page.goto('/plano/pedir');

    const input = page.getByLabel('Seu pedido');
    await input.fill('Como eu mudo');
    await input.press('Shift+Enter');
    await input.pressSequentially('para libras?');
    await expect(input).toHaveValue('Como eu mudo\npara libras?');
    await input.press('Enter');
    await expect(page.getByTestId('agent-card').last()).toContainText('Já existe no app');
    await expect(input).toHaveValue('');
  });
});

test('no celular, Enter quebra a linha e não envia', async ({ page }) => {
  await login(page, uniqueEmail('agente-enter-celular'));
  await onboard(page, 'Bia', { gym: 3, run: 0 });
  await page.goto('/plano/pedir');
  const input = page.getByLabel('Seu pedido');
  await input.fill('Treino A');
  await input.press('Enter');
  await input.pressSequentially('Treino B');
  await expect(input).toHaveValue('Treino A\nTreino B');
  await expect(page.getByTestId('agent-card')).toHaveCount(0);
});
