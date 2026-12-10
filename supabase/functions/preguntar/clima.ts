// Datos de Open-Meteo: sin clave, gratis solo para uso no comercial.

export function cielo(codigo: number): string {
  if (codigo === 0) return "cielo despejado";
  if (codigo <= 2) return "algunas nubes";
  if (codigo === 3) return "cielo nublado";
  if (codigo <= 48) return "niebla";
  if (codigo <= 57) return "llovizna";
  if (codigo <= 67) return "lluvia";
  if (codigo <= 77) return "nieve";
  if (codigo <= 82) return "chubascos";
  if (codigo <= 86) return "nevadas";
  return "tormenta";
}

async function pedir(url: string) {
  const res = await fetch(url, { signal: AbortSignal.timeout(8000) });
  if (!res.ok) throw new Error(`clima ${res.status}`);
  return await res.json();
}

export async function clima(ciudad: string, manana: boolean): Promise<string> {
  const lugares = await pedir(
    "https://geocoding-api.open-meteo.com/v1/search?count=1&language=es&name=" +
      encodeURIComponent(ciudad),
  );
  const lugar = lugares.results?.[0];
  if (!lugar) return `No encontré la ciudad ${ciudad}.`;
  const d = await pedir(
    `https://api.open-meteo.com/v1/forecast?latitude=${lugar.latitude}&longitude=${lugar.longitude}` +
      "&current=temperature_2m,weather_code&timezone=auto&forecast_days=2" +
      "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max",
  );
  const i = manana ? 1 : 0;
  const rango = `máxima de ${Math.round(d.daily.temperature_2m_max[i])} y mínima de ` +
    `${Math.round(d.daily.temperature_2m_min[i])} grados`;
  const lluvia = d.daily.precipitation_probability_max[i];
  const final = lluvia == null ? "." : `, con ${lluvia} por ciento de probabilidad de lluvia.`;
  return manana
    ? `Mañana en ${lugar.name}: ${cielo(d.daily.weather_code[i])}, ${rango}${final}`
    : `En ${lugar.name} hay ${Math.round(d.current.temperature_2m)} grados y ` +
      `${cielo(d.current.weather_code)}. Hoy, ${rango}${final}`;
}
