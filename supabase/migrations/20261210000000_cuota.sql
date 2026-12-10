-- Cuenta las preguntas por usuario y por dia para que nadie agote la cuota de la IA.
create table public.uso (
  usuario uuid not null,
  dia date not null default current_date,
  n int not null default 1,
  primary key (usuario, dia)
);
create index uso_dia on public.uso (dia);
-- Sin politicas: la app no puede leer ni escribir esta tabla.
alter table public.uso enable row level security;

create function public.consumir_cuota(p_usuario uuid, p_por_usuario int, p_global int)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- shortcut: un candado serializa todas las preguntas; cambiar si hay mucho trafico.
  perform pg_advisory_xact_lock(hashtext('consumir_cuota'));
  if (select coalesce(sum(n), 0) from public.uso where dia = current_date) >= p_global then
    return false;
  end if;
  insert into public.uso as u (usuario) values (p_usuario)
  on conflict (usuario, dia) do update set n = u.n + 1 where u.n < p_por_usuario;
  return found;
end;
$$;

revoke all on function public.consumir_cuota(uuid, int, int) from public, anon, authenticated;
grant execute on function public.consumir_cuota(uuid, int, int) to service_role;
