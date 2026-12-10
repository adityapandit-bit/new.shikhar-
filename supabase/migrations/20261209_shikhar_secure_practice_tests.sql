begin;

-- Students receive question content but never answer keys or model answers.
-- The server grades submitted answers and returns the review only afterwards.
revoke all on public.test_questions from public, anon, authenticated;
grant select (
  id, test_id, question_type, question_text,
  option_a, option_b, option_c, option_d, question_order
) on public.test_questions to authenticated;

create or replace function public.submit_practice_test(
  p_test_id uuid,
  p_answers jsonb,
  p_duration_seconds integer default 0
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := (select auth.uid());
  v_test public.learning_tests%rowtype;
  v_subject_name text;
  v_programme_id text;
  v_total integer;
  v_score integer;
  v_attempt public.student_test_attempts%rowtype;
  v_review jsonb;
begin
  if v_user_id is null or not public.is_approved_student() then
    raise exception 'An approved student account is required.';
  end if;
  if jsonb_typeof(p_answers) is distinct from 'object' then
    raise exception 'Answers must be an object of question indexes to option indexes.';
  end if;
  if p_duration_seconds < 0 or p_duration_seconds > 86400 then
    raise exception 'Invalid test duration.';
  end if;
  if exists (
    select 1
    from jsonb_each(p_answers)
    where key !~ '^(0|[1-9][0-9]*)$'
      or jsonb_typeof(value) <> 'number'
      or value #>> '{}' !~ '^[0-3]$'
  ) then
    raise exception 'Each answer must use a zero-based question index and an option index from 0 to 3.';
  end if;

  select t.* into v_test
  from public.learning_tests t
  join public.learning_subjects s on s.id = t.subject_id
  join public.learning_classes c on c.id = s.class_id
  where t.id = p_test_id
    and t.is_published = true
    and s.is_active = true
    and c.is_active = true
    and c.id = public.current_assigned_class_id();

  if v_test.id is null then
    raise exception 'This test is not available for your assigned class.';
  end if;

  select s.name, c.programme_id
    into v_subject_name, v_programme_id
  from public.learning_subjects s
  join public.learning_classes c on c.id = s.class_id
  where s.id = v_test.subject_id;

  select count(*) into v_total
  from public.test_questions q
  where q.test_id = p_test_id
    and q.question_type = 'mcq'
    and q.option_a is not null
    and q.option_b is not null
    and q.option_c is not null
    and q.option_d is not null
    and q.correct_option in ('a', 'b', 'c', 'd');

  if v_total = 0 then
    raise exception 'This test does not contain any publishable questions.';
  end if;

  select count(*) into v_score
  from public.test_questions q
  where q.test_id = p_test_id
    and q.question_type = 'mcq'
    and q.option_a is not null
    and q.option_b is not null
    and q.option_c is not null
    and q.option_d is not null
    and q.correct_option in ('a', 'b', 'c', 'd')
    and (p_answers ->> ((q.question_order - 1)::text))::integer =
      case q.correct_option when 'a' then 0 when 'b' then 1 when 'c' then 2 else 3 end;

  insert into public.student_test_attempts (
    id, user_id, test_id, test_title, subject_id, subject_name,
    programme_id, score, total, duration_seconds, completed_at
  )
  values (
    gen_random_uuid()::text,
    v_user_id,
    v_test.id::text,
    v_test.title,
    v_test.subject_id::text,
    v_subject_name,
    coalesce(v_programme_id, ''),
    v_score,
    v_total,
    p_duration_seconds,
    now()
  )
  returning * into v_attempt;

  select coalesce(jsonb_agg(
    jsonb_build_object(
      'id', q.id,
      'chapter_id', coalesce(v_test.chapter_id::text, ''),
      'prompt', q.question_text,
      'options', jsonb_build_array(q.option_a, q.option_b, q.option_c, q.option_d),
      'correct_index', case q.correct_option when 'a' then 0 when 'b' then 1 when 'c' then 2 else 3 end,
      'explanation', coalesce(q.model_answer, ''),
      'difficulty', 'Medium',
      'question_index', q.question_order - 1
    ) order by q.question_order
  ), '[]'::jsonb) into v_review
  from public.test_questions q
  where q.test_id = p_test_id
    and q.question_type = 'mcq'
    and q.option_a is not null
    and q.option_b is not null
    and q.option_c is not null
    and q.option_d is not null
    and q.correct_option in ('a', 'b', 'c', 'd');

  return jsonb_build_object('attempt', to_jsonb(v_attempt), 'questions', v_review);
end;
$$;

revoke all on function public.submit_practice_test(uuid, jsonb, integer) from public, anon;
grant execute on function public.submit_practice_test(uuid, jsonb, integer) to authenticated;

-- Attempts are append-only through the grading RPC. Students cannot forge
-- scores, change an existing result, or write legacy attempt/answer tables.
revoke insert, update, delete on public.student_test_attempts from public, anon, authenticated;
grant select on public.student_test_attempts to authenticated;

drop policy if exists "student attempts own approved" on public.student_test_attempts;
create policy "student attempts read own" on public.student_test_attempts
  for select to authenticated
  using (public.is_approved_student() and user_id = (select auth.uid()));

drop policy if exists "test attempts own approved" on public.test_attempts;
create policy "test attempts read own" on public.test_attempts
  for select to authenticated
  using (public.is_approved_student() and student_id = (select auth.uid()));

drop policy if exists "test answers own approved" on public.test_answers;
create policy "test answers read own" on public.test_answers
  for select to authenticated
  using (
    public.is_approved_student()
    and exists (
      select 1 from public.test_attempts a
      where a.id = test_answers.attempt_id and a.student_id = (select auth.uid())
    )
  );

revoke insert, update, delete on public.test_attempts, public.test_answers from public, anon, authenticated;
grant select on public.test_attempts, public.test_answers to authenticated;

drop policy if exists "learning progress own approved" on public.learning_progress;
create policy "learning progress read own" on public.learning_progress
  for select to authenticated
  using (public.is_approved_student() and student_id = (select auth.uid()));
revoke insert, update, delete on public.learning_progress from public, anon, authenticated;
grant select on public.learning_progress to authenticated;

-- AI history is written by the verified Edge Function using its service role.
drop policy if exists "ai conversations own approved" on public.learning_ai_conversations;
create policy "ai conversations read own" on public.learning_ai_conversations
  for select to authenticated
  using (public.is_approved_student() and student_id = (select auth.uid()));
drop policy if exists "ai messages own approved" on public.learning_ai_messages;
create policy "ai messages read own" on public.learning_ai_messages
  for select to authenticated
  using (
    public.is_approved_student()
    and exists (
      select 1 from public.learning_ai_conversations c
      where c.id = learning_ai_messages.conversation_id
        and c.student_id = (select auth.uid())
    )
  );
revoke insert, update, delete on public.learning_ai_conversations, public.learning_ai_messages from public, anon, authenticated;
grant select on public.learning_ai_conversations, public.learning_ai_messages to authenticated;

-- Chapter progress can only reference a published chapter in the student's class.
drop policy if exists "chapter progress own approved" on public.student_chapter_progress;
create policy "chapter progress read own" on public.student_chapter_progress
  for select to authenticated
  using (public.is_approved_student() and user_id = (select auth.uid()));
create policy "chapter progress insert own assigned" on public.student_chapter_progress
  for insert to authenticated
  with check (
    public.is_approved_student()
    and user_id = (select auth.uid())
    and exists (
      select 1
      from public.learning_chapters ch
      join public.learning_subjects s on s.id = ch.subject_id
      where ch.id::text = chapter_id
        and ch.is_published = true
        and s.is_active = true
        and s.class_id = public.current_assigned_class_id()
    )
  );
create policy "chapter progress update own assigned" on public.student_chapter_progress
  for update to authenticated
  using (
    public.is_approved_student()
    and user_id = (select auth.uid())
    and exists (
      select 1
      from public.learning_chapters ch
      join public.learning_subjects s on s.id = ch.subject_id
      where ch.id::text = chapter_id
        and ch.is_published = true
        and s.is_active = true
        and s.class_id = public.current_assigned_class_id()
    )
  )
  with check (
    public.is_approved_student()
    and user_id = (select auth.uid())
    and exists (
      select 1
      from public.learning_chapters ch
      join public.learning_subjects s on s.id = ch.subject_id
      where ch.id::text = chapter_id
        and ch.is_published = true
        and s.is_active = true
        and s.class_id = public.current_assigned_class_id()
    )
  );
create policy "chapter progress delete own" on public.student_chapter_progress
  for delete to authenticated
  using (public.is_approved_student() and user_id = (select auth.uid()));

commit;
