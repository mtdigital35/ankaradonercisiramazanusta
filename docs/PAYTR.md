# PayTR iFrame API — sonradan tamamlanacak entegrasyon

**Durum:** PayTR etkin değil ve bu repoda gerçek merchant credential yok. Siparişler şimdilik kapıda nakit/kapıda POS ile kaydedilebilir. PayTR mağaza bilgileri onaylanınca bu notlar uygulanmalı. Online kart seçeneğini frontend'de açmak tek başına ödeme entegrasyonu değildir.

## Akış

1. Müşteri sepette online kartı seçtiğinde, kullanıcı oturumuyla Supabase Edge Function `paytr-create-session` çağrılır. Function mevcut sipariş kaydını okuyup DB'deki fiyatlardan toplamı yeniden hesaplar. Müşterinin gönderdiği tutarı, sepet toplamını, `merchant_oid` veya kullanıcı ID'sini güvenilir kabul etmez.
2. Edge Function PayTR iFrame API Step 1 alanlarını server-side POST ile `https://www.paytr.com/odeme/api/get-token` adresine gönderir. `merchant_oid` için benzersiz sipariş kimliği, tutar için PayTR'nin istediği kuruş biçimi ve PayTR dokümanındaki sepet serialization'ı kullanılmalı. HMAC-SHA256 token `merchant_key` + `merchant_salt` kullanılarak sadece function içinde üretilecek. `user_ip` proxy/header'lardan ancak Supabase runtime'ın güvenli doğruladığı şekilde ele alınmalı; kullanıcı tarafından gönderilen IP'ye güvenmeyin.
3. Function yalnız PayTR'den başarılı `token` döndüğünde onu frontend'e verir. Frontend `https://www.paytr.com/odeme/guvenli/{iframe_token}` iframe'ini gösterir. Token, merchant key/salt, service role hiçbir zaman tarayıcıya dönmez.
4. PayTR mağaza panelinde callback URL, örneğin `https://YOUR_PROJECT_REF.supabase.co/functions/v1/paytr-callback`, tanımlanır. `paytr-callback` PayTR server POST'unu alır; `merchant_oid`, status, total_amount ve PayTR'nın resmi callback hash şemasını `merchant_salt` ile constant-time karşılaştırır; tutar ve sipariş eşleşmesini doğrular. Idempotency kurulur. Yalnız doğrulanan callback, order/payment_status'u `paid` veya `payment_failed` olarak günceller ve admin panelinde Realtime event oluşturur. Webhook'a geçerli response body `OK` dönülür.
5. `merchant_ok_url` ve `merchant_fail_url` kullanıcı deneyimi için kullanılır; redirect hiçbir zaman tek başına ödeme onayı sayılmaz. Uygulama başarı/başarısız durumu DB'deki callback sonucundan okur.

## Kodun ekleneceği yerler

- `supabase/functions/paytr-create-session/index.ts`: yeni Edge Function. Merchant credentials'ı okur, siparişi DB'den doğrular, HMAC'ı üretir, PayTR token isteği yapar ve iframe token'ını döndürür.
- `supabase/functions/paytr-callback/index.ts`: yeni Edge Function. PayTR callback hash'ini `merchant_oid + merchant_salt + status + total_amount` dizisinin `merchant_key` ile HMAC-SHA256 imzasını Base64 kodlayıp POST `hash` alanıyla karşılaştırarak doğrular; order durumunu idempotent günceller. Uygun durumda yalnız düz metin `OK` döner. Bu uç, PayTR'den imzasız veya yetkisiz client sipariş güncellemesini asla kabul etmemelidir. Supabase CLI deploy'da callback için `--no-verify-jwt` gerekebilir; yalnız bu tek function'a uygularsanız içeride mutlaka PayTR hash kontrolü yapın.
- `app.js`: sepette `paymentMethod` seçenekleri bölümünde PayTR hazır ve callback testleri geçmiş olduğunda “Online kart (PayTR)” UI seçeneği ekleyin; checkout'ta `paytr-create-session` çağırıp gelen iframe token'ı gösterin. Şu an bu seçenek bilerek yok.
- `supabase/migrations/001_initial_schema.sql`: callback'in güncelleyeceği payment status alanları vardır. Yalnız server/admin yetkisi update edebilsin.

## Gerekli Edge Function secrets

Supabase Dashboard → Edge Functions → Secrets bölümünde PayTR onayı sonrası bu secret'ları ekleyin:

- `PAYTR_MERCHANT_ID`
- `PAYTR_MERCHANT_KEY`
- `PAYTR_MERCHANT_SALT`

Değerleri GitHub repo'ya veya `config.js` içine koymayın. Yerel testte `supabase/functions/.env` dosyasını sadece yerel makinede kullanın ve commit etmeyin.

## Sağlayıcının resmi kaynakları

- [PayTR iFrame API Step 1 — token isteği ve iframe](https://dev.paytr.com/en/iframe-api/iframe-api-1-adim)
- [PayTR iFrame API Step 2 — callback ile sonucu doğrulama](https://dev.paytr.com/en/iframe-api/iframe-api-2-adim)
- [Supabase Edge Function secrets](https://supabase.com/docs/guides/functions/secrets)

**Canlıya çıkmadan önce:** Merchant hesabı PayTR tarafından açılmış ve test/canlı modu belirlenmiş olmalı; callback URL mağaza paneline kaydedilmeli; token HMAC ve callback hash değerleri sağlayıcının güncel örnek kodlarıyla uyumlu test edilmeli; başarılı/başarısız/iptal/tekrar callback senaryoları denenmeli. Bu dosya adım adım yer tarifidir, tamamlanmış PayTR kodu değildir.
