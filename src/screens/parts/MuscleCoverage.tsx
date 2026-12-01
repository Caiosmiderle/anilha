import { muscleCoverage } from '../../engine/coverage';
import { MUSCLE_LABEL } from '../../engine/taxonomy';
import type { ExerciseDef } from '../../engine/types';

const label = (m: keyof typeof MUSCLE_LABEL) =>
  MUSCLE_LABEL[m].charAt(0).toUpperCase() + MUSCLE_LABEL[m].slice(1);
const fmt = (n: number) => n.toLocaleString('pt-BR', { maximumFractionDigits: 1 });

/**
 * Which muscles the ficha works, by region: the main muscle counts each set, a helper half.
 * A muscle of a worked region with nothing at all is marked, so a gap shows at a glance.
 */
export function MuscleCoverage({
  items,
  exMap,
}: {
  items: { exercise_id: string; sets: number }[];
  exMap: ReadonlyMap<string, Pick<ExerciseDef, 'muscles' | 'secondary_muscles'>>;
}) {
  const regions = muscleCoverage(items, exMap);
  if (!regions.length) return null;
  const max = Math.max(1, ...regions.flatMap((r) => r.muscles.map((m) => m.sets)));
  return (
    <section className="hb-widget coverage" aria-label="Músculos da ficha">
      <div className="hb-widget-body stack">
        <div>
          <h2 className="section-title">Músculos da ficha</h2>
          <p className="t-caption" style={{ margin: 0 }}>
            Séries por músculo. Quando o músculo só ajuda, conta meia série.
          </p>
        </div>
        {regions.map((r) => (
          <div key={r.id} className="coverage-region">
            <h3 className="t-label">{r.label}</h3>
            <ul className="coverage-list">
              {r.muscles.map((m) => (
                <li key={m.muscle} className="coverage-row" data-empty={m.sets === 0 || undefined}>
                  <span className="coverage-name">{label(m.muscle)}</span>
                  <span className="coverage-bar" aria-hidden="true">
                    <i style={{ width: `${(m.sets / max) * 100}%` }} />
                  </span>
                  <span className="coverage-value">
                    {m.sets === 0
                      ? 'sem trabalho'
                      : `${fmt(m.sets)} ${m.sets === 1 ? 'série' : 'séries'}`}
                  </span>
                </li>
              ))}
            </ul>
          </div>
        ))}
      </div>
    </section>
  );
}
