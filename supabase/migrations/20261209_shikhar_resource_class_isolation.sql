alter table public.app_resources
  add column if not exists class_id uuid references public.learning_classes(id) on delete cascade;

drop policy if exists "app resources read assigned programme" on public.app_resources;
create policy "app resources read assigned class" on public.app_resources
  for select to authenticated
  using (
    public.is_approved_student()
    and class_id = public.current_assigned_class_id()
  );
