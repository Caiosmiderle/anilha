import { describe, expect, it } from 'vitest';
import { generatePlan, withSplit } from '../../engine/generator';
import type { OnboardingParams } from '../../engine/types';
import type { AgentContext } from '../context';
import { executeTool, runAgentTool } from '../execute';

const mariana: OnboardingParams = {
  first_name: 'Mariana',
  goal: 'hipertrofia',
  gym_days: 4,
  run_days: 0,
  force_gym_days: false,
  minutes: 60,
  equipment: ['halteres', 'barra', 'polia', 'maquina', 'peso_corporal', 'kettlebell', 'barra_fixa'],
  level: 'intermediario',
  spare_joints: [],
  returning: false,
  time: '18:00',
  gender: 'feminino',
};

function context(params: OnboardingParams): AgentContext {
  const plan = generatePlan(params);
  return {
    params,
    fichas: plan.routines.map((r) => ({ id: r.split_key, name: r.name, items: r.items })),
    volume: plan.volume,
    health: true,
    returnMode: false,
  };
}

const legs = (text: string) => /Quadríceps \d+ para (\d+)/.exec(text)?.[1];

describe('agente: propor_plano refaz o plano como as telas', () => {
  const ask = {
    foco: ['pernas'],
    dias_academia: null,
    divisao: null,
    fichas: null,
    objetivo: null,
    nivel: null,
    minutos: null,
    motivo: 'Mais perna e glúteo.',
  };

  it('foco em pernas com a divisão escolhida pelo app: perna ganha fichas e séries', () => {
    const out = runAgentTool('propor_plano', ask, context(withSplit(mariana, false)));
    expect(out).toMatch(/Fichas: Ficha A: Anterior de coxa/);
    expect(Number(legs(out))).toBeGreaterThan(12);
  });

  it('plano antigo, sem divisão: o foco em pernas também vale', () => {
    const out = runAgentTool('propor_plano', ask, context(mariana));
    expect(Number(legs(out))).toBeGreaterThan(12);
  });

  it('ABCD: 4 fichas por grupo, mesmo vindo de superior e inferior', () => {
    const out = runAgentTool(
      'propor_plano',
      { ...ask, foco: null, fichas: 4, motivo: 'Quer ABCD.' },
      context(withSplit(mariana, false)),
    );
    expect(out).toMatch(
      /Fichas: Ficha A: Peito e tríceps, Ficha B: Costas e bíceps, Ficha C: Perna, Ficha D/,
    );
  });
});

describe('agente: fichas de superior e inferior', () => {
  const ask = {
    foco: null,
    dias_academia: null,
    divisao: null,
    fichas: null,
    objetivo: null,
    nivel: null,
    minutos: null,
  };
  it('4 fichas com a divisão junto: superior A e B, inferior A e B', () => {
    const out = runAgentTool(
      'propor_plano',
      {
        ...ask,
        foco: null,
        dias_academia: 3,
        divisao: 'superior_inferior',
        fichas: 4,
        motivo: 'Não quer repetir a ficha.',
      },
      context(withSplit(mariana, false)),
    );
    expect(out).toMatch(
      /Superior A, Ficha B: Inferior A, Ficha C: Superior B, Ficha D: Inferior B/,
    );
  });

  it('2 fichas sozinho é superior e inferior; 2 por grupos não existe', () => {
    const out = runAgentTool(
      'propor_plano',
      { ...ask, foco: null, fichas: 2, motivo: 'AB.' },
      context(withSplit(mariana, false)),
    );
    expect(out).toMatch(/Fichas: Ficha A: Superior A, Ficha B: Inferior A\./);
    const bad = runAgentTool(
      'propor_plano',
      { ...ask, foco: null, divisao: 'grupos', fichas: 2, motivo: 'x' },
      context(withSplit(mariana, false)),
    );
    expect(bad).toMatch(/aceita 3, 4 e 5 fichas/);
  });
});

describe('gerador: foco em pernas nunca some', () => {
  it('sem divisão definida, o foco em pernas usa a divisão sugerida para ele', () => {
    const even = generatePlan(mariana);
    const focus = generatePlan({ ...mariana, focus: ['pernas'] });
    expect(focus.routines.map((r) => r.split_key)).toContain('gluteos');
    expect(focus.volume.quadriceps ?? 0).toBeGreaterThan(even.volume.quadriceps ?? 0);
  });
});

