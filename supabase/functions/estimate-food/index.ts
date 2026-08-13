// ComaBEM — estimate-food
// Recebe a descrição de uma refeição em texto livre e devolve os itens
// com valores nutricionais estimados por IA.
//
// Provedores (nesta ordem de preferência):
//   1. GEMINI_API_KEY  -> Google Gemini (tem cota gratuita no AI Studio)
//   2. ANTHROPIC_API_KEY -> Claude (exige créditos)
// As chaves ficam APENAS aqui no servidor, nunca no APK.

import Anthropic from "npm:@anthropic-ai/sdk";

const GEMINI_KEY = Deno.env.get("GEMINI_API_KEY");
const ANTHROPIC_KEY = Deno.env.get("ANTHROPIC_API_KEY");
// Alias "-latest": o Google descontinua versões numeradas (gemini-2.0-flash
// virou 404), mas o alias continua apontando para o modelo Flash atual.
const GEMINI_MODEL = Deno.env.get("GEMINI_MODEL") ?? "gemini-flash-latest";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

const itemProperties = {
  name: {
    type: "string",
    description:
      "Nome do alimento em português com a quantidade, ex: 'Peito de frango cozido (200 g)'",
  },
  quantity_g: {
    type: "number",
    description: "Quantidade consumida em gramas (ou ml)",
  },
  kcal: { type: "number", description: "Calorias TOTAIS do item" },
  protein_g: { type: "number", description: "Proteína total em g" },
  carbs_g: { type: "number", description: "Carboidrato total em g" },
  fat_g: { type: "number", description: "Gordura total em g" },
} as const;

const requiredItemFields = [
  "name",
  "quantity_g",
  "kcal",
  "protein_g",
  "carbs_g",
  "fat_g",
];

const systemPrompt =
  `Você é um nutricionista especialista em composição de alimentos brasileiros (referência: Tabela TACO/Unicamp).
O usuário descreve uma refeição em texto livre. Estime os valores nutricionais de cada alimento identificado.

Regras:
- Retorne os valores TOTAIS de cada item para a quantidade consumida (não por 100 g).
- Uma quantidade se aplica APENAS ao alimento que ela acompanha, nunca ao prato inteiro.
  Ex: "200 g de frango com cenoura" = 200 g de frango MAIS uma porção de cenoura
  (não 200 g somando os dois). Nunca divida uma quantidade declarada entre vários alimentos.
- Se a quantidade de algum alimento não for informada, assuma uma porção típica brasileira
  e diga em notes qual porção você assumiu.
- Se o método de preparo não for informado, assuma o mais comum (ex: arroz cozido, frango grelhado).
- Separe pratos compostos em itens individuais quando fizer sentido (ex: "frango com cenoura" = frango + cenoura).
- Priorize a precisão da PROTEÍNA: é a informação mais importante para este usuário.
- Se a descrição não contiver nenhum alimento, retorne items vazio e explique em notes.`;

/// Estimativa via Google Gemini (cota gratuita no AI Studio).
async function estimateWithGemini(description: string) {
  const url =
    `https://generativelanguage.googleapis.com/v1beta/models/${GEMINI_MODEL}:generateContent?key=${GEMINI_KEY}`;

  const res = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      systemInstruction: { parts: [{ text: systemPrompt }] },
      contents: [{ role: "user", parts: [{ text: description }] }],
      generationConfig: {
        temperature: 0.2,
        responseMimeType: "application/json",
        responseSchema: {
          type: "OBJECT",
          properties: {
            items: {
              type: "ARRAY",
              items: {
                type: "OBJECT",
                properties: {
                  name: { type: "STRING" },
                  quantity_g: { type: "NUMBER" },
                  kcal: { type: "NUMBER" },
                  protein_g: { type: "NUMBER" },
                  carbs_g: { type: "NUMBER" },
                  fat_g: { type: "NUMBER" },
                },
                required: requiredItemFields,
              },
            },
            notes: { type: "STRING" },
          },
          required: ["items", "notes"],
        },
      },
    }),
  });

  if (!res.ok) {
    const detail = await res.text();
    throw new Error(`Gemini ${res.status}: ${detail.slice(0, 300)}`);
  }

  const data = await res.json();
  const text = data?.candidates?.[0]?.content?.parts?.[0]?.text;
  if (!text) throw new Error("Gemini retornou resposta vazia");
  return JSON.parse(text);
}

/// Estimativa via Claude (usada quando não há chave do Gemini).
async function estimateWithClaude(description: string) {
  const anthropic = new Anthropic({ apiKey: ANTHROPIC_KEY! });

  const msg = await anthropic.messages.create({
    model: "claude-opus-5",
    max_tokens: 16000,
    output_config: {
      effort: "low",
      format: {
        type: "json_schema",
        schema: {
          type: "object",
          properties: {
            items: {
              type: "array",
              items: {
                type: "object",
                properties: itemProperties,
                required: requiredItemFields,
                additionalProperties: false,
              },
            },
            notes: { type: "string" },
          },
          required: ["items", "notes"],
          additionalProperties: false,
        },
      },
    },
    system: systemPrompt,
    messages: [{ role: "user", content: description }],
  });

  if (msg.stop_reason === "refusal") {
    throw new Error("refusal");
  }
  const text = msg.content.find((b) => b.type === "text")?.text;
  if (!text) throw new Error("Claude retornou resposta vazia");
  return JSON.parse(text);
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (!GEMINI_KEY && !ANTHROPIC_KEY) {
    return json({
      error:
        "Nenhuma IA configurada. Configure GEMINI_API_KEY (gratuita) nos segredos do projeto.",
    }, 503);
  }

  try {
    const { description } = await req.json();
    if (
      typeof description !== "string" ||
      description.trim().length === 0 ||
      description.length > 600
    ) {
      return json({ error: "Descrição inválida (1 a 600 caracteres)." }, 400);
    }
    const prompt = description.trim();

    let result: unknown;
    if (GEMINI_KEY) {
      try {
        result = await estimateWithGemini(prompt);
      } catch (e) {
        console.error("gemini falhou:", e);
        if (!ANTHROPIC_KEY) throw e;
        result = await estimateWithClaude(prompt);
      }
    } else {
      result = await estimateWithClaude(prompt);
    }

    return json(result);
  } catch (e) {
    const detail = e instanceof Error ? e.message : String(e);
    console.error("estimate-food error:", detail);
    if (detail.includes("credit balance")) {
      return json({
        error:
          "A IA está sem créditos. Configure a chave gratuita do Gemini nos segredos do projeto.",
      }, 402);
    }
    return json(
      { error: "Falha ao estimar os nutrientes. Tente novamente." },
      500,
    );
  }
});
