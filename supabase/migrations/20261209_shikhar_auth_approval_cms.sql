begin;

-- Approval and class assignment are server-owned fields. Students can never
-- grant themselves access or move themselves into another class.
alter table public.profiles
  add column if not exists approval_status text not null default 'pending',
  add column if not exists approval_note text,
  add column if not exists approved_at timestamptz,
  add column if not exists approved_by uuid references auth.users(id);

alter table public.profiles
  drop constraint if exists profiles_approval_status_check;
alter table public.profiles
  add constraint profiles_approval_status_check
  check (approval_status in ('pending', 'approved', 'rejected'));

alter table public.learning_classes
  add column if not exists programme_id text,
  add column if not exists sort_order integer not null default 0;

alter table public.learning_chapters
  drop constraint if exists learning_chapters_subject_title_key;
alter table public.learning_chapters
  add constraint learning_chapters_subject_title_key unique (subject_id, title);

alter table public.learning_topics
  drop constraint if exists learning_topics_chapter_title_key;
alter table public.learning_topics
  add constraint learning_topics_chapter_title_key unique (chapter_id, title);

update public.learning_classes
set programme_id = case
  when name = 'Class 10' then 'cbse-10'
  when name = 'NDA Preparation' then 'nda'
  when name = 'SAT Preparation' then 'sat'
  when name like 'Class 11%' then 'cbse-11'
  when name like 'Class 12%' then 'cbse-12'
  else programme_id
end
where programme_id is null;

insert into public.learning_classes (name, programme_id, is_active, sort_order)
values
  ('Class 6', 'cbse-6', true, 6),
  ('Class 7', 'cbse-7', true, 7),
  ('Class 8', 'cbse-8', true, 8),
  ('Class 9', 'cbse-9', true, 9)
on conflict (name) do nothing;

create or replace function public.is_approved_student()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = (select auth.uid())
      and p.role = 'student'
      and p.approval_status = 'approved'
      and p.is_active = true
  );
$$;

create or replace function public.current_assigned_class_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select p.assigned_class_id
  from public.profiles p
  where p.id = (select auth.uid())
    and p.role = 'student'
    and p.approval_status = 'approved'
    and p.is_active = true
  limit 1;
$$;

create or replace function public.current_assigned_programme_id()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select c.programme_id
  from public.profiles p
  join public.learning_classes c on c.id = p.assigned_class_id
  where p.id = (select auth.uid())
    and p.role = 'student'
    and p.approval_status = 'approved'
    and p.is_active = true
    and c.is_active = true
  limit 1;
$$;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, email, full_name, role, approval_status, is_active)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(nullif(btrim(new.raw_user_meta_data ->> 'full_name'), ''), new.email, 'Learner'),
    'student',
    'pending',
    false
  );
  return new;
end;
$$;

create or replace function public.guard_profile_update()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is not null and not public.is_admin() then
    if new.role is distinct from old.role
      or new.approval_status is distinct from old.approval_status
      or new.is_active is distinct from old.is_active
      or new.assigned_class_id is distinct from old.assigned_class_id
      or new.approved_at is distinct from old.approved_at
      or new.approved_by is distinct from old.approved_by
      or new.approval_note is distinct from old.approval_note then
      raise exception 'Approval, role and class fields are managed by an administrator.';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists guard_profile_update on public.profiles;
create trigger guard_profile_update
before update on public.profiles
for each row execute function public.guard_profile_update();

