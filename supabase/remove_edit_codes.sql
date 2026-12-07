-- Rimozione dei codici di modifica per corso.
-- Con l'accesso riservato agli account autorizzati (members_only.sql) i codici non servono più:
-- ogni socio può modificare ogni corso. Da eseguire dopo schema.sql e members_only.sql.
-- I parametri p_edit_code restano nelle firme delle funzioni ma vengono ignorati.

drop function if exists public.verify_edit_code(uuid, text);
drop function if exists public.change_edit_code(uuid, text, text);
drop function if exists public.get_channel_key(uuid, text);

-- Solo soci autorizzati, nessun codice
create or replace function private.assert_can_edit(p_course uuid, p_code text)
returns void language plpgsql set search_path = '' as $$
begin
  if not public.is_member() then raise exception 'Accesso riservato: accedi con un account autorizzato.' using hint = 'AUTH'; end if;
  perform 1 from public.courses where id = p_course;
  if not found then raise exception 'Corso non trovato.' using hint = 'NOT_FOUND'; end if;
end $$;

-- Creazione corso senza codice
create or replace function public.create_course(
  p_name text, p_academic_year text, p_code text default null, p_teacher text default null,
  p_description text default ''::text, p_edit_code text default null, p_layout text default 'split')
returns public.courses language plpgsql security definer set search_path = '' as $$
declare c public.courses; v_name text := trim(coalesce(p_name, ''));
        v_title text;
begin
  if char_length(v_name) < 2 or char_length(v_name) > 120 then
    raise exception 'Il nome del corso deve avere tra 2 e 120 caratteri.' using hint = 'VALIDATION';
  end if;
  if coalesce(p_layout, 'split') not in ('split', 'single') then
    raise exception 'Struttura del corso non valida.' using hint = 'VALIDATION';
  end if;
  perform private.check_rate('create_course', 20);
  insert into public.courses (slug, name, code, academic_year, teacher, description)
  values (private.unique_course_slug(private.slugify(v_name)), v_name, nullif(trim(p_code), ''),
          coalesce(nullif(trim(p_academic_year), ''), '—'), nullif(trim(p_teacher), ''),
          left(coalesce(p_description, ''), 500))
  returning * into c;
  if coalesce(p_layout, 'split') = 'single' then
    -- Un solo documento completo (si compila così com'è), niente preambolo condiviso
    v_title := regexp_replace(replace(v_name, E'\\', ''), '([&%$#_{}])', E'\\\\\\1', 'g');
    insert into public.documents (course_id, kind, slug, title, position, content)
    values (c.id, 'doc', 'appunti', 'Appunti', 1,
            E'\\documentclass[11pt,a4paper]{article}\n\\usepackage[T1]{fontenc}\n\\usepackage{lmodern}\n'
            || E'\\usepackage[a4paper,margin=2.5cm]{geometry}\n\\usepackage{amsmath, amssymb, amsthm}\n\\usepackage{graphicx}\n\n'
            || E'\\title{' || v_title || E'}\n\\author{}\n\\date{}\n\n\\begin{document}\n\\maketitle\n\n'
            || E'\\section{Introduzione}\nScrivi qui i tuoi appunti.\n\n\\end{document}\n');
  else
    insert into public.documents (course_id, kind, slug, title, position, content)
    values (c.id, 'preamble', 'preambolo', 'Preambolo', 0,
            E'% Macro e pacchetti condivisi da tutti i documenti del corso\n');
  end if;
  return c;
end $$;

-- Via i codici esistenti e la colonna che segnava i corsi protetti
drop table if exists private.course_secrets;
alter table public.courses drop column if exists is_locked;

revoke execute on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated;
