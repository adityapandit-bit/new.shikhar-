# new.shikhar-

## Shikhar Chat 💬

Realtime user-to-user chat app — plain HTML/CSS/JS + Supabase (Realtime, Postgres, RLS).

### Features
- **Realtime messages** — Supabase `postgres_changes` se live message updates
- **Presence** — header me "N online" dikhta hai (Supabase Realtime presence)
- **History** — join karte hi last 50 messages load hote hain
- **No build step** — static files, seedha chalta hai
- **RLS protected** — `chat_messages` table par anon ke liye sirf SELECT + INSERT allowed

### Structure
```
chat/
├── index.html          # Join screen + chat UI
├── style.css           # Dark chat theme
├── app.js              # Supabase client, realtime, presence logic
└── vendor/supabase.js  # supabase-js UMD bundle (local, no CDN)
```

### Run locally
```bash
python3 -m http.server 3000 --bind 0.0.0.0 --directory chat
```
Then open `http://localhost:3000` — do browser tabs me alag usernames se kholo aur live chat karo.

### Supabase setup (already done)
- Table: `public.chat_messages (id, username, content, created_at)`
- RLS: `chat_messages_select` / `chat_messages_insert` policies for `anon`
- Realtime: table added to `supabase_realtime` publication
- Grants: `SELECT, INSERT` to `anon`, `authenticated`, `service_role`

> Note: the project already had a `messages` table (used by another app) — this chat
> intentionally uses its own `chat_messages` table so nothing else is affected.