describe('agente: volume semanal de uma ficha nova', () => {
  const exercise = {
    exercise_id: 'supino-reto-barra',
    sets: 3,
    target_min: 8,
    target_max: 12,
    rest_sec: 120,
  };
  const ctx = (per_week: number): AgentContext => ({
    ...context(mariana),
    fichas: [{ id: 'r1', name: 'Peito', items: [exercise], per_week }],
    volume: { peito: exercise.sets * per_week },
  });
  const input = {
    nome: 'Peito novo',
    exercicios: [
      { exercicio_id: exercise.exercise_id, series: 5, repeticoes_min: 8, repeticoes_max: 12 },
    ],
    substitui_ficha_id: 'r1',
    motivo: 'Trocar a ficha',
  };

  it('mantém a frequência fracionária da ficha substituída', () => {
    const out = executeTool('nova_ficha', input, ctx(1.5));
    expect(out.proposal).toMatchObject({
      kind: 'nova',
      ficha: { per_week: 1.5 },
      volume: [{ group: 'peito', before: 4.5, after: 7.5 }],
    });
  });

  it('uma ficha pessoal nova não altera o volume do plano', () => {
    const out = executeTool('nova_ficha', { ...input, substitui_ficha_id: null }, ctx(2));
    expect(out.proposal).toMatchObject({
      kind: 'nova',
      ficha: { per_week: 0 },
      volume: [],
      risks: [],
    });
  });

  it('plano importado mantém descanso e aquecimento escritos; sem eles, o padrão do app', () => {
    const out = executeTool(
      'nova_ficha',
      {
        ...input,
        substitui_ficha_id: null,
        exercicios: [
          {
            exercicio_id: 'remada-unilateral',
            series: 3,
            repeticoes_min: 8,
            repeticoes_max: 10,
            descanso_segundos: 120,
            aquecimento: 2,
          },
          {
            exercicio_id: 'elevacao-lateral',
            series: 3,
            repeticoes_min: 12,
            repeticoes_max: 15,
            descanso_segundos: null,
            aquecimento: null,
          },
        ],
      },
      ctx(1),
    );
    expect(out.proposal).toMatchObject({
      kind: 'nova',
      ficha: {
        items: [
          { exercise_id: 'remada-unilateral', rest_sec: 120, warmup_sets: 2 },
          { exercise_id: 'elevacao-lateral', rest_sec: 90 },
        ],
      },
    });
    const items = (out.proposal as { ficha: { items: { warmup_sets?: number }[] } }).ficha.items;
    expect(items[1]).not.toHaveProperty('warmup_sets');
    expect(out.result).toContain('2 aquecimento + 3x8-10, descanso 120 s');
    const bad = executeTool(
      'nova_ficha',
      { ...input, exercicios: [{ ...input.exercicios[0], aquecimento: 9 }] },
      ctx(1),
    );
    expect(bad.proposal).toBeNull();
  });

  it('substituir uma ficha pessoal também fica fora do volume do plano', () => {
    const out = executeTool('nova_ficha', input, ctx(0));
    expect(out.proposal).toMatchObject({
      kind: 'nova',
      ficha: { per_week: 0 },
      volume: [],
      risks: [],
    });
  });
});

