import { accionValida, HERRAMIENTAS } from "./acciones.ts";
import { cielo } from "./clima.ts";
import { accionDe } from "./gemini.ts";

function cierto(v: unknown, que: string) {
  if (!v) throw new Error(que);
}

Deno.test("acepta acciones completas y rechaza las malas", () => {
  cierto(accionValida("alarma", { hora: 7, minuto: 0 }), "alarma");
  cierto(!accionValida("alarma", { hora: 25, minuto: 0 }), "hora fuera de rango");
  cierto(!accionValida("temporizador", { segundos: "60" }), "segundos como texto");
  cierto(accionValida("recordatorio", { titulo: "x", fecha_hora: "2026-12-11T08:00:00" }), "ok");
  cierto(!accionValida("recordatorio", { titulo: "x", fecha_hora: "mañana" }), "fecha mala");
  cierto(!accionValida("llamar", { quien: "" }), "sin nombre");
  cierto(accionValida("youtube", { busqueda: "recetas" }), "youtube");
  cierto(!accionValida("musica", {}), "música sin consulta");
  cierto(accionValida("whatsapp", { quien: "Ana", tipo: "mensaje", texto: "ya voy" }), "whatsapp");
  cierto(accionValida("whatsapp", { quien: "Ana", tipo: "llamada" }), "llamada sin texto");
  cierto(!accionValida("whatsapp", { quien: "Ana", tipo: "borrar" }), "tipo desconocido");
  cierto(!accionValida("whatsapp", { quien: "", tipo: "mensaje" }), "sin contacto");
  cierto(accionValida("controlar", { accion: "pausa" }), "pausa");
  cierto(!accionValida("controlar", { accion: "apagar" }), "control desconocido");
  cierto(!accionValida("borrar_todo", {}), "desconocida");
  cierto(
    HERRAMIENTAS.every((h) => !h.parameters || h.parameters.required.length > 0),
    "sin obligatorios",
  );
  cierto(accionValida("sms", { quien: "Ana", texto: "ya llegué" }), "sms");
  cierto(!accionValida("sms", { texto: "hola" }), "sms sin contacto");
  cierto(accionValida("linterna", { estado: "encender" }), "linterna");
  cierto(!accionValida("linterna", { estado: "prender" }), "linterna mal escrita");
  cierto(accionValida("ajustes", { cual: "wifi" }), "ajustes");
  cierto(!accionValida("ajustes", { cual: "todo" }), "ajustes desconocidos");
  cierto(accionValida("bateria", {}), "batería");
  cierto(accionValida("agenda", { fecha: "2026-12-12" }), "agenda");
  cierto(!accionValida("agenda", { fecha: "mañana" }), "agenda con fecha mala");
  cierto(
    accionValida("recordatorio", { titulo: "Dentista", fecha_hora: "2026-12-12T17:00:00", duracion_min: 30 }),
    "recordatorio con duración",
  );
  cierto(
    !accionValida("recordatorio", { titulo: "Dentista", fecha_hora: "2026-12-12T17:00:00", duracion_min: 0 }),
    "duración cero",
  );
  cierto(!accionValida("evento", { titulo: "Dentista", fecha_hora: "2026-12-12T17:00:00" }), "evento ya no existe");
});

Deno.test("lee la llamada a herramienta", () => {
  const datos = { candidates: [{ content: { parts: [{ functionCall: { name: "mapa", args: { destino: "x" } } }] } }] };
  cierto(accionDe(datos)?.nombre === "mapa", "nombre");
  cierto(accionDe({}) === null, "sin acción");
  cierto(cielo(0) === "cielo despejado" && cielo(95) === "tormenta", "cielo");
});
