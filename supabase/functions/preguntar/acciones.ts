// Herramientas que la IA puede pedir. Las ejecuta el teléfono, menos "clima".

const texto = (descripcion: string) => ({ type: "string", description: descripcion });
const entero = (descripcion: string) => ({ type: "integer", description: descripcion });
const opcion = (descripcion: string, valores: string[]) => ({
  type: "string",
  description: descripcion,
  enum: valores,
});

const TIPOS_WHATSAPP = ["mensaje", "llamada", "videollamada"];
const CONTROLES = ["pausa", "seguir", "siguiente", "anterior", "subir_volumen", "bajar_volumen"];

function herramienta(
  name: string,
  description: string,
  properties: Record<string, unknown>,
  required = Object.keys(properties),
) {
  return { name, description, parameters: { type: "object", properties, required } };
}

export const HERRAMIENTAS = [
  herramienta("alarma", "Pone una alarma en el reloj del teléfono.", {
    hora: entero("Hora de 0 a 23"),
    minuto: entero("Minuto de 0 a 59"),
    mensaje: texto("Nombre de la alarma"),
  }, ["hora", "minuto"]),
  herramienta("temporizador", "Inicia una cuenta atrás.", {
    segundos: entero("Duración total en segundos"),
  }),
  herramienta("llamar", "Abre el marcador para llamar a un contacto o número.", {
    quien: texto("Nombre del contacto tal como lo dijo el usuario, o número"),
  }),
  herramienta("abrir_app", "Abre una app instalada.", { nombre: texto("Nombre de la app") }),
  herramienta("mapa", "Busca un lugar o dirección en el mapa.", { destino: texto("Lugar") }),
  herramienta("youtube", "Busca videos en YouTube.", { busqueda: texto("Qué buscar") }),
  herramienta("musica", "Pone una canción, artista o género en la app de música del teléfono.", {
    consulta: texto("Canción, artista o género"),
  }),
  herramienta("whatsapp", "Escribe, llama o hace videollamada por WhatsApp a un contacto guardado.", {
    quien: texto("Nombre del contacto tal como lo dijo el usuario"),
    tipo: opcion("mensaje, llamada o videollamada", TIPOS_WHATSAPP),
    texto: texto("Mensaje que quiere enviar; solo si tipo es mensaje"),
  }, ["quien", "tipo"]),
  herramienta("controlar", "Controla la música o el volumen que suena en el teléfono.", {
    accion: opcion("Qué hacer", CONTROLES),
  }),
  herramienta("recordatorio", "Crea un recordatorio en el calendario.", {
    titulo: texto("Qué hay que recordar"),
    fecha_hora: texto("Fecha y hora local, formato 2026-12-31T08:00:00"),
  }),
  herramienta("clima", "Consulta el clima de una ciudad.", {
    ciudad: texto("Ciudad. Si el usuario no la dijo ni se sabe por la conversación, pregúntala."),
    manana: { type: "boolean", description: "true si pregunta por mañana" },
  }, ["ciudad"]),
];

const esTexto = (v: unknown) => typeof v === "string" && v.trim() !== "" && v.length <= 200;
const entre = (v: unknown, min: number, max: number) =>
  Number.isInteger(v) && (v as number) >= min && (v as number) <= max;

/** La IA puede equivocarse: nada llega al teléfono sin revisar. */
export function accionValida(nombre: string, a: Record<string, unknown>): boolean {
  switch (nombre) {
    case "alarma":
      return entre(a.hora, 0, 23) && entre(a.minuto, 0, 59) &&
        (a.mensaje === undefined || esTexto(a.mensaje));
    case "temporizador":
      return entre(a.segundos, 1, 86400);
    case "llamar":
      return esTexto(a.quien);
    case "abrir_app":
      return esTexto(a.nombre);
    case "mapa":
      return esTexto(a.destino);
    case "youtube":
      return esTexto(a.busqueda);
    case "musica":
      return esTexto(a.consulta);
    case "whatsapp":
      return esTexto(a.quien) && TIPOS_WHATSAPP.includes(a.tipo as string) &&
        (a.texto === undefined || esTexto(a.texto));
    case "controlar":
      return CONTROLES.includes(a.accion as string);
    case "recordatorio":
      return esTexto(a.titulo) && typeof a.fecha_hora === "string" &&
        /^\d{4}-\d\d-\d\dT\d\d:\d\d(:\d\d)?$/.test(a.fecha_hora) &&
        !Number.isNaN(Date.parse(a.fecha_hora));
    case "clima":
      return esTexto(a.ciudad);
    default:
      return false;
  }
}
