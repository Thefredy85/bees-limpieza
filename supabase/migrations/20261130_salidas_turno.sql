-- Salidas de turno, casillas, salsas opcionales, herencia intermedia→cierre y rutina desactivada
alter table public.entregas add column if not exists checks jsonb not null default '{}'::jsonb;
alter table public.entregas add column if not exists omitidas jsonb not null default '{}'::jsonb;
alter table public.entregas add column if not exists heredadas jsonb not null default '{}'::jsonb;
alter table public.entregas add column if not exists hereda_de uuid;
alter table public.jornadas alter column inicio drop not null;
alter table public.jornadas add column if not exists off boolean not null default false;
alter table public.jornadas add column if not exists off_motivo text;
alter table public.jornadas add column if not exists off_por text;

create or replace function public.entrega_set_foto2(p_id uuid, p_key text, p_path text, p_quien jsonb)
returns setof public.entregas language sql security definer set search_path = public as $$
  update public.entregas set
    fotos = fotos || jsonb_build_object(p_key, p_path),
    foto_por = foto_por || jsonb_build_object(p_key, p_quien),
    repetir = repetir - p_key,
    calif = calif - p_key,
    heredadas = heredadas - p_key,
    omitidas = omitidas - p_key,
    colab = case when colab @> jsonb_build_array(jsonb_build_object('id', p_quien->>'id')) then colab else colab || jsonb_build_array(p_quien) end
  where id = p_id and estado = 'en_curso' returning *;
$$;

create or replace function public.entrega_del_foto2(p_id uuid, p_key text)
returns setof public.entregas language sql security definer set search_path = public as $$
  update public.entregas set fotos = fotos - p_key, foto_por = foto_por - p_key, heredadas = heredadas - p_key
  where id = p_id and estado = 'en_curso' returning *;
$$;

create or replace function public.entrega_set_omit(p_id uuid, p_key text, p_on boolean)
returns setof public.entregas language sql security definer set search_path = public as $$
  update public.entregas set omitidas = case when p_on then omitidas || jsonb_build_object(p_key, true) else omitidas - p_key end
  where id = p_id and estado = 'en_curso' and not (fotos ? p_key) returning *;
$$;

create or replace function public.entrega_set_check(p_id uuid, p_key text, p_val jsonb)
returns setof public.entregas language sql security definer set search_path = public as $$
  update public.entregas set checks = case when p_val is null or p_val = 'null'::jsonb then checks - p_key else checks || jsonb_build_object(p_key, p_val) end
  where id = p_id and estado = 'en_curso' returning *;
$$;

revoke execute on function public.entrega_set_omit(uuid, text, boolean) from public, anon, authenticated;
revoke execute on function public.entrega_set_check(uuid, text, jsonb) from public, anon, authenticated;
