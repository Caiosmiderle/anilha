/**
 * The assistant's request log keeps the whole request, up to 4000 characters: a pasted plan
 * used to be cut at 300 and could not be read back.
 */
import type { PGlite } from '@electric-sql/pglite';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { callRpc, createUser, openDatabase, type Claims } from '../../server/pg';

const ANA = '00000000-0000-4000-8000-0000000003b1';
const claims = (sub: string): Claims => ({ sub, role: 'authenticated' });
let db: PGlite;

beforeAll(async () => {
  db = await openDatabase();
  await createUser(db, ANA, 'ana-pedido@test.dev');
});
afterAll(async () => {
  await db.close();
});

describe('agent_log_request', () => {
  it('guarda o pedido inteiro até 4000 caracteres e corta o resto', async () => {
    const plano = 'TREINO A - SUPERIOR\n1. Remada unilateral com halter 3x8-10\n'.repeat(60);
    expect(plano.length).toBeGreaterThan(3000);
    await callRpc(db, claims(ANA), 'agent_log_request', {
      p_pedido: plano.slice(0, 3500),
      p_categoria: 'conversa',
      p_nivel: 0,
      p_resultado: 'conversa',
      p_avisos: 0,
    });
    await callRpc(db, claims(ANA), 'agent_log_request', {
      p_pedido: 'x'.repeat(5000),
      p_categoria: 'conversa',
      p_nivel: 0,
      p_resultado: 'conversa',
      p_avisos: 0,
    });
    const rows = await db.query<{ n: number }>(
      'select char_length(pedido) as n from public.agent_requests where user_id = $1 order by n',
      [ANA],
    );
    expect(rows.rows.map((r) => Number(r.n))).toEqual([3500, 4000]);
  });
});
