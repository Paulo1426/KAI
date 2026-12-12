import { withSupabase } from "npm:@supabase/server@1";

export default {
  // Borra la cuenta de quien llama. La cuota del día queda: se limpia sola al día siguiente.
  fetch: withSupabase({ auth: "user" }, async (_req, ctx) => {
    const { error } = await ctx.supabaseAdmin.auth.admin.deleteUser(ctx.jwtClaims!.sub);
    if (error) {
      console.error("borrar", error.message);
      return Response.json({ error: "no se pudo borrar la cuenta" }, { status: 500 });
    }
    return Response.json({ ok: true });
  }),
};
