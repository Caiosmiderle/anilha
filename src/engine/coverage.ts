import type { ExerciseDef, Muscle } from './types';

/** Muscles by body region, in the order the chart shows them. */
export const REGIONS: { id: string; label: string; muscles: Muscle[] }[] = [
  { id: 'peito', label: 'Peito', muscles: ['peito'] },
  { id: 'costas', label: 'Costas', muscles: ['costas', 'lombar'] },
  {
    id: 'ombros',
    label: 'Ombros',
    muscles: ['ombro_anterior', 'ombro_lateral', 'ombro_posterior', 'trapezio'],
  },
  { id: 'bracos', label: 'Braços', muscles: ['biceps', 'triceps', 'antebraco'] },
  {
    id: 'pernas',
    label: 'Pernas',
    muscles: ['quadriceps', 'posterior_coxa', 'gluteos', 'adutores', 'panturrilha'],
  },
  { id: 'core', label: 'Abdômen', muscles: ['abdomen'] },
];

export interface MuscleShare {
  muscle: Muscle;
  /** Sets where it is a main muscle count 1; where it only helps, half. */
  sets: number;
  direct: number;
  helper: number;
}

export interface RegionCoverage {
  id: string;
  label: string;
  muscles: MuscleShare[];
}

/**
 * Which muscles a ficha (or a workout) works, by region. Only regions with a main muscle in
 * it are listed, so a muscle of that region with zero sets stands out.
 */
export function muscleCoverage(
  items: readonly { exercise_id: string; sets: number }[],
  exercises: ReadonlyMap<string, Pick<ExerciseDef, 'muscles' | 'secondary_muscles'>>,
): RegionCoverage[] {
  const direct = new Map<Muscle, number>();
  const helper = new Map<Muscle, number>();
  for (const it of items) {
    const e = exercises.get(it.exercise_id);
    if (!e || it.sets <= 0) continue;
    for (const m of e.muscles) direct.set(m, (direct.get(m) ?? 0) + it.sets);
    for (const m of e.secondary_muscles ?? [])
      if (!e.muscles.includes(m)) helper.set(m, (helper.get(m) ?? 0) + it.sets);
  }
  return REGIONS.filter((r) => r.muscles.some((m) => (direct.get(m) ?? 0) > 0)).map((r) => ({
    id: r.id,
    label: r.label,
    muscles: r.muscles.map((m) => {
      const d = direct.get(m) ?? 0;
      const h = helper.get(m) ?? 0;
      return { muscle: m, sets: d + h / 2, direct: d, helper: h };
    }),
  }));
}
