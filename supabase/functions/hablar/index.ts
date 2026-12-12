import { withSupabase } from "npm:@supabase/server@1";
import { audioDe, peticion, validar } from "./voz.ts";

const MODELO = Deno.env.get("GEMINI_TTS_MODEL") ?? "gemini-3.8-flash-lite-tts";
const POR_USUARIO_AL_DIA = 80;
const TOTAL_AL_DIA = 1500;

const error = (estado: number, mensaje: string) =>
  Response.json({ error: mensaje }, { status: estado });

export default {
  // auth: "user" exige una sesión válida; abajo se descartan las anónimas.
  fetch: withSupabase({ auth: "user" }, async (req, ctx) => {
    // Las cuentas anónimas se crean gratis: no valen para gastar la cuota de todos.
    if (ctx.jwtClaims?.is_anonymous) return error(403, "inicia sesión con Google");
    const datos = validar(await req.json().catch(() => null));
    if (!datos) return error(400, "petición no válida");

    const clave = Deno.env.get("GEMINI_API_KEY");
    if (!clave) return error(500, "falta GEMINI_API_KEY");

    const cuota = await ctx.supabaseAdmin.rpc("consumir_cuota_voz", {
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
      "https://generativelanguage.googleapis.com/v1beta/interactions",
      {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-goog-api-key": clave },
        body: JSON.stringify(peticion(MODELO, datos.texto, datos.voz)),
        signal: AbortSignal.timeout(15000),
      },
    ).catch((e) => {
      console.error("gemini", e.message);
      return null;
    });
    if (!res?.ok) {
      if (res) console.error("gemini", res.status, await res.text());
      return error(502, "la voz no respondió");
    }
    const audio = audioDe(await res.json());
    if (!audio) return error(502, "respuesta sin audio");
    const bytes = Uint8Array.from(atob(audio), (c) => c.charCodeAt(0));
    // Como binario, para que la app reciba los bytes tal cual.
    return new Response(bytes, {
      headers: { "Content-Type": "application/octet-stream" },
    });
  }),
};
