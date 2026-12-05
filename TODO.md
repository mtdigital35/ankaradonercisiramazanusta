# TODO

## 1. Menü ve sipariş deneyimi
- [ ] Kullanıcının verdiği menü sitesini temel alarak Ankara Dönercisi Ramazan Usta markalı, mobil öncelikli dijital menüyü oluştur; Tavuk Döner, Et Döner ve İçecekler kategorilerini, ürüne ait açıklama ve gerçek fiyat/gramaj seçeneklerini göster.
- [ ] Müşteri ürün ve gramaj seçebilsin, sepete ekleyebilsin, miktarı düzenleyebilsin ve sipariş oluşturma adımına geçebilsin.
- [ ] PayTR henüz etkin değilken online kart tahsilatı yapıldığı izlenimi verme; ödeme yöntemi durumunu açıkça göster ve ödeme entegrasyonunu sunucu tarafında tamamlanacak şekilde hazır bırak.

## 2. Müşteri hesapları ve sipariş geçmişi
- [ ] Müşteri hesap oluşturabilsin ve giriş yapabilsin.
- [ ] Müşteri kendi geçmiş siparişlerini ve her siparişin güncel durumunu görüntüleyebilsin; başka müşterilerin siparişlerine erişemesin.
- [ ] Sipariş oluşturma güvenli sunucu fonksiyonundan geçsin; toplam tutar veritabanındaki aktif ürün/gramaj fiyatlarından hesaplansın.

## 3. İşletme yönetici paneli ve bildirim
- [ ] Dükkan sahibi için ayrı admin rolü ve giriş yapan yöneticiye özel sipariş paneli olsun.
- [ ] Admin yeni siparişleri gerçek zamanlı görebilsin ve yeni sipariş geldiğinde panel içi bildirim/toast alsın.
- [ ] Admin sipariş durumunu güncelleyebilsin; müşteri kendi siparişinde güncel durumu görsün.
- [ ] İlk admin hesabının Supabase Auth'ta nasıl oluşturulacağı ve admin rolünün güvenli biçimde nasıl verileceği açıklansın; hiçbir ortak admin şifresi uygulamaya gömülmesin.

## 4. Supabase backend hazırlığı
- [ ] Projede çalıştırılabilir SQL migration ile ürün/gramaj, profil, sipariş ve sipariş kalemi tabloları, indeksler, seed menü, RLS ve yetki kuralları sağlansın.
- [ ] Sipariş oluşturma için Edge Function kaynak kodu ve Supabase kurulum/yayınlama adımları bulunsun.
- [ ] Supabase proje URL'si ile yalnızca public/anon istemci anahtarının ön yüze nerede ekleneceği açıklansın; service-role anahtarı hiçbir zaman frontend'e veya GitHub deposuna konmasın.

## 5. PayTR ve yayınlama
- [ ] PayTR entegrasyonu uygulanmamışsa bunu açıkça belirt; token üretimi ve callback için sunucu tarafında ayrılmış kod noktaları, gereken değişkenler, URL'ler ve test adımları belgede olsun.
- [ ] Proje `ankaradonercisiramazanusta` adlı GitHub deposunda, GitHub Pages ile statik olarak yayınlanabilsin; Actions iş akışı ve GitHub ayarı belgede bulunsun.
- [ ] Kamuya açık depoya hiçbir API anahtarı, parola, canlı mağaza bilgisi veya service-role credential yazılmasın.
