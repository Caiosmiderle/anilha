import { describe, expect, it } from 'vitest';
import { repeatedSwaps } from '../swapPrefs';

const s = (id: string, started_at: number, routine_id = 'A', status = 'done') => ({
  id,
  routine_id,
  status: status as 'done',
  started_at,
  deleted: false,
});
const swap = (session_id: string, from: string, to: string) => ({
  session_id,
  exercise_id: to,
  original_exercise_id: from,
  deleted: false,
});

describe('troca repetida vira padrão', () => {
  it('a mesma troca nos dois últimos treinos da ficha é sugerida', () => {
    const sessions = [s('1', 1), s('2', 2), s('3', 3)];
    const items = [
      swap('2', 'leg-press-45', 'hack-squat'),
      swap('3', 'leg-press-45', 'hack-squat'),
    ];
    expect(repeatedSwaps(sessions, items, 'A', ['leg-press-45', 'cadeira-extensora'])).toEqual([
      { original: 'leg-press-45', replacement: 'hack-squat', times: 2 },
    ]);
  });

  it('uma vez só, trocas diferentes ou outra ficha não contam', () => {
    const sessions = [s('1', 1), s('2', 2), s('9', 9, 'B')];
    expect(repeatedSwaps(sessions, [swap('2', 'x', 'y')], 'A', ['x'])).toEqual([]);
    expect(repeatedSwaps(sessions, [swap('1', 'x', 'y'), swap('2', 'x', 'z')], 'A', ['x'])).toEqual(
      [],
    );
    expect(repeatedSwaps([s('1', 1)], [swap('1', 'x', 'y')], 'A', ['x'])).toEqual([]);
  });

  it('treino em andamento ou apagado fica de fora, e o substituto já na ficha também', () => {
    const sessions = [s('1', 1), s('2', 2), s('3', 3, 'A', 'active')];
    const items = [swap('1', 'x', 'y'), swap('2', 'x', 'y')];
    expect(repeatedSwaps(sessions, items, 'A', ['x'])).toHaveLength(1);
    expect(repeatedSwaps(sessions, items, 'A', ['x', 'y'])).toEqual([]);
    expect(repeatedSwaps([s('1', 1), { ...s('2', 2), deleted: true }], items, 'A', ['x'])).toEqual(
      [],
    );
  });
});

describe('plano novo respeita a troca padrão', () => {
  it('o exercício preferido entra no lugar do planejado', async () => {
    const { generatePlan } = await import('../generator');
    const { EXAMPLE_PARAMS: exampleParams } = await import('../fixtures/exampleWeek');
    const base = generatePlan(exampleParams);
    const ids = base.routines.flatMap((r) => r.items.map((i) => i.exercise_id));
    const planned = ids.find((id) => id === 'supino-reto-barra') ?? (ids[0] as string);
    const mine = planned === 'supino-reto-barra' ? 'supino-smith' : 'flexao-bracos';
    const plan = generatePlan({ ...exampleParams, swap_prefs: { [planned]: mine } });
    const after = plan.routines.flatMap((r) => r.items.map((i) => i.exercise_id));
    expect(after).not.toContain(planned);
    expect(after).toContain(mine);
  });
});
