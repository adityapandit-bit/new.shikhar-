-- Keep the original RPCs intact for older app versions.
CREATE OR REPLACE FUNCTION public.list_chat_messages_with_receipts(p_conversation_id uuid)
RETURNS TABLE (id uuid, conversation_id uuid, sender_id uuid, body text, created_at timestamptz, read_at timestamptz)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $function$
  SELECT m.id, m.conversation_id, m.sender_id, m.body, m.created_at, m.read_at
  FROM public.chat_direct_messages m
  WHERE m.conversation_id = p_conversation_id AND public.is_chat_participant(p_conversation_id)
  ORDER BY m.created_at ASC, m.id ASC;
$function$;

-- Only mark the exact messages fetched by the recipient, not newer messages
-- that arrived between fetching and marking as read.
CREATE OR REPLACE FUNCTION public.mark_chat_messages_read(p_conversation_id uuid, p_message_ids uuid[])
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $function$
BEGIN
  IF NOT public.is_chat_participant(p_conversation_id) THEN
    RAISE EXCEPTION 'You do not have access to this conversation';
  END IF;
  UPDATE public.chat_direct_messages m SET read_at = now()
  WHERE m.conversation_id = p_conversation_id AND m.sender_id <> auth.uid()
    AND m.read_at IS NULL AND m.id = ANY(p_message_ids);
END;
$function$;
REVOKE ALL ON FUNCTION public.list_chat_messages_with_receipts(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.list_chat_messages_with_receipts(uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.mark_chat_messages_read(uuid, uuid[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mark_chat_messages_read(uuid, uuid[]) TO authenticated;
