-- Entregas compartidas (colaborar en cierre/apertura)
alter table public.entregas add column if not exists colab jsonb not null default '[]'::jsonb;
alter table public.entregas add column if not exists foto_por jsonb not null default '{}'::jsonb;
alter table public.entregas add column if not exists entrego_por text;

create or replace function public.entrega_set_foto2(p_id uuid, p_key text, p_path text, p_quien jsonb)
returns setof public.entregas language sql security definer set search_path = public as $$
  update public.entregas set
    fotos = fotos || jsonb_build_object(p_key, p_path),
    foto_por = foto_por || jsonb_build_object(p_key, p_quien),
    repetir = repetir - p_key,
    calif = calif - p_key,
    colab = case when colab @> jsonb_build_array(jsonb_build_object('id', p_quien->>'id')) then colab else colab || jsonb_build_array(p_quien) end
  where id = p_id and estado = 'en_curso' returning *;
$$;

create or replace function public.entrega_del_foto2(p_id uuid, p_key text)
returns setof public.entregas language sql security definer set search_path = public as $$
  update public.entregas set fotos = fotos - p_key, foto_por = foto_por - p_key
  where id = p_id and estado = 'en_curso' returning *;
$$;

create or replace function public.entrega_unir(p_id uuid, p_quien jsonb)
returns setof public.entregas language sql security definer set search_path = public as $$
  update public.entregas set
    colab = case when colab @> jsonb_build_array(jsonb_build_object('id', p_quien->>'id')) then colab else colab || jsonb_build_array(p_quien) end
  where id = p_id and estado = 'en_curso' returning *;
$$;

revoke execute on function public.entrega_set_foto2(uuid, text, text, jsonb) from public, anon, authenticated;
revoke execute on function public.entrega_del_foto2(uuid, text) from public, anon, authenticated;
revoke execute on function public.entrega_unir(uuid, jsonb) from public, anon, authenticated;
