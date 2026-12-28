-- Anygoods LLC — Permisos de la API en proyectos nuevos de Supabase.
-- Los proyectos nuevos ya no dan acceso automático a las tablas de public, así que la función "telegram"
-- (rol service_role) necesita estos permisos. Los agentes entran como postgres y no los necesitan.
-- anon y authenticated quedan sin acceso: hoy ninguna aplicación inicia sesión con usuarios. Si algún día se crea una,
-- dar los permisos en otra migración y revisar antes quién puede registrarse.
revoke all on all tables in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;
grant usage on schema public to service_role;
grant select, insert, update, delete on all tables in schema public to service_role;
grant usage, select on all sequences in schema public to service_role;
