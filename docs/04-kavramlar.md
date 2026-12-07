# Kavramlar ve sık sorulan sorular

Komutlardan çok bu kavramları bilmek önemli. Cevapların her biri bu lab'da yapılan bir adıma bağlanıyor.

| Soru | Kısa cevap |
| --- | --- |
| Domain Controller (DC) ne işe yarar? | Active Directory veritabanını tutar, kullanıcı ve bilgisayarların kimliğini doğrular (Kerberos), GPO'ları dağıtır. |
| AD neden DNS olmadan çalışmaz? | İstemciler DC'yi DNS'teki SRV kayıtlarıyla bulur. İstemcinin DNS sunucusu DC değilse (örneğin 8.8.8.8) domain'e katılamaz, giriş yapamaz. Lab'da DHCP bu yüzden DNS olarak 10.99.99.10'u dağıtıyor. |
| Ters DNS nedir? | IP'den isme çözümleme (PTR kayıtları). Ters bölge yokken `nslookup` sunucu adını "Unknown" gösteriyordu. |
| Orman, ağaç ve domain arasındaki fark nedir? | Orman en üstteki güvenlik sınırıdır. Ağaç, aynı ad alanını paylaşan domain'lerdir. Domain, ortak bir veritabanı ve politikayla yönetilen nesneler topluluğudur. Lab: tek orman, tek domain (canlab.local). |
| OU ile güvenlik grubu arasındaki fark nedir? | OU yönetim ve GPO kapsamı içindir, bir nesne yalnızca bir OU'da bulunur. Grup ise izin vermek içindir, bir kullanıcı birçok grupta olabilir. Lab: Ayşe, Muhasebe OU'sunda ve GRP-Muhasebe grubunda. |
| Grup kapsamları nelerdir? | Global (aynı domain'deki kullanıcılar), Domain Local (kaynağa izin vermek için), Universal (ormanın genelinde). Önerilen yöntem: AGDLP. Kullanıcılar Global gruba, Global grup Domain Local gruba, izin de Domain Local gruba verilir. |
| DHCP bir adresi nasıl verir? | DORA: Discover → Offer → Request → Acknowledge. Bu süreç tamamlanamazsa Windows kendine 169.254.x.x (APIPA) adresi verir. |
| DHCP sunucusunu neden AD'de yetkilendirdik? | Domain'de izinsiz (rogue) bir DHCP sunucusunun adres dağıtmasını önlemek için. Yetkisiz bir Windows DHCP sunucusu servisi başlatmaz. |
| GPO'lar hangi sırayla uygulanır? | LSDOU: Local → Site → Domain → OU. Çakışmada en son uygulanan kazanır. "Enforced" ve "Block Inheritance" bu sırayı değiştirir. |
| Bir GPO'nun uygulanıp uygulanmadığını nasıl anlarsın? | `gpupdate /force` ile politikayı yenilersin, `gpresult /r` ile hangi GPO'ların uygulandığını görürsün. |
| Paylaşım ve NTFS izinleri nasıl birlikte çalışır? | İkisinden daha kısıtlayıcı olan geçerli olur. Paylaşım geniş açılır, asıl kısıtlama NTFS'te grup bazlı yapılır. |
| FSMO rolleri nelerdir? | Beş tek-sahipli rol: Schema Master, Domain Naming Master, RID Master, PDC Emulator, Infrastructure Master. Tek DC'li lab'da beşi de CANLAB-DC01'de. `netdom query fsmo` ile görülür. |
| Saat farkı neden giriş sorunlarına yol açar? | Kerberos, istemci ile DC arasında varsayılan olarak en fazla 5 dakikalık farka izin verir. Domain'in zaman kaynağı PDC Emulator'dur. |
| DSRM parolası nedir? | Directory Services Restore Mode parolası. AD bozulduğunda DC'yi kurtarma modunda açmak için kullanılır. Domain kurulurken belirlenir. |
| SYSVOL ne içerir? | GPO dosyalarını ve oturum açma scriptlerini (NETLOGON) tutan, DC'ler arasında çoğaltılan paylaşım. |
| Neden Server Core? | Grafik arayüz yok: daha az saldırı yüzeyi, daha az güncelleme, daha az RAM ve disk. Yönetim PowerShell veya uzaktaki araçlarla yapılır. |
| `.local` domain adı doğru bir seçim mi? | Lab için yeterli. Microsoft gerçek ortamlarda, sahip olunan bir alan adının alt alanını önerir (örneğin ad.firma.com.tr). |
