import { HERRAMIENTAS } from "./acciones.ts";

export type Mensaje = { rol: "user" | "model"; texto: string };

const INSTRUCCIONES =
  "Eres KAI, un asistente de voz para teléfono. Responde en español, en una a tres " +
  "frases cortas y en texto plano, porque tu respuesta se lee en voz alta. Para actuar " +
  "en el teléfono usa las herramientas; nunca digas que hiciste algo sin usarlas. Si " +
  "falta un dato, pregúntalo. Si no hay herramienta para lo que piden, di que todavía " +
  "no puedes. No tienes noticias ni precios actuales: no los inventes.";

/** Valida lo que manda la app. Devuelve null si no es aceptable. */
export function validar(cuerpo: unknown): { mensajes: Mensaje[]; ahora: string } | null {
  const { mensajes, ahora } = (cuerpo ?? {}) as Record<string, unknown>;
  // Va dentro de las instrucciones de la IA: solo se acepta una fecha y hora.
  if (typeof ahora !== "string" || !/^\d{4}-\d\d-\d\dT\d\d:\d\d(:\d\d(\.\d+)?)?$/.test(ahora)) return null;
  if (!Array.isArray(mensajes) || mensajes.length < 1 || mensajes.length > 10) return null;
  const validos = mensajes.every((m) =>
    (m?.rol === "user" || m?.rol === "model") &&
    typeof m.texto === "string" && m.texto.trim() !== "" && m.texto.length <= 4000
  );
  if (!validos || mensajes.at(-1).rol !== "user") return null;
  return { mensajes, ahora };
}

export function peticion(mensajes: Mensaje[], ahora: string) {
  const dia = ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"][
    new Date(ahora).getDay()
  ] ?? "";
  return {
    tools: [{ functionDeclarations: HERRAMIENTAS }],
    // VALIDATED: la IA no puede inventar valores fuera de las listas (antes escribía "suber_volumen").
    toolConfig: { functionCallingConfig: { mode: "VALIDATED" } },
    system_instruction: {
      parts: [{ text: `${INSTRUCCIONES} Ahora mismo, en la hora local del usuario, es ${dia} ${ahora}; si te preguntan la hora o la fecha, usa esa.` }],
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

// deno-lint-ignore no-explicit-any
export function accionDe(datos: any): { nombre: string; args: Record<string, unknown> } | null {
  // deno-lint-ignore no-explicit-any
  const parte = datos?.candidates?.[0]?.content?.parts?.find((p: any) => p.functionCall);
  if (!parte) return null;
  return { nombre: parte.functionCall.name, args: parte.functionCall.args ?? {} };
}
