# Ankara Dönercisi Ramazan Usta — Menü ve sipariş

Canlı site: **[ankaradonercisiramazanusta](https://mtdigital35.github.io/ankaradonercisiramazanusta/)**. Kaynak depo: [mtdigital35/ankaradonercisiramazanusta](https://github.com/mtdigital35/ankaradonercisiramazanusta).

## Kurulu durum

- GitHub Pages, `main` dalına gelen push'larla `.github/workflows/pages.yml` üzerinden otomatik yayımlanır.
- Supabase projesi oluşturuldu; URL ve yalnızca public `sb_publishable_...` key `config.js` içinde yer alır. Secret/service-role anahtarı yoktur.
- Veritabanında menü, profiller, siparişler ve sipariş kalemleri tabloları, RLS politikaları, yönetici RPC'si, Realtime yayını ve QR menü seed verisi kuruldu.
- `create-order` Edge Function yayımlandı ve JWT doğrulaması açık. Menü public key ile okunuyor; fonksiyon geçerli kullanıcı oturumu olmadan sipariş kabul etmiyor.
- PayTR özellikle sona bırakıldı. Şimdilik ödeme kapıda nakit veya POS; online kartla ödeme kapalı.

## Tamamlanması gereken işletme ayarları

1. Supabase Auth URL Configuration'da Site URL ve redirect adresini canlı Pages adresi yapın. Üretimde müşteri e-postaları için kendi SMTP sağlayıcınızı Supabase Auth'a bağlayıp doğrulama e-postasını test edin.
2. Dükkan sahibi canlı sitede normal hesap açıp e-posta doğrulamasını tamamladıktan sonra `docs/admin-promote.sql` sorgusuyla kendi e-postasını yönetici yapmalıdır. Ortak admin şifresi yoktur.
3. Fiyatı QR menüden doğrulanamayan gramajlar bilinçli olarak satış dışıdır. Canlı sipariş almadan önce işletme sahibi tüm ürün ve fiyatları doğrulasın.
4. PayTR hesabı ve merchant bilgileri hazır olunca `docs/PAYTR.md` yönergelerini izleyin.

Yeni siparişler, yönetici paneli açıkken Realtime ile panel içi bildirim verir. Bu sürümde SMS/e-posta/push sipariş bildirimi yapılandırılmamıştır.

## Belgeler

- Supabase, Auth, ilk admin, sipariş ve canlı Pages kurulum adımları: [`docs/SETUP.md`](./docs/SETUP.md)
- PayTR sunucu tarafı token/callback planı: [`docs/PAYTR.md`](./docs/PAYTR.md)
- İlk admin rolü SQL'i: [`docs/admin-promote.sql`](./docs/admin-promote.sql)
- Başlangıç şema migration'ı: [`supabase/migrations/001_initial_schema.sql`](./supabase/migrations/001_initial_schema.sql)
- SECURITY DEFINER yetki düzeltmesi: [`supabase/migrations/002_security_definer_acl.sql`](./supabase/migrations/002_security_definer_acl.sql)
- Sipariş Edge Function: [`supabase/functions/create-order/index.ts`](./supabase/functions/create-order/index.ts)

**Güvenlik:** `config.js` içindeki Supabase publishable key tarayıcıya açık olması için tasarlanmıştır; erişim sınırını RLS sağlar. Supabase `service_role` ve PayTR merchant secrets hiçbir zaman repoya, HTML'e veya istemci koduna konmamalıdır.
