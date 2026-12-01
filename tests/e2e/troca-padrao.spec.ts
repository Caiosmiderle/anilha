/**
 * The swap the person always makes becomes the default after two workouts in a row, with one
 * tap; and the ficha shows which muscles it works, by region, with the gaps marked.
 */
import { expect, test, type Page } from '@playwright/test';
import { login, onboard, shot, uniqueEmail } from './helpers';

test.beforeEach(async ({ page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' });
});

async function openFichaA(page: Page) {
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
}

async function swapFirstAndFinish(page: Page, to: string) {
  const first = 'Supino reto com barra';
  await expect(page.getByTestId('item-card').first()).toHaveAttribute('aria-label', first);
  await page.getByRole('button', { name: `Opções de ${first}` }).click();
  await page.getByRole('menuitem', { name: /Substituir exercício/ }).click();
  const sheet = page.getByRole('dialog');
  await sheet
    .getByLabel('Substitutos sugeridos')
    .getByRole('button', { name: new RegExp(`^${to}`) })
    .click();
  await sheet.getByRole('button', { name: 'Trocar exercício' }).click();
  await page.getByTestId('set-editor').getByRole('button', { name: 'Digitar' }).click();
  await page.getByLabel('Do jeito que você fala').fill('40kg 10 10 10');
  await page.getByRole('dialog').getByRole('button', { name: 'Salvar séries' }).click();
  await page.getByRole('button', { name: 'Opções do treino' }).click();
  await page.getByRole('menuitem', { name: /Encerrar treino/ }).click();
  await page.getByRole('dialog').getByRole('button', { name: 'Encerrar treino' }).click();
  await page.waitForURL(/\/historico\/treino\//);
}

test('a mesma troca duas vezes seguidas vira padrão da ficha com um toque', async ({ page }) => {
  await login(page, uniqueEmail('troca-padrao'));
  await onboard(page, 'Caio', { gym: 3, run: 0 });
  for (let i = 0; i < 2; i += 1) {
    await openFichaA(page);
    await expect(page.getByTestId('swap-habit')).toHaveCount(0);
    await swapFirstAndFinish(page, 'Supino reto com halteres');
  }

  await openFichaA(page);
  const habit = page.getByTestId('swap-habit');
  await expect(habit).toContainText(
    'Você trocou Supino reto com barra por supino reto com halteres nos últimos 2 treinos',
  );
  await shot(page, '220-troca-padrao');
  await habit.getByRole('button', { name: 'Deixar na ficha' }).click();
  await expect(habit).toHaveCount(0);
  // The open workout swapped too, and the ficha keeps it from now on.
  await expect(page.getByTestId('item-card').first()).toHaveAttribute(
    'aria-label',
    'Supino reto com halteres',
  );
  await page.goto('/plano');
  await page.getByRole('link', { name: /^Ficha A: Peito e tríceps/ }).click();
  await expect(page.locator('.routine-row .hb-list-title').first()).toHaveText(
    'Supino reto com halteres',
  );
});

test('a ficha mostra os músculos trabalhados por região e o que ficou sem nada', async ({
  page,
}) => {
  await login(page, uniqueEmail('cobertura'));
  await onboard(page, 'Caio', { gym: 3, run: 0 });
  await page.goto('/plano');
  await page.getByRole('link', { name: /^Ficha A: Peito e tríceps/ }).click();
  const card = page.getByRole('region', { name: 'Músculos da ficha' });
  await expect(card).toBeVisible();
  await expect(card.getByRole('heading', { name: 'Peito' })).toBeVisible();
  await expect(card.getByRole('heading', { name: 'Braços' })).toBeVisible();
  // Peito e tríceps: the biceps of the arms region gets nothing.
  await expect(card.locator('.coverage-row', { hasText: 'Bíceps' })).toHaveAttribute(
    'data-empty',
    'true',
  );
  await shot(page, '221-musculos-da-ficha');
});
