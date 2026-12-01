-- Private reference text the agent function reads with the service key (the supplement
-- manual). Not readable by anon or authenticated: no policies, grants revoked. The text is
-- loaded outside this public repository.
create table if not exists public.agent_knowledge (
  source text not null,
  id text not null,
  title text not null,
  body text not null,
  ord integer not null,
  updated_at timestamptz not null default now(),
  primary key (source, id)
);
alter table public.agent_knowledge enable row level security;
revoke all on public.agent_knowledge from anon, authenticated;
