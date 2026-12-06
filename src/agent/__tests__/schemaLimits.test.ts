import { describe, expect, it } from 'vitest';
import { SERVER_TOOLS } from '../serverTools';
import { AGENT_TOOLS } from '../tools';

/**
 * The API refuses strict tools with more than 16 nullable or union parameters in all: the
 * assistant went down on 04/12/2026 with 18 ("too many parameters with union types").
 */
function unions(schema: unknown): number {
  if (!schema || typeof schema !== 'object') return 0;
  const s = schema as Record<string, unknown>;
  let n = Array.isArray(s.type) || Array.isArray(s.anyOf) ? 1 : 0;
  for (const value of Object.values(s)) {
    if (Array.isArray(value)) for (const v of value) n += unions(v);
    else if (value && typeof value === 'object') n += unions(value);
  }
  return n;
}

describe('limites das ferramentas na API', () => {
  it('no máximo 16 parâmetros anuláveis ou união somando todas as ferramentas', () => {
    const total = [...AGENT_TOOLS, ...SERVER_TOOLS].reduce((n, t) => n + unions(t.input_schema), 0);
    expect(total).toBeLessThanOrEqual(16);
  });
});
