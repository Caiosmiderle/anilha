import { addDays, diffDays } from './dates';
import { fmtLoad, fmtNum } from './format';
import { dropLoadTypos, type ExerciseLog } from './progression';

/**
 * Workout of the week: the finished session in the week where the person progressed the most
 * against the previous time of each exercise. Pure and deterministic; the iPhone has a port
 * (`WeekHighlight.swift`) checked against vectors generated from this file.
 */

/** Below this, a session's total gain is noise (about one rep on one exercise). */
export const HIGHLIGHT = {
  /** Smallest gain on one exercise that counts: about one more rep at the same load. */
  minGain: 0.025,
  /** Smallest sum of gains for the session to be the highlight (records only break ties). */
  minScore: 0.05,
  /**
   * This much or more in one go is a different machine or a fix in the log, not a week of
   * training (the same 50% the history marks as a big jump).
   */
  maxGain: 0.5,
  /** The previous time must be this recent; after a longer gap, coming back is not progress. */
  maxGapDays: 56,
  /** A new best for the exercise counts this much extra. */
  recordBonus: 0.05,
  /** Most reps for which the estimate means something. */
  maxReps: 30,
  items: 3,
} as const;

export interface HighlightExercise {
  id: string;
  name: string;
  /** Finished sessions of this exercise; on the same day, in the order they were done. */
  logs: ExerciseLog[];
}

export interface HighlightInput {
  /** Monday of the week (local date). */
  week_start: string;
  /** First day of the current plan, for "since the plan started". Null without a plan. */
  plan_start: string | null;
  sessions: { id: string; local_date: string; title: string }[];
  exercises: HighlightExercise[];
}

export interface HighlightSet {
  load_kg: number;
  reps: number;
}

export interface HighlightItem {
  exercise_id: string;
  name: string;
  from: HighlightSet;
  to: HighlightSet;
  /** Gain in estimated strength against the previous time (0.1 = 10%). */
  gain: number;
  /** Best ever for this exercise. */
  record: boolean;
  /** Gain since the first time in the current plan, when that is earlier than the previous time. */
  since_plan: number | null;
}

export interface WeekHighlight {
  session_id: string;
  local_date: string;
  title: string;
  score: number;
  items: HighlightItem[];
  /** One line for the card: the biggest gain. */
  headline: string;
  /** One line under it. */
  detail: string;
}

/**
 * Strength of the best set: Epley's estimate, load x (1 + reps / 30). It joins load and reps
 * in one number, so 14 kg x 12 against 16 kg x 10 compares fairly.
 */
export function bestSet(log: ExerciseLog): (HighlightSet & { strength: number }) | null {
  let best: (HighlightSet & { strength: number }) | null = null;
  for (const s of log.sets) {
    if (s.kind !== 'work' || s.load_kg == null || !(s.load_kg > 0)) continue;
    const reps = s.reps ?? 0;
    if (reps < 1 || reps > HIGHLIGHT.maxReps) continue;
    const strength = s.load_kg * (1 + reps / 30);
    if (best == null || strength > best.strength + 1e-9)
      best = { load_kg: s.load_kg, reps, strength };
  }
  return best;
}

function round4(n: number): number {
  return Math.round(n * 10000) / 10000;
}

function setText(s: HighlightSet): string {
  return `${fmtLoad(s.load_kg)} × ${fmtNum(s.reps)}`;
}

export function weekHighlight(input: HighlightInput): WeekHighlight | null {
  const end = addDays(input.week_start, 6);
  const inWeek = new Map(
    input.sessions
      .filter((s) => s.local_date >= input.week_start && s.local_date <= end)
      .map((s) => [s.id, s]),
  );
  const bySession = new Map<string, HighlightItem[]>();
  for (const ex of input.exercises) {
    // Same day: the order given (buildExerciseLogs keeps the order the sets were done in).
    const ordered = [...ex.logs]
      .sort((a, b) => a.local_date.localeCompare(b.local_date))
      .map((log) => ({ log, best: bestSet(log) }))
      .filter(
        (x): x is { log: ExerciseLog; best: HighlightSet & { strength: number } } => x.best != null,
      );
    // A typo between two sessions that agree (5, 40, 6 kg) is not progress.
    const clean = dropLoadTypos(ordered.map((x) => ({ ...x, load: x.best.load_kg })));
    clean.forEach((cur, i) => {
      if (i === 0 || !inWeek.has(cur.log.session_id)) return;
      const prev = clean[i - 1] as (typeof clean)[number];
      if (diffDays(prev.log.local_date, cur.log.local_date) > HIGHLIGHT.maxGapDays) return;
      const gain = cur.best.strength / prev.best.strength - 1;
      if (gain < HIGHLIGHT.minGain - 1e-9 || gain >= HIGHLIGHT.maxGain - 1e-9) return;
      const before = Math.max(...clean.slice(0, i).map((x) => x.best.strength));
      const first =
        input.plan_start == null
          ? undefined
          : clean.find((x) => x.log.local_date >= input.plan_start!);
      const sincePlan =
        first && clean.indexOf(first) < i - 1
          ? round4(cur.best.strength / first.best.strength - 1)
          : null;
      const items = bySession.get(cur.log.session_id) ?? [];
      items.push({
        exercise_id: ex.id,
        name: ex.name,
        from: { load_kg: prev.best.load_kg, reps: prev.best.reps },
        to: { load_kg: cur.best.load_kg, reps: cur.best.reps },
        gain: round4(gain),
        record: cur.best.strength > before + 1e-9,
        since_plan: sincePlan,
      });
      bySession.set(cur.log.session_id, items);
    });
  }
  let best: WeekHighlight | null = null;
  // Oldest first, so a tie goes to the latest workout.
  const candidates = [...inWeek.values()].sort(
    (a, b) => a.local_date.localeCompare(b.local_date) || a.id.localeCompare(b.id),
  );
  for (const session of candidates) {
    const id = session.id;
    const items = bySession.get(id);
    if (!items) continue;
    const gains = round4(items.reduce((sum, it) => sum + it.gain, 0));
    if (gains < HIGHLIGHT.minScore - 1e-9) continue;
    const score = round4(
      items.reduce((sum, it) => sum + it.gain + (it.record ? HIGHLIGHT.recordBonus : 0), 0),
    );
    if (best != null && score < best.score) continue;
    const top = [...items]
      .sort((a, b) => b.gain - a.gain || a.name.localeCompare(b.name))
      .slice(0, HIGHLIGHT.items);
    const lead = top[0] as HighlightItem;
    const pct = (g: number) => `${Math.round(g * 100)}%`;
    const others = items.length - 1;
    best = {
      session_id: id,
      local_date: session.local_date,
      title: session.title,
      score,
      items: top,
      headline: `${lead.name}: ${setText(lead.from)} para ${setText(lead.to)}`,
      detail: [
        `+${pct(lead.gain)} de força estimada${lead.record ? ', seu melhor até hoje' : ''}`,
        lead.since_plan != null ? `+${pct(lead.since_plan)} desde o começo do plano` : null,
        others > 0 ? `e mais ${others} ${others === 1 ? 'exercício' : 'exercícios'} subindo` : null,
      ]
        .filter(Boolean)
        .join(', ')
        .concat('.'),
    };
  }
  return best;
}
