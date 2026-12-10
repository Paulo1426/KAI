export type Mensaje = { rol: "user" | "model"; texto: string };

const INSTRUCCIONES =
  "Eres KAI, un asistente de voz para teléfono. Responde en español, en una a tres " +
  "frases cortas y en texto plano, porque tu respuesta se lee en voz alta. Todavía no " +
  "puedes hacer acciones en el teléfono (llamar, poner alarmas, abrir apps): si te lo " +
  "piden, dilo. No tienes acceso a internet: no inventes noticias, clima ni precios.";

/** Valida lo que manda la app. Devuelve null si no es aceptable. */
export function validar(cuerpo: unknown): { mensajes: Mensaje[]; ahora: string } | null {
  const { mensajes, ahora } = (cuerpo ?? {}) as Record<string, unknown>;
  if (typeof ahora !== "string" || ahora.length > 60) return null;
  if (!Array.isArray(mensajes) || mensajes.length < 1 || mensajes.length > 10) return null;
  const validos = mensajes.every((m) =>
    (m?.rol === "user" || m?.rol === "model") &&
    typeof m.texto === "string" && m.texto.trim() !== "" && m.texto.length <= 4000
  );
  if (!validos || mensajes.at(-1).rol !== "user") return null;
  return { mensajes, ahora };
}

export function peticion(mensajes: Mensaje[], ahora: string) {
  return {
    system_instruction: {
      parts: [{ text: `${INSTRUCCIONES} Ahora mismo, en la hora local del usuario, es ${ahora}; si te preguntan la hora o la fecha, usa esa.` }],
    },
    contents: mensajes.map((m) => ({ role: m.rol, parts: [{ text: m.texto }] })),
    generationConfig: { maxOutputTokens: 500, thinkingConfig: { thinkingLevel: "minimal" } },
  };
}

// deno-lint-ignore no-explicit-any
export function textoDe(datos: any): string {
  const partes = datos?.candidates?.[0]?.content?.parts ?? [];
  // deno-lint-ignore no-explicit-any
  return partes.filter((p: any) => !p.thought).map((p: any) => p.text ?? "").join("").trim();
}
