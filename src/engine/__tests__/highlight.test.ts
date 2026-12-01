import { describe, expect, it } from 'vitest';
import { bestSet, weekHighlight, type HighlightExercise } from '../highlight';
import type { ExerciseLog } from '../progression';

function log(date: string, session: string, load: number | null, reps: number[]): ExerciseLog {
  return {
    local_date: date,
    session_id: session,
    target_min: 8,
    target_max: 12,
    sets: reps.map((r) => ({ kind: 'work', load_kg: load, reps: r, seconds: null, rir: 2 })),
  };
}

const sessions = [
  { id: 'a1', local_date: '2026-11-17', title: 'Ficha A' },
  { id: 'b1', local_date: '2026-11-18', title: 'Ficha B' },
  { id: 'a2', local_date: '2026-11-24', title: 'Ficha A' },
  { id: 'b2', local_date: '2026-11-26', title: 'Ficha B' },
];

describe('treino destaque da semana', () => {
  it('a força estimada junta carga e repetições: 16 x 10 vence 14 x 12', () => {
    expect(bestSet(log('2026-11-24', 'x', 14, [12]))?.strength).toBeCloseTo(19.6, 6);
    expect(bestSet(log('2026-11-24', 'x', 16, [10]))?.strength).toBeCloseTo(21.333, 3);
    expect(bestSet(log('2026-11-24', 'x', null, [20]))).toBeNull();
  });

  it('escolhe o treino da semana com mais progresso e explica o maior ganho', () => {
    const exercises: HighlightExercise[] = [
      {
        id: 'supino',
        name: 'Supino inclinado com halteres',
        logs: [
          log('2026-11-17', 'a1', 14, [12, 12, 12]),
          log('2026-11-24', 'a2', 16, [10, 10, 10]),
        ],
      },
      {
        id: 'puxada',
        name: 'Puxada frente',
        logs: [log('2026-11-18', 'b1', 60, [10, 10]), log('2026-11-26', 'b2', 60, [11, 11])],
      },
    ];
    const h = weekHighlight({ week_start: '2026-11-23', plan_start: null, sessions, exercises });
    expect(h?.session_id).toBe('a2');
    expect(h?.headline).toBe('Supino inclinado com halteres: 14 kg × 12 para 16 kg × 10');
    expect(h?.detail).toBe('+9% de força estimada, seu melhor até hoje.');
    expect(h?.items[0]?.record).toBe(true);
  });

  it('primeira semana, ou primeira vez no exercício, não tem destaque', () => {
    const exercises: HighlightExercise[] = [
      { id: 'supino', name: 'Supino', logs: [log('2026-11-24', 'a2', 16, [10, 10])] },
    ];
    expect(
      weekHighlight({ week_start: '2026-11-23', plan_start: null, sessions, exercises }),
    ).toBeNull();
  });

  it('ganho pequeno (uma repetição a mais em um exercício) não vira destaque', () => {
    const exercises: HighlightExercise[] = [
      {
        id: 'supino',
        name: 'Supino',
        logs: [log('2026-11-17', 'a1', 40, [10]), log('2026-11-24', 'a2', 40, [11])],
      },
    ];
    // 40 x 11 contra 40 x 10 é +2,5%: conta como progresso, mas não chega aos 5% do destaque.
    expect(
      weekHighlight({ week_start: '2026-11-23', plan_start: null, sessions, exercises }),
    ).toBeNull();
  });

  it('salto de 50% ou mais (outra máquina) e carga digitada errado não contam', () => {
    const exercises: HighlightExercise[] = [
      {
        id: 'polia',
        name: 'Tríceps na polia',
        logs: [log('2026-11-17', 'a1', 14, [12]), log('2026-11-24', 'a2', 45, [10])],
      },
      {
        id: 'lateral',
        name: 'Elevação lateral',
        logs: [
          log('2026-11-10', 'z', 5, [12]),
          log('2026-11-17', 'a1', 40, [12]),
          log('2026-11-24', 'a2', 6, [12]),
        ],
      },
    ];
    const h = weekHighlight({
      week_start: '2026-11-23',
      plan_start: null,
      sessions: [...sessions, { id: 'z', local_date: '2026-11-10', title: 'Ficha A' }],
      exercises,
    });
    // Sem o 40 digitado errado, 5 para 6 kg é +20%; o 14 para 45 kg fica de fora.
    expect(h?.items.map((i) => i.exercise_id)).toEqual(['lateral']);
    expect(h?.items[0]?.gain).toBe(0.2);
  });

  it('depois de mais de 8 semanas sem o exercício, voltar não é progresso', () => {
    const exercises: HighlightExercise[] = [
      {
        id: 'supino',
        name: 'Supino',
        logs: [log('2026-09-01', 'old', 30, [10]), log('2026-11-24', 'a2', 40, [10])],
      },
    ];
    expect(
      weekHighlight({
        week_start: '2026-11-23',
        plan_start: null,
        sessions: [...sessions, { id: 'old', local_date: '2026-09-01', title: 'Velho' }],
        exercises,
      }),
    ).toBeNull();
  });

  it('mostra o ganho desde o começo do plano quando há mais de uma semana nele', () => {
    const exercises: HighlightExercise[] = [
      {
        id: 'supino',
        name: 'Supino',
        logs: [
          log('2026-11-10', 'p0', 40, [10]),
          log('2026-11-17', 'a1', 42, [10]),
          log('2026-11-24', 'a2', 45, [10]),
        ],
      },
    ];
    const h = weekHighlight({
      week_start: '2026-11-23',
      plan_start: '2026-11-09',
      sessions: [...sessions, { id: 'p0', local_date: '2026-11-10', title: 'Ficha A' }],
      exercises,
    });
    expect(h?.items[0]?.since_plan).toBe(0.125);
    expect(h?.detail).toBe(
      '+7% de força estimada, seu melhor até hoje, +13% desde o começo do plano.',
    );
  });
});
