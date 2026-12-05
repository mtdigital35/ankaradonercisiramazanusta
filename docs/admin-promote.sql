-- Yalnız dükkan sahibinin email adresini buraya yazın; Supabase Dashboard SQL Editor'da çalıştırın.
-- Önce bu e-posta ile Supabase Auth üzerinden normal müşteri hesabını oluşturup doğrulayın.
update public.profiles p
set role = 'admin', updated_at = now()
from auth.users u
where p.id = u.id
  and lower(u.email) = lower('DUKKAN_SAHIBI_EPOSTASI@ORNEK.COM');

-- Satır sayısı 1 olmalı; 0 ise e-posta hesabı henüz Auth'ta yoktur veya profil oluşturulmamıştır.
select p.id, u.email, p.role
from public.profiles p
join auth.users u on u.id = p.id
where p.role = 'admin';
