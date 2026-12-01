/**
 * Workout of the week on Hoje: after a workout with real progress against the previous time,
 * the card names the biggest gain and opens that workout. Pedido do Caio em 30/11/2026.
 */
import { expect, test, type Page } from '@playwright/test';
import { login, onboard, shot, uniqueEmail } from './helpers';

async function quickSession(page: Page, text: string) {
  await page.goto('/');
  await page
    .getByRole('button', { name: /Escolher outro|Registrar treino|Treinar academia/ })
    .first()
    .click();
  await page
    .getByRole('button', { name: /^Ficha A: Peito e tríceps/ })
    .first()
    .click();
  await page.waitForURL(/\/treino\//);
  await page.getByTestId('set-editor').getByRole('button', { name: 'Digitar' }).click();
  await page.getByLabel('Do jeito que você fala').fill(text);
  await page.getByRole('dialog').getByRole('button', { name: 'Salvar séries' }).click();
  await page.getByRole('button', { name: 'Opções do treino' }).click();
  await page.getByRole('menuitem', { name: /Encerrar treino/ }).click();
  await page.getByRole('dialog').getByRole('button', { name: 'Encerrar treino' }).click();
  await page.waitForURL(/\/historico\/treino\//);
}

test('destaque da semana: só aparece com progresso e abre o treino', async ({ page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await login(page, uniqueEmail('destaque'));
  await onboard(page, 'Caio', { gym: 3, run: 0 });

  // Primeira vez no exercício: nada para comparar, nenhum destaque.
  await quickSession(page, '30kg 10 10');
  await page.goto('/');
  await expect(page.getByRole('heading', { level: 1 }).first()).toBeVisible();
  await expect(page.getByTestId('week-highlight')).toHaveCount(0);

  // 35 kg x 10 contra 30 kg x 10: +17% de força estimada.
  await quickSession(page, '35kg 10 10');
  const workout = page.url();
  await page.goto('/');
  const card = page.getByTestId('week-highlight');
  await expect(card).toBeVisible();
  await expect(card).toContainText(/Destaque da semana( passada)?/);
  await expect(card).toContainText('30 kg × 10 para 35 kg × 10');
  await expect(card).toContainText('+17% de força estimada, seu melhor até hoje.');
  await shot(page, '140-destaque-semana');
  await card.click();
  await expect(page).toHaveURL(workout);
});
