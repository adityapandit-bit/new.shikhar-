/* Shikhar Chat — realtime user-to-user chat on Supabase */
(() => {
  const SUPABASE_URL = "https://kmmufcxsyxvucfnyaril.supabase.co";
  const SUPABASE_ANON_KEY =
    "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImttbXVmY3hzeXh2dWNmbnlhcmlsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY0NzY2MDYsImV4cCI6MjExMjA1MjYwNn0.cQm0Edwz9yDutJGCwQel06MUHnqT3uznQzD_5mK7cO0";

  const client = supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);

  // ---------- DOM ----------
  const joinScreen = document.getElementById("join-screen");
  const joinBtn = document.getElementById("join-btn");
  const usernameInput = document.getElementById("username-input");
  const joinError = document.getElementById("join-error");

  const app = document.getElementById("app");
  const messagesEl = document.getElementById("messages");
  const emptyState = document.getElementById("empty-state");
  const onlineBadge = document.getElementById("online-badge");
  const meBadge = document.getElementById("me-badge");
  const leaveBtn = document.getElementById("leave-btn");
  const composerForm = document.getElementById("composer-form");
  const msgInput = document.getElementById("msg-input");
  const sendBtn = document.getElementById("send-btn");

  // ---------- State ----------
  let username = null;
  let messagesChannel = null;
  let presenceChannel = null;
  const seenIds = new Set(); // dedupe realtime vs optimistic adds

  // ---------- Helpers ----------
  const esc = (s) =>
    s.replace(/[&<>"']/g, (c) =>
      ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c])
    );

  const timeOf = (iso) => {
    const d = new Date(iso);
    return d.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
  };

  const scrollToBottom = () => {
    messagesEl.scrollTop = messagesEl.scrollHeight;
  };

  const showEmpty = () => {
    emptyState.classList.toggle("hidden", messagesEl.querySelectorAll(".msg").length > 0);
  };

  function renderMessage(m, { silent = false } = {}) {
    if (seenIds.has(m.id)) return;
    seenIds.add(m.id);

    const own = m.username === username;
    const div = document.createElement("div");
    div.className = "msg" + (own ? " own" : "");
    div.dataset.id = m.id;
    div.innerHTML = `
      <div class="meta"><span class="name">${esc(m.username)}</span><span>${timeOf(m.created_at)}</span></div>
      <div class="bubble">${esc(m.content)}</div>
    `;
    messagesEl.appendChild(div);
    showEmpty();

    // only autoscroll if near bottom or own message
    const nearBottom =
      messagesEl.scrollHeight - messagesEl.scrollTop - messagesEl.clientHeight < 140;
    if (own || nearBottom || !silent) scrollToBottom();
  }

  // ---------- Load history ----------
  async function loadHistory() {
    const { data, error } = await client
      .from("chat_messages")
      .select("*")
      .order("created_at", { ascending: true })
      .limit(50);

    if (error) {
      console.error("loadHistory:", error.message);
      return;
    }
    data.forEach((m) => renderMessage(m, { silent: true }));
    scrollToBottom();
  }

  // ---------- Realtime ----------
  function subscribeMessages() {
    messagesChannel = client
      .channel("public:chat_messages")
      .on(
        "postgres_changes",
        { event: "INSERT", schema: "public", table: "chat_messages" },
        (payload) => renderMessage(payload.new)
      )
      .subscribe((status) => {
        if (status === "SUBSCRIBED") console.log("realtime: messages subscribed");
        if (status === "CHANNEL_ERROR") onlineBadge.textContent = "realtime error";
      });
  }

  function subscribePresence() {
    presenceChannel = client.channel("online-users", {
      config: { presence: { key: username } },
    });

    presenceChannel
      .on("presence", { event: "sync" }, () => {
        const state = presenceChannel.presenceState();
        const names = Object.values(state).flat().map((p) => p.username);
        const n = new Set(names).size;
        onlineBadge.textContent = `${n} online`;
      })
      .subscribe(async (status) => {
        if (status === "SUBSCRIBED") {
          await presenceChannel.track({ username, joined_at: Date.now() });
        }
      });
  }

  // ---------- Send ----------
  async function sendMessage(text) {
    const content = text.trim();
    if (!content) return;

    sendBtn.disabled = true;
    const { error } = await client
      .from("chat_messages")
      .insert({ username, content });

    sendBtn.disabled = false;

    if (error) {
      console.error("send:", error.message);
      alert("Message nahi gaya: " + error.message);
      return;
    }
    // message renders via realtime event (deduped by id)
  }

  // ---------- Join / Leave ----------
  function enterChat(name) {
    username = name;
    localStorage.setItem("shikhar_chat_user", name);
    joinScreen.classList.add("hidden");
    app.classList.remove("hidden");
    meBadge.textContent = "@" + name;

    loadHistory();
    subscribeMessages();
    subscribePresence();
    msgInput.focus();
  }

  function leaveChat() {
    if (presenceChannel) client.removeChannel(presenceChannel);
    if (messagesChannel) client.removeChannel(messagesChannel);
    presenceChannel = messagesChannel = null;
    username = null;
    localStorage.removeItem("shikhar_chat_user");

    messagesEl.querySelectorAll(".msg").forEach((el) => el.remove());
    seenIds.clear();
    showEmpty();

    app.classList.add("hidden");
    joinScreen.classList.remove("hidden");
    usernameInput.value = "";
  }

  // ---------- Events ----------
  joinBtn.addEventListener("click", () => {
    const name = usernameInput.value.trim();
    if (!name) {
      joinError.textContent = "Username toh daalo bhai!";
      return;
    }
    if (name.length > 30) {
      joinError.textContent = "Username 30 se chhota hona chahiye.";
      return;
    }
    joinError.textContent = "";
    enterChat(name);
  });

  usernameInput.addEventListener("keydown", (e) => {
    if (e.key === "Enter") joinBtn.click();
  });

  composerForm.addEventListener("submit", (e) => {
    e.preventDefault();
    const text = msgInput.value;
    msgInput.value = "";
    sendMessage(text);
    msgInput.focus();
  });

  leaveBtn.addEventListener("click", leaveChat);

  // Auto-join if returning user
  const saved = localStorage.getItem("shikhar_chat_user");
  if (saved) enterChat(saved);
})();
