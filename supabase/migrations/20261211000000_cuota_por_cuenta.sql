-- La cuota es por cuenta de Google, no por usuario de Supabase: así borrar la cuenta
-- y volver a entrar no la reinicia. Se guarda solo el día en curso.

create function public.clave_cuota(p_usuario uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select md5(i.provider_id)::uuid
       from auth.identities i
      where i.user_id = p_usuario and i.provider = 'google'
      limit 1),
    p_usuario
  );
$$;

revoke all on function public.clave_cuota(uuid) from public, anon, authenticated;
grant execute on function public.clave_cuota(uuid) to service_role;

create or replace function public.consumir_cuota(p_usuario uuid, p_por_usuario int, p_global int)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform pg_advisory_xact_lock(hashtext('consumir_cuota'));
  delete from public.uso where dia < current_date;
  if (select coalesce(sum(n), 0) from public.uso where dia = current_date) >= p_global then
    return false;
  end if;
  insert into public.uso as u (usuario) values (public.clave_cuota(p_usuario))
  on conflict (usuario, dia) do update set n = u.n + 1 where u.n < p_por_usuario;
  return found;
end;
$$;

create or replace function public.consumir_cuota_voz(p_usuario uuid, p_por_usuario int, p_global int)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform pg_advisory_xact_lock(hashtext('consumir_cuota_voz'));
  delete from public.uso_voz where dia < current_date;
  if (select coalesce(sum(n), 0) from public.uso_voz where dia = current_date) >= p_global then
    return false;
  end if;
  insert into public.uso_voz as u (usuario) values (public.clave_cuota(p_usuario))
  on conflict (usuario, dia) do update set n = u.n + 1 where u.n < p_por_usuario;
  return found;
end;
$$;
