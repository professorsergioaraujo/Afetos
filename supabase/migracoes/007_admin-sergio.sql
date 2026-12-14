-- Primeiro administrador do Mapa AFETOS (precisa existir também como usuário em Authentication > Users).
insert into public.admins (email) values ('professorsergioaraujo@gmail.com') on conflict (email) do nothing;