create or replace function public.update_own_profile(p_full_name text, p_phone text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    raise exception 'Authentication required.';
  end if;
  update public.profiles
  set full_name = coalesce(nullif(btrim(p_full_name), ''), full_name),
      phone = nullif(btrim(coalesce(p_phone, '')), '')
  where id = (select auth.uid());
end;
$$;

create or replace function public.admin_review_student(
  p_user_id uuid,
  p_status text,
  p_class_id uuid default null,
  p_note text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_class_active boolean;
begin
  if not public.is_admin() then
    raise exception 'Administrator access required.';
  end if;
  if p_status not in ('pending', 'approved', 'rejected') then
    raise exception 'Invalid approval status.';
  end if;
  if p_status = 'approved' then
    if p_class_id is null then
      raise exception 'Assign a class before approving a student.';
    end if;
    select is_active into v_class_active
    from public.learning_classes
    where id = p_class_id;
    if coalesce(v_class_active, false) = false then
      raise exception 'The selected class is not active.';
    end if;
  end if;

  update public.profiles
  set approval_status = p_status,
      is_active = (p_status = 'approved'),
      assigned_class_id = case when p_status = 'approved' then p_class_id else null end,
      approval_note = nullif(btrim(coalesce(p_note, '')), ''),
      approved_at = case when p_status = 'approved' then now() else null end,
      approved_by = case when p_status = 'approved' then (select auth.uid()) else null end
  where id = p_user_id
    and role = 'student';

  if not found then
    raise exception 'Student profile not found.';
  end if;
end;
$$;

create or replace function public.import_curriculum_json(payload jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_class_id uuid;
  v_subject_id uuid;
  v_chapter_id uuid;
  v_subject jsonb;
  v_chapter jsonb;
  v_topic jsonb;
  v_subject_count integer := 0;
  v_chapter_count integer := 0;
  v_topic_count integer := 0;
begin
  if not public.is_admin() then
    raise exception 'Administrator access required.';
  end if;
  if jsonb_typeof(payload -> 'class') is distinct from 'object' then
    raise exception 'JSON must contain a class object.';
  end if;
  if jsonb_typeof(coalesce(payload -> 'subjects', '[]'::jsonb)) is distinct from 'array' then
    raise exception 'subjects must be an array.';
  end if;

  insert into public.learning_classes (name, programme_id, is_active, sort_order)
  values (
    btrim(payload -> 'class' ->> 'name'),
    nullif(btrim(payload -> 'class' ->> 'programme_id'), ''),
    coalesce((payload -> 'class' ->> 'is_active')::boolean, true),
    coalesce((payload -> 'class' ->> 'sort_order')::integer, 0)
  )
  on conflict (name) do update
    set programme_id = coalesce(excluded.programme_id, public.learning_classes.programme_id),
        is_active = excluded.is_active,
        sort_order = excluded.sort_order
  returning id into v_class_id;

  for v_subject in select value from jsonb_array_elements(coalesce(payload -> 'subjects', '[]'::jsonb)) loop
    if jsonb_typeof(v_subject -> 'chapters') is distinct from 'array' then
      raise exception 'Each subject must contain a chapters array.';
    end if;
    insert into public.learning_subjects (class_id, name, description, is_active)
    values (
      v_class_id,
      btrim(v_subject ->> 'name'),
      coalesce(v_subject ->> 'description', ''),
      coalesce((v_subject ->> 'is_active')::boolean, true)
    )
    on conflict (class_id, name) do update
      set description = excluded.description,
          is_active = excluded.is_active
    returning id into v_subject_id;
    v_subject_count := v_subject_count + 1;

    for v_chapter in select value from jsonb_array_elements(v_subject -> 'chapters') loop
      if jsonb_typeof(coalesce(v_chapter -> 'topics', '[]'::jsonb)) is distinct from 'array' then
        raise exception 'Each chapter must contain a topics array.';
      end if;
      insert into public.learning_chapters (subject_id, title, description, chapter_number, is_published)
      values (
        v_subject_id,
        btrim(v_chapter ->> 'title'),
        coalesce(v_chapter ->> 'description', ''),
        coalesce((v_chapter ->> 'chapter_number')::integer, v_chapter_count + 1),
        coalesce((v_chapter ->> 'is_published')::boolean, false)
      )
      on conflict (subject_id, title) do update
        set description = excluded.description,
            chapter_number = excluded.chapter_number,
            is_published = excluded.is_published,
            updated_at = now()
      returning id into v_chapter_id;
      v_chapter_count := v_chapter_count + 1;

      for v_topic in select value from jsonb_array_elements(coalesce(v_chapter -> 'topics', '[]'::jsonb)) loop
        insert into public.learning_topics (chapter_id, title, content, topic_order, is_published)
        values (
          v_chapter_id,
          btrim(v_topic ->> 'title'),
          coalesce(v_topic ->> 'content', ''),
          coalesce((v_topic ->> 'topic_order')::integer, v_topic_count + 1),
          coalesce((v_topic ->> 'is_published')::boolean, false)
        )
        on conflict (chapter_id, title) do update
          set content = excluded.content,
              topic_order = excluded.topic_order,
              is_published = excluded.is_published;
        v_topic_count := v_topic_count + 1;
      end loop;
    end loop;
  end loop;

  return jsonb_build_object(
    'class_id', v_class_id,
    'subjects', v_subject_count,
    'chapters', v_chapter_count,
    'topics', v_topic_count
  );
end;
$$;

-- Generic, local-first friendly persistence for the Flutter client. Text IDs
-- allow bundled curriculum IDs and Supabase UUIDs to coexist safely.
create table if not exists public.student_test_attempts (
  id text primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  test_id text not null,
  test_title text not null,
  subject_id text not null,
  subject_name text not null,
  programme_id text not null,
  score integer not null,
  total integer not null,
  duration_seconds integer not null default 0,
  completed_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  constraint student_test_attempts_score_check check (score >= 0),
  constraint student_test_attempts_total_check check (total >= 0)
);

create table if not exists public.student_chapter_progress (
  user_id uuid not null references auth.users(id) on delete cascade,
  chapter_id text not null,
  completed_at timestamptz not null default now(),
  primary key (user_id, chapter_id)
);

create table if not exists public.student_focus_sessions (
  id text primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  minutes integer not null check (minutes > 0),
  completed_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create table if not exists public.student_preferences (
  user_id uuid primary key references auth.users(id) on delete cascade,
  daily_goal_minutes integer not null default 30 check (daily_goal_minutes between 10 and 120),
  updated_at timestamptz not null default now()
);

create table if not exists public.app_resources (
  id text primary key,
  programme_id text not null,
  subject_id text not null default 'general',
  title text not null,
  description text not null default '',
  type text not null default 'link' check (type in ('link', 'pdf', 'video')),
  url text not null,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);

create index if not exists student_test_attempts_user_idx
  on public.student_test_attempts (user_id, completed_at desc);
create index if not exists student_focus_sessions_user_idx
  on public.student_focus_sessions (user_id, completed_at desc);
create index if not exists app_resources_programme_idx
  on public.app_resources (programme_id, created_at desc);

-- Replace the permissive legacy policies with explicit approval and class
-- boundaries. Admin access remains available through is_admin().
do $$
declare
  r record;
begin
  for r in
    select tablename, policyname
    from pg_policies
    where schemaname = 'public'
      and tablename in (
        'profiles', 'students', 'learning_admins', 'learning_classes',
        'learning_subjects', 'learning_chapters', 'learning_topics',
        'learning_resources', 'learning_tests', 'test_questions',
        'test_attempts', 'test_answers', 'learning_progress',
        'learning_ai_conversations', 'learning_ai_messages', 'ai_audit_log'
      )
  loop
    execute format('drop policy if exists %I on public.%I', r.policyname, r.tablename);
  end loop;
end;
$$;

create policy "profiles admin all" on public.profiles
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "profiles read own" on public.profiles
  for select to authenticated using (id = (select auth.uid()));

create policy "legacy students admin all" on public.students
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "learning admins admin all" on public.learning_admins
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "classes admin all" on public.learning_classes
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "classes read assigned" on public.learning_classes
  for select to authenticated
  using (public.is_approved_student() and is_active = true and id = public.current_assigned_class_id());

create policy "subjects admin all" on public.learning_subjects
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "subjects read assigned" on public.learning_subjects
  for select to authenticated
  using (
    public.is_approved_student()
    and is_active = true
    and class_id = public.current_assigned_class_id()
  );

create policy "chapters admin all" on public.learning_chapters
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "chapters read assigned published" on public.learning_chapters
  for select to authenticated
  using (
    public.is_approved_student()
    and is_published = true
    and exists (
      select 1 from public.learning_subjects s
      where s.id = learning_chapters.subject_id
        and s.is_active = true
        and s.class_id = public.current_assigned_class_id()
    )
  );

create policy "topics admin all" on public.learning_topics
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "topics read assigned published" on public.learning_topics
  for select to authenticated
  using (
    public.is_approved_student()
    and is_published = true
    and exists (
      select 1
      from public.learning_chapters ch
      join public.learning_subjects s on s.id = ch.subject_id
      where ch.id = learning_topics.chapter_id
        and ch.is_published = true
        and s.is_active = true
        and s.class_id = public.current_assigned_class_id()
    )
  );

create policy "resources admin all" on public.learning_resources
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "resources read assigned published" on public.learning_resources
  for select to authenticated
  using (
    public.is_approved_student()
    and is_published = true
    and exists (
      select 1
      from public.learning_chapters ch
      join public.learning_subjects s on s.id = ch.subject_id
      where ch.id = learning_resources.chapter_id
        and ch.is_published = true
        and s.is_active = true
        and s.class_id = public.current_assigned_class_id()
    )
  );

create policy "tests admin all" on public.learning_tests
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "tests read assigned published" on public.learning_tests
  for select to authenticated
  using (
    public.is_approved_student()
    and is_published = true
    and exists (
      select 1 from public.learning_subjects s
      where s.id = learning_tests.subject_id
        and s.is_active = true
        and s.class_id = public.current_assigned_class_id()
    )
  );

create policy "test questions admin all" on public.test_questions
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "test questions read assigned published" on public.test_questions
  for select to authenticated
  using (
    public.is_approved_student()
    and exists (
      select 1
      from public.learning_tests t
      join public.learning_subjects s on s.id = t.subject_id
      where t.id = test_questions.test_id
        and t.is_published = true
        and s.is_active = true
        and s.class_id = public.current_assigned_class_id()
    )
  );

create policy "test attempts admin all" on public.test_attempts
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "test attempts own approved" on public.test_attempts
  for all to authenticated
  using (public.is_approved_student() and student_id = (select auth.uid()))
  with check (public.is_approved_student() and student_id = (select auth.uid()));

create policy "test answers admin all" on public.test_answers
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "test answers own approved" on public.test_answers
  for all to authenticated
  using (
    public.is_approved_student()
    and exists (
      select 1 from public.test_attempts a
      where a.id = test_answers.attempt_id and a.student_id = (select auth.uid())
    )
  )
  with check (
    public.is_approved_student()
    and exists (
      select 1 from public.test_attempts a
      where a.id = test_answers.attempt_id and a.student_id = (select auth.uid())
    )
  );

create policy "learning progress admin all" on public.learning_progress
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "learning progress own approved" on public.learning_progress
  for all to authenticated
  using (public.is_approved_student() and student_id = (select auth.uid()))
  with check (
    public.is_approved_student()
    and student_id = (select auth.uid())
    and exists (
      select 1
      from public.learning_chapters ch
      join public.learning_subjects s on s.id = ch.subject_id
      where ch.id = learning_progress.chapter_id
        and ch.is_published = true
        and s.is_active = true
        and s.class_id = public.current_assigned_class_id()
    )
  );

create policy "ai conversations admin all" on public.learning_ai_conversations
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "ai conversations own approved" on public.learning_ai_conversations
  for all to authenticated
  using (public.is_approved_student() and student_id = (select auth.uid()))
  with check (public.is_approved_student() and student_id = (select auth.uid()));

create policy "ai messages admin all" on public.learning_ai_messages
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "ai messages own approved" on public.learning_ai_messages
  for all to authenticated
  using (
    public.is_approved_student()
    and exists (
      select 1 from public.learning_ai_conversations c
      where c.id = learning_ai_messages.conversation_id
        and c.student_id = (select auth.uid())
    )
  )
  with check (
    public.is_approved_student()
    and exists (
      select 1 from public.learning_ai_conversations c
      where c.id = learning_ai_messages.conversation_id
        and c.student_id = (select auth.uid())
    )
  );

create policy "ai audit admin all" on public.ai_audit_log
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "student attempts admin all" on public.student_test_attempts
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "student attempts own approved" on public.student_test_attempts
  for all to authenticated
  using (public.is_approved_student() and user_id = (select auth.uid()))
  with check (public.is_approved_student() and user_id = (select auth.uid()));

create policy "chapter progress admin all" on public.student_chapter_progress
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "chapter progress own approved" on public.student_chapter_progress
  for all to authenticated
  using (public.is_approved_student() and user_id = (select auth.uid()))
  with check (public.is_approved_student() and user_id = (select auth.uid()));

create policy "focus sessions admin all" on public.student_focus_sessions
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "focus sessions own approved" on public.student_focus_sessions
  for all to authenticated
  using (public.is_approved_student() and user_id = (select auth.uid()))
  with check (public.is_approved_student() and user_id = (select auth.uid()));

create policy "preferences admin all" on public.student_preferences
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "preferences own approved" on public.student_preferences
  for all to authenticated
  using (public.is_approved_student() and user_id = (select auth.uid()))
  with check (public.is_approved_student() and user_id = (select auth.uid()));

create policy "app resources admin all" on public.app_resources
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "app resources read assigned programme" on public.app_resources
  for select to authenticated
  using (
    public.is_approved_student()
    and programme_id = public.current_assigned_programme_id()
  );

revoke insert, update, delete on public.profiles from authenticated, anon;
grant select on public.profiles to authenticated;
grant execute on function public.update_own_profile(text, text) to authenticated;
grant execute on function public.admin_review_student(uuid, text, uuid, text) to authenticated;
grant execute on function public.import_curriculum_json(jsonb) to authenticated;

grant select, insert, update, delete on
  public.learning_classes, public.learning_subjects, public.learning_chapters,
  public.learning_topics, public.learning_resources, public.learning_tests,
  public.test_questions, public.test_attempts, public.test_answers,
  public.learning_progress, public.learning_ai_conversations,
  public.learning_ai_messages, public.ai_audit_log,
  public.student_test_attempts, public.student_chapter_progress,
  public.student_focus_sessions, public.student_preferences, public.app_resources
to authenticated;

-- Fresh start: retain the established administrator and all curriculum, but
-- remove the two legacy student identities and their cascaded user data.
delete from public.students;
delete from auth.users
where id <> 'aeba0e49-f5f4-4db0-bad4-e30ab66ba205'::uuid;

update public.profiles
set role = 'admin',
    approval_status = 'approved',
    is_active = true,
    assigned_class_id = null,
    approval_note = null,
    approved_at = now(),
    approved_by = null
where id = 'aeba0e49-f5f4-4db0-bad4-e30ab66ba205'::uuid;

insert into public.learning_admins (user_id)
values ('aeba0e49-f5f4-4db0-bad4-e30ab66ba205'::uuid)
on conflict (user_id) do nothing;

commit;
