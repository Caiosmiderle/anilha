import type { SessionItemRow, SessionRow } from './types';

/** The same planned exercise swapped for the same one, in the last finished workouts. */
export interface RepeatedSwap {
  original: string;
  replacement: string;
  times: number;
}

/** Two workouts in a row is a habit, not a one-off (busy machine, a sore day). */
export const SWAP_HABIT = 2;

/**
 * Exercises of this ficha that the person swapped for the same one in each of the last
 * `need` finished workouts of the ficha. The app offers to make the swap the default.
 */
export function repeatedSwaps(
  sessions: readonly Pick<SessionRow, 'id' | 'routine_id' | 'status' | 'started_at' | 'deleted'>[],
  items: readonly Pick<
    SessionItemRow,
    'session_id' | 'exercise_id' | 'original_exercise_id' | 'deleted'
  >[],
  routineId: string,
  routineExerciseIds: readonly string[],
  need = SWAP_HABIT,
): RepeatedSwap[] {
  const last = sessions
    .filter((s) => !s.deleted && s.status === 'done' && s.routine_id === routineId)
    .sort((a, b) => b.started_at - a.started_at)
    .slice(0, need);
  if (last.length < need) return [];
  const out: RepeatedSwap[] = [];
  for (const original of new Set(routineExerciseIds)) {
    let replacement: string | null = null;
    let ok = true;
    for (const s of last) {
      const swapped = items.find(
        (i) =>
          !i.deleted &&
          i.session_id === s.id &&
          i.original_exercise_id === original &&
          i.exercise_id !== original,
      );
      if (!swapped || (replacement !== null && swapped.exercise_id !== replacement)) {
        ok = false;
        break;
      }
      replacement = swapped.exercise_id;
    }
    if (ok && replacement && !routineExerciseIds.includes(replacement))
      out.push({ original, replacement, times: need });
  }
  return out;
}

/** The planned exercise the person always swaps, replaced in a list of exercise ids. */
export function preferred(id: string, prefs: Readonly<Record<string, string>> | undefined) {
  return prefs?.[id] ?? id;
}
