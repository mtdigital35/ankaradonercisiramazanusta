-- Restrict API execution for server-side and admin-only SECURITY DEFINER functions.
revoke all on function public.handle_new_user() from public, anon, authenticated;
revoke all on function public.is_admin() from public, anon, authenticated;
grant execute on function public.is_admin() to authenticated;
revoke all on function public.admin_update_order_status(uuid,text) from public, anon, authenticated;
grant execute on function public.admin_update_order_status(uuid,text) to authenticated;
