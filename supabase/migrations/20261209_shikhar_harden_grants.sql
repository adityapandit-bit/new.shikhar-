begin;

-- Supabase's default table grants include non-RLS privileges such as TRUNCATE.
-- Anonymous clients need no table access at all, and authenticated clients must
-- not be able to bypass row policies through those privileges.
revoke all on
  public.profiles,
  public.students,
  public.learning_admins,
  public.learning_classes,
  public.learning_subjects,
  public.learning_chapters,
  public.learning_topics,
  public.learning_resources,
  public.learning_tests,
  public.test_questions,
  public.test_attempts,
  public.test_answers,
  public.learning_progress,
  public.learning_ai_conversations,
  public.learning_ai_messages,
  public.ai_audit_log,
  public.student_test_attempts,
  public.student_chapter_progress,
  public.student_focus_sessions,
  public.student_preferences,
  public.app_resources
from public, anon;

revoke truncate, references, trigger, maintain on
  public.profiles,
  public.students,
  public.learning_admins,
  public.learning_classes,
  public.learning_subjects,
  public.learning_chapters,
  public.learning_topics,
  public.learning_resources,
  public.learning_tests,
  public.test_questions,
  public.test_attempts,
  public.test_answers,
  public.learning_progress,
  public.learning_ai_conversations,
  public.learning_ai_messages,
  public.ai_audit_log,
  public.student_test_attempts,
  public.student_chapter_progress,
  public.student_focus_sessions,
  public.student_preferences,
  public.app_resources
from authenticated;

revoke all on function public.is_admin() from public, anon;
revoke all on function public.is_approved_student() from public, anon;
revoke all on function public.current_assigned_class_id() from public, anon;
revoke all on function public.current_assigned_programme_id() from public, anon;
revoke all on function public.update_own_profile(text, text) from public, anon;
revoke all on function public.admin_review_student(uuid, text, uuid, text) from public, anon;
revoke all on function public.admin_list_students() from public, anon;
revoke all on function public.import_curriculum_json(jsonb) from public, anon;
revoke all on function public.submit_practice_test(uuid, jsonb, integer) from public, anon;
revoke all on function public.handle_new_user() from public, anon;
revoke all on function public.guard_profile_update() from public, anon;

grant execute on function public.is_admin() to authenticated;
grant execute on function public.is_approved_student() to authenticated;
grant execute on function public.current_assigned_class_id() to authenticated;
grant execute on function public.current_assigned_programme_id() to authenticated;
grant execute on function public.update_own_profile(text, text) to authenticated;
grant execute on function public.admin_review_student(uuid, text, uuid, text) to authenticated;
grant execute on function public.admin_list_students() to authenticated;
grant execute on function public.import_curriculum_json(jsonb) to authenticated;
grant execute on function public.submit_practice_test(uuid, jsonb, integer) to authenticated;

commit;
