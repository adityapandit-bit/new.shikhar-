import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function text(value: unknown, max = 20000) {
  return typeof value === "string" ? value.slice(0, max) : "";
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return jsonResponse({ error: "Method not allowed" }, 405);

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const openAiKey = Deno.env.get("OPENAI_API_KEY");
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return jsonResponse({ error: "Server configuration is incomplete." }, 503);
  }

  const authHeader = req.headers.get("Authorization") ?? "";
  const token = authHeader.replace(/^Bearer\s+/i, "");
  if (!token) return jsonResponse({ error: "Authentication required." }, 401);

  try {
    const payload = await req.json();
    const message = text(payload?.message, 4000).trim();
    if (!message) return jsonResponse({ error: "Message is required." }, 400);
    const requestedConversationId = text(payload?.conversation_id, 100) || null;

    const userClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: `Bearer ${token}` } },
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: authData, error: authError } = await userClient.auth.getUser(token);
    if (authError || !authData.user) return jsonResponse({ error: "Invalid or expired session." }, 401);

    const service = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const userId = authData.user.id;
    const { data: profile, error: profileError } = await service
      .from("profiles")
      .select("id,role,approval_status,is_active,assigned_class_id,full_name")
      .eq("id", userId)
      .maybeSingle();
    if (profileError || !profile) return jsonResponse({ error: "Profile not found." }, 403);
    const isAdmin = profile.role === "admin" && profile.is_active === true;
    const isStudent = profile.role === "student" && profile.approval_status === "approved" && profile.is_active === true;
    if (!isAdmin && !isStudent) return jsonResponse({ error: "Your account does not have AI access yet." }, 403);

    let syllabusContext = "";
    if (isStudent && profile.assigned_class_id) {
      const { data: learningClass } = await service
        .from("learning_classes")
        .select("id,name,programme_id")
        .eq("id", profile.assigned_class_id)
        .maybeSingle();
      const { data: subjects } = await service
        .from("learning_subjects")
        .select("id,name")
        .eq("class_id", profile.assigned_class_id)
        .eq("is_active", true)
        .order("name");
      const contextParts: string[] = [`Class: ${learningClass?.name ?? "Assigned class"}`];
      for (const subject of subjects ?? []) {
        const { data: chapters } = await service
          .from("learning_chapters")
          .select("id,title,description")
          .eq("subject_id", subject.id)
          .eq("is_published", true)
          .order("chapter_number")
          .limit(30);
        contextParts.push(`Subject: ${subject.name}`);
        for (const chapter of chapters ?? []) {
          contextParts.push(`Chapter: ${chapter.title}. ${text(chapter.description, 300)}`);
          const { data: topics } = await service
            .from("learning_topics")
            .select("title,content")
            .eq("chapter_id", chapter.id)
            .eq("is_published", true)
            .order("topic_order")
            .limit(8);
          for (const topic of topics ?? []) {
            contextParts.push(`Topic: ${topic.title}\n${text(topic.content, 1200)}`);
          }
        }
      }
      syllabusContext = contextParts.join("\n").slice(0, 18000);
    }

    let conversationId = requestedConversationId;
    if (conversationId) {
      const { data: conversation, error: conversationError } = await service
        .from("learning_ai_conversations")
        .select("id,student_id")
        .eq("id", conversationId)
        .eq("student_id", userId)
        .maybeSingle();
      if (conversationError || !conversation) return jsonResponse({ error: "Conversation not found." }, 404);
    } else {
      const { data: conversation, error: conversationError } = await service
        .from("learning_ai_conversations")
        .insert({ student_id: userId, title: message.slice(0, 70) })
        .select("id")
        .single();
      if (conversationError || !conversation) return jsonResponse({ error: "Could not start a conversation." }, 500);
      conversationId = conversation.id;
    }

    const { data: historyRows, error: historyError } = await service
      .from("learning_ai_messages")
      .select("sender,message,created_at")
      .eq("conversation_id", conversationId)
      .order("created_at", { ascending: false })
      .limit(14);
    if (historyError) return jsonResponse({ error: "Could not load conversation history." }, 500);
    const history = (historyRows ?? []).reverse();

    const { error: userMessageError } = await service
      .from("learning_ai_messages")
      .insert({ conversation_id: conversationId, sender: "user", message });
    if (userMessageError) return jsonResponse({ error: "Could not save your message." }, 500);

    if (!openAiKey) return jsonResponse({ error: "OPENAI_API_KEY is not configured on the server." }, 503);

    const systemPrompt = isAdmin
      ? "You are SHIKHAR Admin Copilot. Help the administrator plan curriculum, draft questions, review chapter structure and understand learning activity. Be concise and practical. Never claim that you changed database records; provide drafts and exact steps for the admin to review."
      : `You are SHIKHAR AI, a supportive tutor for an approved student. Answer only from the assigned class syllabus context when possible. If the context does not contain the answer, say so and offer a clearly labelled general explanation. Do not mention other classes or private data. Use simple Indian-English classroom language and include short examples.\n\nASSIGNED SYLLABUS CONTEXT:\n${syllabusContext || "No published syllabus context is available yet."}`;

    const openAiMessages = [
      { role: "system", content: systemPrompt },
      ...history.map((row) => ({ role: row.sender === "user" ? "user" : "assistant", content: text(row.message, 6000) })),
      { role: "user", content: message },
    ];

    const openAiResponse = await fetch("https://api.openai.com/v1/chat/completions", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${openAiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: Deno.env.get("OPENAI_MODEL") || "gpt-4o-mini",
        messages: openAiMessages,
        temperature: 0.35,
        max_tokens: 900,
      }),
    });
    if (!openAiResponse.ok) {
      return jsonResponse({ error: "The AI provider could not complete this request." }, 502);
    }
    const openAiData = await openAiResponse.json();
    const reply = text(openAiData?.choices?.[0]?.message?.content, 12000).trim();
    if (!reply) return jsonResponse({ error: "The AI provider returned an empty response." }, 502);

    const { error: assistantMessageError } = await service
      .from("learning_ai_messages")
      .insert({ conversation_id: conversationId, sender: "assistant", message: reply });
    if (assistantMessageError) return jsonResponse({ error: "Could not save the AI response." }, 500);

    if (isAdmin) {
      await service.from("ai_audit_log").insert({
        admin_id: userId,
        action: "admin_ai_chat",
        summary: message.slice(0, 160),
        details: { conversation_id: conversationId, model: Deno.env.get("OPENAI_MODEL") || "gpt-4o-mini" },
      });
    }

    return jsonResponse({ reply, conversation_id: conversationId });
  } catch (error) {
    console.error("shikhar-ai failure", error);
    return jsonResponse({ error: "Unexpected AI service error." }, 500);
  }
});
