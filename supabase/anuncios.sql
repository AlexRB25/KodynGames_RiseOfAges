-- Rise of Ages · anuncios con premio (correr DESPUÉS de esquema.sql y temporadas.sql).
-- El jugador mira un video y gana monedas. El tope diario y la espera entre videos
-- los pone esta base de datos, no el juego. Se puede correr varias veces.
-- Para cambiar el premio o el tope: roa_ad_coins() y roa_ad_daily().

-- Cuántos videos vio cada jugador cada día.
create table if not exists public.roa_ad_rewards (
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null default current_date,
  views integer not null default 0,
  last_at timestamptz,
  primary key (user_id, day)
);
alter table public.roa_ad_rewards enable row level security;
revoke insert, update, delete on public.roa_ad_rewards from anon, authenticated;

create or replace function public.roa_ad_daily() returns integer language sql immutable as $fn$ select 5 $fn$;
create or replace function public.roa_ad_coins() returns integer language sql immutable as $fn$ select 20 $fn$;

-- Cuántos videos con premio vio hoy, el tope y las monedas por video.
create or replace function public.roa_ad_info()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $fn$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Sin sesión';
  end if;
  return jsonb_build_object(
    'ads_today', coalesce((select a.views from public.roa_ad_rewards a
                            where a.user_id = v_uid and a.day = current_date), 0),
    'ad_daily', public.roa_ad_daily(),
    'ad_coins', public.roa_ad_coins()
  );
end;
$fn$;

-- Premio por ver un video completo. Lo llama el juego al terminar el anuncio.
-- Devuelve el estado de roa_status() con la info de anuncios en 'ads'.
create or replace function public.roa_ad_reward()
returns jsonb
language plpgsql
security definer
set search_path = public
as $fn$
declare
  v_uid uuid := auth.uid();
  v_row public.roa_ad_rewards;
begin
  if v_uid is null then
    raise exception 'Sin sesión';
  end if;
  insert into public.roa_ad_rewards (user_id, day) values (v_uid, current_date)
  on conflict (user_id, day) do nothing;
  select * into v_row from public.roa_ad_rewards where user_id = v_uid and day = current_date for update;
  if v_row.views >= public.roa_ad_daily() then
    raise exception 'Ya viste los videos con premio de hoy';
  end if;
  if v_row.last_at is not null and now() - v_row.last_at < interval '20 seconds' then
    raise exception 'Espera un momento antes del siguiente video';
  end if;
  update public.roa_ad_rewards set views = views + 1, last_at = now()
   where user_id = v_uid and day = current_date;
  insert into public.roa_profiles (id) values (v_uid) on conflict (id) do nothing;
  update public.roa_profiles set coins = coins + public.roa_ad_coins(), updated_at = now() where id = v_uid;
  return public.roa_status() || jsonb_build_object('ads', public.roa_ad_info());
end;
$fn$;

revoke all on function public.roa_ad_info() from public, anon;
revoke all on function public.roa_ad_reward() from public, anon;
grant execute on function public.roa_ad_info() to authenticated;
grant execute on function public.roa_ad_reward() to authenticated;
