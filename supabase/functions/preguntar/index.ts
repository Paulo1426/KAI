import { withSupabase } from "npm:@supabase/server@1";
import { peticion, textoDe, validar } from "./gemini.ts";

const MODELO = Deno.env.get("GEMINI_MODEL") ?? "gemini-3.5-flash-lite";
const POR_USUARIO_AL_DIA = 50;
const TOTAL_AL_DIA = 1000;

const error = (estado: number, mensaje: string) =>
  Response.json({ error: mensaje }, { status: estado });

export default {
  // auth: "user" exige una sesión válida (también las anónimas).
  fetch: withSupabase({ auth: "user" }, async (req, ctx) => {
    const datos = validar(await req.json().catch(() => null));
    if (!datos) return error(400, "petición no válida");

    const clave = Deno.env.get("GEMINI_API_KEY");
    if (!clave) return error(500, "falta GEMINI_API_KEY");

    const cuota = await ctx.supabaseAdmin.rpc("consumir_cuota", {
      p_usuario: ctx.jwtClaims!.sub,
      p_por_usuario: POR_USUARIO_AL_DIA,
      p_global: TOTAL_AL_DIA,
    });
    if (cuota.error) {
      console.error("cuota", cuota.error.message);
      return error(500, "no se pudo revisar la cuota");
    }
    if (!cuota.data) return error(429, "límite diario alcanzado");

    const res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${MODELO}:generateContent`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-goog-api-key": clave },
        body: JSON.stringify(peticion(datos.mensajes, datos.ahora)),
        signal: AbortSignal.timeout(15000),
      },
    ).catch((e) => {
      console.error("gemini", e.message);
      return null;
    });
    if (!res?.ok) {
      if (res) console.error("gemini", res.status, await res.text());
      return error(502, "la IA no respondió");
    }
    const respuesta = textoDe(await res.json());
    return respuesta ? Response.json({ respuesta }) : error(502, "respuesta vacía");
  }),
};
