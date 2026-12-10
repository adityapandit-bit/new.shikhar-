begin;

-- Students may erase their own history, but can never insert forged scores or
-- modify a server-graded result.
revoke insert, update on public.student_test_attempts from public, anon, authenticated;
grant select, delete on public.student_test_attempts to authenticated;

drop policy if exists "student attempts delete own" on public.student_test_attempts;
create policy "student attempts delete own" on public.student_test_attempts
  for delete to authenticated
  using (public.is_approved_student() and user_id = (select auth.uid()));

commit;
