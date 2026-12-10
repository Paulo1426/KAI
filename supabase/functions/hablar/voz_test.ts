import { audioDe, peticion, validar } from "./voz.ts";

const igual = (a: unknown, b: unknown) => {
  if (JSON.stringify(a) !== JSON.stringify(b)) {
    throw new Error(`${JSON.stringify(a)} != ${JSON.stringify(b)}`);
  }
};

Deno.test("valida el texto y la voz", () => {
  igual(validar({ texto: "hola", voz: "mujer" }), { texto: "hola", voz: "mujer" });
  igual(validar({ texto: "hola", voz: "otra" }), null);
  igual(validar({ texto: " ", voz: "mujer" }), null);
  igual(validar({ texto: "a".repeat(601), voz: "mujer" }), null);
  igual(validar(null), null);
});

Deno.test("pide la voz elegida y saca el audio", () => {
  const p = peticion("modelo", "hola", "hombre");
  igual(p.generation_config.speech_config, [{ voice: "Charon" }]);
  igual(p.input[0].content[0].text, "hola");
  igual(
    audioDe({
      steps: [{ type: "model_output", content: [{ type: "audio", data: "AA==" }] }],
    }),
    "AA==",
  );
  igual(audioDe({}), null);
});
