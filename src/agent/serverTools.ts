/**
 * Tools that run inside the agent function, never on the phone. Today only the supplement
 * manual: its text lives in the private table public.agent_knowledge (service role only),
 * outside this public repository. Here are just the topic ids and titles.
 */
export const SUPPLEMENT_SOURCE = 'Manual dos Suplementos, de Caio Bottura (2017)';

export const SUPPLEMENT_TOPICS: Record<string, string> = {
  '2': 'Introdução: como ler estudos e o que esperar de suplementos',
  '3': 'Proteínas: visão geral',
  '3.1': 'Qualidade das proteínas',
  '3.2': 'Quanto de proteína por dia',
  '3.3': 'Whey: proteínas do soro do leite (concentrado, isolado, hidrolisado)',
  '3.4': 'Outras proteínas do leite (caseína)',
  '3.5': 'Outras proteínas em pó (vegetais, albumina, carne)',
  '3.6': 'Proteínas: conclusão',
  '4': 'Aminoácidos: visão geral',
  '4.1': 'BCAA e leucina',
  '4.2': 'Creatina',
  '4.3': 'Glutamina',
  '4.4': 'Beta-alanina',
  '4.5': 'Citrulina',
  '4.6': 'Carnitina',
  '4.7': 'Taurina',
  '4.8': 'Tirosina',
  '4.9': 'N-acetilcisteína (NAC)',
  '4.10': 'Arginina',
  '4.11': 'Teanina',
  '5': 'Estimulantes e termogênicos: visão geral',
  '5.1': 'Cafeína (e efedrina)',
  '5.2': 'Ioimbina',
  '5.3': 'Extrato de chá verde',
  '6': 'Estimulantes de testosterona: visão geral',
  '6.1': 'Tribulus terrestris',
  '6.2': 'Maca peruana',
  '6.3': 'Ashwagandha',
  '6.4': 'Feno-grego',
  '6.5': 'Ácido D-aspártico',
  '6.6': 'DHEA',
  '6.7': 'Indol-3-carbinol',
  '7': 'Essenciais: visão geral',
  '7.1': 'Multivitamínico, vitaminas e minerais',
  '7.2': 'Ômega-3',
  '7.3': 'Probióticos',
  '8': 'Sono: visão geral',
  '8.1': 'Melatonina',
  '8.2': 'GABA',
  '9': 'Carboidratos (maltodextrina, dextrose, no treino)',
  '11': 'Referências do manual',
};

export const SERVER_TOOLS = [
  {
    name: 'consultar_suplementos',
    description: `Lê trechos do ${SUPPLEMENT_SOURCE} para responder perguntas sobre suplementos. Chame antes de responder qualquer pergunta sobre suplemento, com até 3 temas. Devolve o texto do manual.`,
    input_schema: {
      type: 'object',
      properties: {
        temas: {
          type: 'array',
          description: Object.entries(SUPPLEMENT_TOPICS)
            .map(([id, title]) => `${id}: ${title}`)
            .join('; '),
          items: { type: 'string', enum: Object.keys(SUPPLEMENT_TOPICS) },
        },
      },
      required: ['temas'],
      additionalProperties: false,
    },
  },
] as const;

export const SERVER_TOOL_NAMES = SERVER_TOOLS.map((t) => t.name);
