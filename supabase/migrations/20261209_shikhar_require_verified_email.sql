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
  v_email_verified boolean;
begin
  if not public.is_admin() then
    raise exception 'Administrator access required.';
  end if;
  if p_status not in ('pending', 'approved', 'rejected') then
    raise exception 'Invalid approval status.';
  end if;
  if p_status = 'approved' then
    select (email_confirmed_at is not null) into v_email_verified
    from auth.users
    where id = p_user_id;
    if coalesce(v_email_verified, false) = false then
      raise exception 'The student must verify their email before approval.';
    end if;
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

create or replace function public.admin_list_students()
returns table (
  id uuid,
  full_name text,
  email text,
  phone text,
  approval_status text,
  approval_note text,
  is_active boolean,
  assigned_class_id uuid,
  created_at timestamptz,
  email_verified boolean
)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id,
         p.full_name,
         p.email,
         p.phone,
         p.approval_status,
         p.approval_note,
         p.is_active,
         p.assigned_class_id,
         p.created_at,
         (u.email_confirmed_at is not null) as email_verified
  from public.profiles p
  join auth.users u on u.id = p.id
  where p.role = 'student'
    and public.is_admin()
  order by p.created_at desc;
$$;

revoke all on function public.admin_list_students() from public, anon;
grant execute on function public.admin_list_students() to authenticated;
