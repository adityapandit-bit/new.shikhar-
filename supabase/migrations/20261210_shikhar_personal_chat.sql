-- Private one-to-one conversations between the SHIKHAR admin and approved students.
CREATE TABLE IF NOT EXISTS public.chat_conversations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  admin_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (student_id, admin_id)
);

CREATE TABLE IF NOT EXISTS public.chat_direct_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id uuid NOT NULL REFERENCES public.chat_conversations(id) ON DELETE CASCADE,
  sender_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  body text NOT NULL CHECK (char_length(btrim(body)) BETWEEN 1 AND 4000),
  created_at timestamptz NOT NULL DEFAULT now(),
  read_at timestamptz
);

CREATE INDEX IF NOT EXISTS chat_messages_conversation_created_idx
  ON public.chat_direct_messages (conversation_id, created_at);
CREATE INDEX IF NOT EXISTS chat_conversations_student_idx
  ON public.chat_conversations (student_id);

ALTER TABLE public.chat_conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chat_direct_messages ENABLE ROW LEVEL SECURITY;

CREATE OR REPLACE FUNCTION public.is_chat_participant(p_conversation_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.chat_conversations c
    WHERE c.id = p_conversation_id
      AND auth.uid() IN (c.student_id, c.admin_id)
  );
$function$;

DROP POLICY IF EXISTS "Chat participants can read conversations" ON public.chat_conversations;
CREATE POLICY "Chat participants can read conversations"
ON public.chat_conversations FOR SELECT TO authenticated
USING (auth.uid() IN (student_id, admin_id));

DROP POLICY IF EXISTS "Chat participants can read messages" ON public.chat_direct_messages;
CREATE POLICY "Chat participants can read messages"
ON public.chat_direct_messages FOR SELECT TO authenticated
USING (public.is_chat_participant(conversation_id));

-- Messages and conversations are created only through validated RPCs.
REVOKE ALL ON public.chat_conversations, public.chat_direct_messages FROM anon, authenticated;
GRANT SELECT ON public.chat_conversations, public.chat_direct_messages TO authenticated;

CREATE OR REPLACE FUNCTION public.start_chat_conversation(p_student_id uuid DEFAULT NULL)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_student uuid;
  v_admin uuid;
  v_conversation uuid;
BEGIN
  IF public.is_admin() THEN
    v_student := p_student_id;
  ELSE
    IF NOT public.is_approved_student() THEN
      RAISE EXCEPTION 'Only approved students and admins can start chats';
    END IF;
    v_student := auth.uid();
  END IF;
  IF v_student IS NULL OR NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = v_student AND role = 'student'
      AND approval_status = 'approved' AND is_active = true
  ) THEN
    RAISE EXCEPTION 'Choose an approved student';
  END IF;

  IF public.is_admin() THEN
    v_admin := auth.uid();
  ELSE
    SELECT id INTO v_admin FROM public.profiles
    WHERE role = 'admin' AND approval_status = 'approved' AND is_active = true
    ORDER BY created_at LIMIT 1;
  END IF;
  IF v_admin IS NULL THEN
    RAISE EXCEPTION 'No active admin is available';
  END IF;

  INSERT INTO public.chat_conversations (student_id, admin_id)
  VALUES (v_student, v_admin)
  ON CONFLICT (student_id, admin_id) DO UPDATE SET updated_at = now()
  RETURNING id INTO v_conversation;
  RETURN v_conversation;
END;
$function$;

CREATE OR REPLACE FUNCTION public.list_chat_conversations()
RETURNS TABLE (
  id uuid,
  student_id uuid,
  admin_id uuid,
  student_name text,
  student_email text,
  admin_name text,
  class_name text,
  last_message text,
  last_sender_id uuid,
  last_message_at timestamptz,
  unread_count bigint
)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT c.id, c.student_id, c.admin_id,
    student.full_name, student.email, admin.full_name,
    learning_class.name,
    last_message.body, last_message.sender_id, last_message.created_at,
    (SELECT count(*) FROM public.chat_direct_messages m
      WHERE m.conversation_id = c.id AND m.read_at IS NULL
        AND m.sender_id <> auth.uid()) AS unread_count
  FROM public.chat_conversations c
  JOIN public.profiles student ON student.id = c.student_id
  JOIN public.profiles admin ON admin.id = c.admin_id
  LEFT JOIN public.learning_classes learning_class ON learning_class.id = student.assigned_class_id
  LEFT JOIN LATERAL (
    SELECT m.body, m.sender_id, m.created_at
    FROM public.chat_direct_messages m WHERE m.conversation_id = c.id
    ORDER BY m.created_at DESC LIMIT 1
  ) last_message ON true
  WHERE auth.uid() IN (c.student_id, c.admin_id)
  ORDER BY COALESCE(last_message.created_at, c.created_at) DESC;
$function$;

CREATE OR REPLACE FUNCTION public.list_chat_messages(p_conversation_id uuid)
RETURNS TABLE (id uuid, conversation_id uuid, sender_id uuid, body text, created_at timestamptz)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT m.id, m.conversation_id, m.sender_id, m.body, m.created_at
  FROM public.chat_direct_messages m
  WHERE m.conversation_id = p_conversation_id AND public.is_chat_participant(p_conversation_id)
  ORDER BY m.created_at ASC;
$function$;

CREATE OR REPLACE FUNCTION public.send_chat_message(p_conversation_id uuid, p_body text)
RETURNS TABLE (id uuid, conversation_id uuid, sender_id uuid, body text, created_at timestamptz)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_message public.chat_direct_messages;
BEGIN
  IF NOT public.is_chat_participant(p_conversation_id) THEN
    RAISE EXCEPTION 'You do not have access to this conversation';
  END IF;
  INSERT INTO public.chat_direct_messages (conversation_id, sender_id, body)
    VALUES (p_conversation_id, auth.uid(), btrim(p_body))
    RETURNING * INTO v_message;
  UPDATE public.chat_conversations AS c SET updated_at = v_message.created_at WHERE c.id = p_conversation_id;
  RETURN QUERY SELECT v_message.id, v_message.conversation_id, v_message.sender_id, v_message.body, v_message.created_at;
END;
$function$;

CREATE OR REPLACE FUNCTION public.mark_chat_read(p_conversation_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF NOT public.is_chat_participant(p_conversation_id) THEN
    RAISE EXCEPTION 'You do not have access to this conversation';
  END IF;
  UPDATE public.chat_direct_messages SET read_at = now()
  WHERE conversation_id = p_conversation_id AND sender_id <> auth.uid() AND read_at IS NULL;
END;
$function$;

REVOKE ALL ON FUNCTION public.is_chat_participant(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_chat_participant(uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.start_chat_conversation(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.start_chat_conversation(uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.list_chat_conversations() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.list_chat_conversations() TO authenticated;
REVOKE ALL ON FUNCTION public.list_chat_messages(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.list_chat_messages(uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.send_chat_message(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.send_chat_message(uuid, text) TO authenticated;
REVOKE ALL ON FUNCTION public.mark_chat_read(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mark_chat_read(uuid) TO authenticated;

DO $do$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.chat_direct_messages;
  END IF;
END
$do$;
