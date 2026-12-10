// Voces de Gemini: un estilo propio, sin imitar la voz de nadie.
export const VOCES = {
  hombre: {
    voz: "Charon",
    estilo:
      "Mayordomo digital sereno, formal y educado, con ritmo pausado. Español latinoamericano.",
  },
  mujer: {
    voz: "Kore",
    estilo:
      "Asistente ágil, directa, segura y cercana, con ritmo vivo. Español latinoamericano.",
  },
} as const;

export type Voz = keyof typeof VOCES;

export function validar(cuerpo: unknown): { texto: string; voz: Voz } | null {
  const { texto, voz } = (cuerpo ?? {}) as Record<string, unknown>;
  if (typeof texto !== "string" || !texto.trim() || texto.length > 600) return null;
  if (voz !== "hombre" && voz !== "mujer") return null;
  return { texto, voz };
}

export const peticion = (modelo: string, texto: string, voz: Voz) => ({
  model: modelo,
  store: false, // que Google no guarde la conversación
  input: [{
    type: "user_input",
    content: [{
      type: "text",
      text: texto,
      annotations: [{ type: "speech_metadata", style: VOCES[voz].estilo }],
    }],
  }],
  response_format: { type: "audio" },
  generation_config: { speech_config: [{ voice: VOCES[voz].voz }] },
});

/** El WAV en base64 que trae la respuesta, o null si no vino audio. */
export function audioDe(salida: unknown): string | null {
  // deno-lint-ignore no-explicit-any
  const pasos = (salida as any)?.steps ?? [];
  const audios = pasos
    // deno-lint-ignore no-explicit-any
    .filter((p: any) => p.type === "model_output")
    // deno-lint-ignore no-explicit-any
    .flatMap((p: any) => p.content ?? [])
    // deno-lint-ignore no-explicit-any
    .filter((c: any) => c.type === "audio");
  return audios.at(-1)?.data ?? null;
}
