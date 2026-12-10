-- La voz se cuenta aparte para que oír las respuestas no gaste las preguntas.
create table public.uso_voz (like public.uso including all);
alter table public.uso_voz enable row level security;

create function public.consumir_cuota_voz(p_usuario uuid, p_por_usuario int, p_global int)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform pg_advisory_xact_lock(hashtext('consumir_cuota_voz'));
  if (select coalesce(sum(n), 0) from public.uso_voz where dia = current_date) >= p_global then
    return false;
  end if;
  insert into public.uso_voz as u (usuario) values (p_usuario)
  on conflict (usuario, dia) do update set n = u.n + 1 where u.n < p_por_usuario;
  return found;
end;
$$;

revoke all on function public.consumir_cuota_voz(uuid, int, int) from public, anon, authenticated;
grant execute on function public.consumir_cuota_voz(uuid, int, int) to service_role;
