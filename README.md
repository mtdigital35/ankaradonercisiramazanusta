# Ankara Dönercisi Ramazan Usta — Menü ve sipariş

Mobil uyumlu Türkçe menü, gramaj/fiyat seçimi, sepet, müşteri hesabı ve sipariş geçmişi ile yönetici sipariş paneli. Önyüz statik HTML/CSS/JavaScript olarak GitHub Pages'e dağıtılır; kimlik doğrulama ve sipariş verisi Supabase Auth/Postgres/Edge Functions'tadır.

## Yayındaki özellikler

Kaynak QR menüden Tavuk Döner ve Et Döner ürünleri, açıklama, fotoğraf ve gramaj etiketleri işlendi. Karttan ödeme PayTR kurulana kadar kapalı; mevcut seçenekler kapıda nakit ve POS. Admin açık panelde yeni siparişleri Supabase Realtime üzerinden alır. Müşteri sipariş geçmişini aynı hesabında görür. Supabase bağlantı değerleri henüz eklenmediği sürece site tasarım/menü önizlemesi modundadır ve gerçek sipariş/hesap işlemi yapmaz.

Bazı döner gramajlarının fiyatı kaynaktan tek tek doğrulanamadı. Yalnızca doğrulanmış seçenekler satışa açık; kalan gramajlar admin gerçek fiyatı ekleyene kadar kapalıdır. Tavuk, et ve içecek ürünleri kaynak menüden işlendi. Detay ve ürün listesinin kaynağı: [`RESEARCH.md`](./RESEARCH.md).

## Kurulum dokümanları

- Supabase kurulumu, ilk admin hesabı, sipariş ve GitHub Pages: [`docs/SETUP.md`](./docs/SETUP.md)
- PayTR token/callback güvenliği ve dosyalarda nereye ekleneceği: [`docs/PAYTR.md`](./docs/PAYTR.md)
- İlk admin rolü SQL'i: [`docs/admin-promote.sql`](./docs/admin-promote.sql)
- Veritabanı migration: [`supabase/migrations/001_initial_schema.sql`](./supabase/migrations/001_initial_schema.sql)
- Supabase order Edge Function: [`supabase/functions/create-order/index.ts`](./supabase/functions/create-order/index.ts)

## Çalıştırma ve dağıtım

Önizleme için proje kökünde `python3 -m http.server 3000`; ardından `http://localhost:3000` adresini açın. Supabase hazırlığını tamamlamak için [`docs/SETUP.md`](./docs/SETUP.md) adımlarını izleyin. `config.js` içinde yalnızca Project URL + public/anon key bulunmalıdır. `.github/workflows/pages.yml` `main`e push olduğunda statik siteyi yayınlar; repo Settings → Pages altında **GitHub Actions** seçilmelidir.

PayTR secret'larını veya Supabase service-role key'i commit etmeyin; public repo açıldığında kod herkesçe görülebilir.

## Kullanılan teknik kaynaklar

- [PayTR iFrame API Step 1](https://dev.paytr.com/en/iframe-api/iframe-api-1-adim) · [PayTR iFrame API Step 2](https://dev.paytr.com/en/iframe-api/iframe-api-2-adim)
- [Supabase Row Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security) · [Supabase Edge Function secrets](https://supabase.com/docs/guides/functions/secrets)
- [GitHub Pages custom workflows](https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages)
