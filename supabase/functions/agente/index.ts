// Supabase Edge Function (Deno): the training assistant. The phone sends the conversation,
// with the results of the tools it ran on the person's own data; this checks the account
// and today's limit (agent_begin_turn), calls Claude with the instructions and tools fixed
// here and returns the reply. Nothing of the conversation is stored on the server.
import Anthropic from 'npm:@anthropic-ai/sdk@1.1.0';
import { createClient } from 'npm:@supabase/supabase-js@2';
import { SERVER_TOOLS, SYSTEM, TOOLS } from './config.ts';

const MODEL = 'claude-haiku-5-5';
const MAX_BODY = 200_000;
const SERVER_NAMES = new Set(SERVER_TOOLS.map((t) => t.name));
const MAX_ROUNDS = 3;
const MAX_KNOWLEDGE = 40_000;

type Block = Anthropic.ContentBlock;
const isServerTool = (b: Block) => b.type === 'tool_use' && SERVER_NAMES.has(b.name);

/** Reads the manual sections with the service key: the table is closed to everyone else. */
async function consultar(input: unknown): Promise<string> {
  const temas = (input as { temas?: unknown })?.temas;
  if (!Array.isArray(temas) || !temas.length) return 'Nenhum tema pedido.';
  const admin = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
    { auth: { persistSession: false } },
  );
  const { data, error } = await admin
    .from('agent_knowledge')
    .select('id, title, body')
    .eq('source', 'suplementos')
    .in('id', temas.slice(0, 3).map(String))
    .order('ord');
  if (error || !data?.length) return 'O manual não está disponível agora. Diga isso à pessoa.';
  let text = 'Fonte: Manual dos Suplementos, de Caio Bottura (2017).';
  for (const row of data) text += `\n\n## ${row.id} ${row.title}\n${row.body}`;
  return text.slice(0, MAX_KNOWLEDGE);
}

const CORS = {
  'access-control-allow-origin': '*',
  'access-control-allow-headers': 'authorization, x-client-info, apikey, content-type',
  'access-control-allow-methods': 'POST, OPTIONS',
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, 'content-type': 'application/json' },
  });
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS });
  if (req.method !== 'POST') return json({ error: 'use POST' }, 405);
  const auth = req.headers.get('authorization') ?? '';
  if (!auth.startsWith('Bearer ')) return json({ error: 'Entre na sua conta' }, 401);

  const raw = await req.text();
  if (raw.length > MAX_BODY) return json({ error: 'Conversa longa demais: comece outra' }, 413);
  let messages: Anthropic.MessageParam[];
  try {
    messages = (JSON.parse(raw) as { messages: Anthropic.MessageParam[] }).messages;
    if (!Array.isArray(messages) || !messages.length || messages.length > 40) throw new Error();
  } catch {
    return json({ error: 'Pedido inválido' }, 400);
  }

  // As the person: the database checks the beta and the limit with their own login.
  const supabase = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_ANON_KEY') ?? '',
    { global: { headers: { Authorization: auth } }, auth: { persistSession: false } },
  );
  const begin = await supabase.rpc('agent_begin_turn');
  if (begin.error) {
    const limit = begin.error.hint === 'limite';
    return json(
      { error: limit ? 'Você chegou ao limite de hoje. Amanhã tem mais.' : begin.error.message },
      limit ? 429 : 403,
    );
  }

  const client = new Anthropic({ apiKey: Deno.env.get('ANTHROPIC_API_KEY') });
  const tools = ([...TOOLS, ...SERVER_TOOLS] as unknown as Anthropic.Tool[]).map((t) => ({
    ...t,
    strict: true,
  }));
  let res: Anthropic.Message | undefined;
  let input = 0;
  let output = 0;
  let convo = messages;
  try {
    // Server tools (the manual) are answered here and the model goes on; the phone only ever
    // sees the final message, so its history stays valid.
    for (let round = 0; round < MAX_ROUNDS; round += 1) {
      res = await client.messages.create({
        model: MODEL,
        max_tokens: 4000,
        // The catalog and the rules are the same in every call: cached after the first.
        system: [{ type: 'text', text: SYSTEM, cache_control: { type: 'ephemeral' } }],
        tools,
        messages: convo,
      });
      input += res.usage.input_tokens + (res.usage.cache_read_input_tokens ?? 0);
      output += res.usage.output_tokens;
      const server = res.content.filter(isServerTool);
      const phoneTool = res.content.some((b) => b.type === 'tool_use' && !isServerTool(b));
      if (res.stop_reason !== 'tool_use' || !server.length || phoneTool) break;
      const results = await Promise.all(
        server.map(async (b) => ({
          type: 'tool_result' as const,
          tool_use_id: (b as Anthropic.ToolUseBlock).id,
          content: await consultar((b as Anthropic.ToolUseBlock).input),
        })),
      );
      convo = [
        ...convo,
        { role: 'assistant', content: res.content },
        { role: 'user', content: results },
      ];
    }
  } catch (err) {
    console.error('agente: modelo', (err as Error).message);
    return json({ error: 'O assistente não respondeu agora. Tente de novo em instantes.' }, 502);
  }
  if (!res)
    return json({ error: 'O assistente não respondeu agora. Tente de novo em instantes.' }, 502);

  await supabase.rpc('agent_end_turn', { p_input: input, p_output: output });

  const content = res.content.filter((b) => !isServerTool(b));
  const stop =
    res.stop_reason === 'tool_use' && !content.some((b) => b.type === 'tool_use')
      ? 'end_turn'
      : (res.stop_reason ?? 'unknown');
  let text = '';
  for (const block of content) if (block.type === 'text') text += block.text;
  if (!text && !content.some((b) => b.type === 'tool_use')) {
    text = 'Não consegui consultar o manual agora. Tente de novo em instantes.';
  }
  if (res.stop_reason === 'refusal' && !text) {
    text = 'Com isso eu não consigo ajudar aqui. Posso ajudar com o seu treino.';
  }
  return json({ text, stop, assistant: content.length ? content : [{ type: 'text', text }] });
});