describe('agente: só oferece mudanças que podem ser salvas no banco', () => {
  const item = {
    exercise_id: 'supino-reto-barra',
    sets: 3,
    target_min: 8,
    target_max: 12,
    rest_sec: 120,
  };
  const ctx: AgentContext = {
    ...context(mariana),
    fichas: [{ id: 'r1', name: 'Peito', items: [item], per_week: 1 }],
    volume: { peito: 3 },
  };

  it.each([
    { tipo: 'series', series: 0 },
    { tipo: 'series', series: 13 },
    { tipo: 'series', series: 3.5 },
    { tipo: 'descanso', descanso_segundos: -1 },
    { tipo: 'descanso', descanso_segundos: 601 },
    { tipo: 'repeticoes', repeticoes_min: 0 },
    { tipo: 'repeticoes', repeticoes_max: 3601 },
    { tipo: 'repeticoes', repeticoes_min: 15, repeticoes_max: 10 },
    { tipo: 'repeticoes', repeticoes_min: '10' },
    { tipo: 'trocar', novo_exercicio_id: 'exercicio-inventado' },
  ])('rejeita edição inválida: %j', (mudanca) => {
    const before = structuredClone(ctx);
    const out = executeTool(
      'editar_ficha',
      { ficha_id: 'r1', mudancas: [{ exercicio_id: item.exercise_id, ...mudanca }] },
      ctx,
    );
    expect(out.proposal).toBeNull();
    expect(out.result).toMatch(/^Não foi:/);
    expect(ctx).toEqual(before);
  });

  it('aceita séries, repetições e descanso nos limites do banco', () => {
    const out = executeTool(
      'editar_ficha',
      {
        ficha_id: 'r1',
        mudancas: [
          { tipo: 'series', exercicio_id: item.exercise_id, series: 12 },
          {
            tipo: 'repeticoes',
            exercicio_id: item.exercise_id,
            repeticoes_min: 1,
            repeticoes_max: 3600,
          },
          { tipo: 'descanso', exercicio_id: item.exercise_id, descanso_segundos: 600 },
        ],
      },
      ctx,
    );
    expect(out.proposal).toMatchObject({
      kind: 'ficha',
      after: { items: [{ sets: 12, target_min: 1, target_max: 3600, rest_sec: 600 }] },
    });
  });

  it('preserva exercícios pessoais existentes ao mudar outra parte da ficha', () => {
    const out = executeTool(
      'editar_ficha',
      { ficha_id: 'r1', mudancas: [{ tipo: 'series', exercicio_id: item.exercise_id, series: 4 }] },
      {
        ...ctx,
        fichas: [{ ...ctx.fichas[0]!, items: [item, { ...item, exercise_id: 'meu-exercicio' }] }],
      },
    );
    expect(out.proposal).toMatchObject({
      kind: 'ficha',
      after: { items: [{ sets: 4 }, { exercise_id: 'meu-exercicio', sets: 3 }] },
    });
  });

  it.each([
    { series: 0 },
    { series: 13 },
    { series: '3' },
    { repeticoes_min: 20, repeticoes_max: 10 },
    { exercicio_id: 'exercicio-inventado' },
  ])('rejeita ficha nova inválida: %j', (invalid) => {
    const out = executeTool(
      'nova_ficha',
      {
        nome: 'Peito',
        exercicios: [
          {
            exercicio_id: item.exercise_id,
            series: 3,
            repeticoes_min: 8,
            repeticoes_max: 12,
            ...invalid,
          },
        ],
        substitui_ficha_id: null,
      },
      ctx,
    );
    expect(out.proposal).toBeNull();
  });

  it.each([{ nome: ' ' }, { nome: 'x'.repeat(81) }, { exercicios: [] }, { exercicios: [null] }])(
    'rejeita nome ou lista de exercícios inválidos: %j',
    (invalid) => {
      const out = executeTool(
        'nova_ficha',
        {
          nome: 'Peito',
          exercicios: [
            { exercicio_id: item.exercise_id, series: 3, repeticoes_min: 8, repeticoes_max: 12 },
          ],
          substitui_ficha_id: null,
          ...invalid,
        },
        ctx,
      );
      expect(out.proposal).toBeNull();
    },
  );

  it.each([
    { dias_academia: 0 },
    { dias_academia: 7 },
    { dias_academia: 2.5 },
    { fichas: 1 },
    { divisao: 'grupos', fichas: 2 },
    { fichas: 6 },
    { minutos: 0 },
    { minutos: -10 },
    { minutos: 30.5 },
  ])('rejeita parâmetros inválidos de plano: %j', (invalid) => {
    expect(executeTool('propor_plano', invalid, ctx).proposal).toBeNull();
  });
});

describe('mostrar_execucao', () => {
  it('mostra imagens e dicas do exercício no chat, sem virar proposta para salvar', () => {
    const out = executeTool('mostrar_execucao', { exercicio_id: 'face-pull' }, context(mariana));
    expect(out.proposal).toEqual({ kind: 'execucao', exercise_id: 'face-pull' });
    expect(out.level).toBe(1);
    expect(out.result).toContain('Face pull na polia');
    const fora = executeTool('mostrar_execucao', { exercicio_id: 'inventado' }, context(mariana));
    expect(fora.proposal).toBeNull();
  });
});

describe('propor_plano com o número de dias da pessoa', () => {
  const pedido = {
    foco: ['pernas'],
    dias_academia: 5,
    divisao: null,
    fichas: 5,
    objetivo: null,
    nivel: null,
    minutos: null,
    motivo: 'ABCDE com foco em anterior, posterior e glúteos',
  };
  const ctx = () => context({ ...mariana, returning: false, run_days: 0 });

  it('quando o gerador sugere menos dias, o Waltér fica sabendo e pode oferecer manter', () => {
    const out = executeTool('propor_plano', { ...pedido, forcar_dias: false }, ctx());
    const plan = (out.proposal as { plan: { gym_per_week: number } }).plan;
    expect(plan.gym_per_week).toBe(4);
    expect(out.result).toContain('A pessoa pediu 5 dias e o gerador sugeriu 4');
  });

  it('com forcar_dias, os 5 dias ficam e cada ficha, glúteos inclusive, cai na semana', () => {
    const out = executeTool('propor_plano', { ...pedido, forcar_dias: true }, ctx());
    const p = out.proposal as {
      after: { force_gym_days: boolean };
      plan: { gym_per_week: number; days: { kind: string; split_key: string | null }[] };
    };
    expect(p.after.force_gym_days).toBe(true);
    expect(p.plan.gym_per_week).toBe(5);
    expect(p.plan.days.filter((d) => d.kind === 'gym').map((d) => d.split_key)).toContain(
      'gluteos',
    );
    expect(out.result).not.toContain('gerador sugeriu');
  });
});
