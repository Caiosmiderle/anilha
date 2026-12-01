import { describe, expect, it } from 'vitest';
import { muscleCoverage } from '../coverage';
import { EXERCISES_BY_ID } from '../exercises';

describe('músculos da ficha', () => {
  it('ombro só com desenvolvimento e elevação lateral deixa o posterior sem trabalho', () => {
    const regions = muscleCoverage(
      [
        { exercise_id: 'desenvolvimento-halteres-sentado', sets: 3 },
        { exercise_id: 'elevacao-lateral', sets: 3 },
      ],
      EXERCISES_BY_ID,
    );
    const ombros = regions.find((r) => r.id === 'ombros');
    expect(ombros?.muscles.find((m) => m.muscle === 'ombro_lateral')?.sets).toBe(6);
    expect(ombros?.muscles.find((m) => m.muscle === 'ombro_anterior')?.sets).toBe(3);
    expect(ombros?.muscles.find((m) => m.muscle === 'ombro_posterior')?.sets).toBe(0);
    // Tríceps só ajuda: aparece pela metade, mas braços não viram região (nenhum principal).
    expect(regions.map((r) => r.id)).toEqual(['ombros']);
  });

  it('músculo que ajuda conta meia série; região só entra com músculo principal', () => {
    const regions = muscleCoverage(
      [
        { exercise_id: 'supino-reto-barra', sets: 4 },
        { exercise_id: 'triceps-polia', sets: 3 },
      ],
      EXERCISES_BY_ID,
    );
    expect(regions.map((r) => r.id)).toEqual(['peito', 'bracos']);
    const triceps = regions[1]?.muscles.find((m) => m.muscle === 'triceps');
    expect(triceps).toEqual({ muscle: 'triceps', sets: 5, direct: 3, helper: 4 });
    expect(regions[1]?.muscles.find((m) => m.muscle === 'biceps')?.sets).toBe(0);
  });
});
