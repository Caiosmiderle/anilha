-- The assistant keeps the whole request, up to 4000 characters (was 300): a pasted plan or a
-- long question was cut and could not be read back in the panel. Same access as before.
alter table public.agent_requests drop constraint if exists agent_requests_pedido_check;
alter table public.agent_requests
  add constraint agent_requests_pedido_check check (char_length(pedido) <= 4000);

create or replace function public.agent_log_request(
  p_pedido text, p_categoria text, p_nivel int, p_resultado text, p_avisos int
)
returns uuid
language sql
volatile
security definer
set search_path = public
as $$
  insert into public.agent_requests (user_id, pedido, categoria, nivel, resultado, avisos)
  values (
    public.require_uid(), left(p_pedido, 4000), left(p_categoria, 40), p_nivel, p_resultado,
    least(greatest(p_avisos, 0), 20)
  )
  returning id;
$$;
