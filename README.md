# CANLAB – Windows Server 2025 Active Directory Lab

VirtualBox üzerinde kurulan, fiziksel ağdan tamamen izole iki makinelik bir Active Directory ortamı. Sunucu tarafındaki her iş Windows Server 2025 **Server Core** üzerinde, grafik arayüz olmadan **PowerShell** ile yapıldı. Kurulumun yanında, BT destek ve sistem yönetiminde sık karşılaşılan durumlar senaryo olarak uygulandı; yol boyunca çıkan sorunlar sebep ve çözümleriyle kayda geçirildi.

Notlar Türkçedir ve komutlar kopyalanıp çalıştırılabilecek şekilde hazırdır.

## Neler yapıldı

- **Altyapı:** Domain Controller, DNS (ileri ve ters bölge), DHCP (kapsam, seçenekler, AD yetkilendirmesi)
- **Dizin yapısı:** Departman bazlı OU'lar, güvenlik grupları, test kullanıcıları (hazır script ile)
- **Güvenlik:** Parola ve hesap kilitleme politikası, USB depolama engelleme GPO'su, yardım masasına en az yetkiyle yetki devri
- **Dosya paylaşımı:** Grup bazlı NTFS izinleri, erişim tabanlı numaralandırma, oturum açma scriptiyle ağ sürücüsü
- **Yönetim:** Server Core'u Windows 11 istemciden uzaktan PowerShell (WinRM) ile yönetmek
- **Senaryolar:** Silinen kullanıcıyı geri getirme, hesap kilitlenmesinin kaynağını bulma, yetki devri, işten ayrılan çalışan, kullanıcı GPO'su, CSV'den toplu kullanıcı açma

## Mimari

```mermaid
flowchart LR
    subgraph HOST["Ana bilgisayar · VirtualBox 7"]
        subgraph NET["Dahili Ağ 'canlab' · 10.99.99.0/24"]
            DC["CANLAB-DC01<br/>Windows Server 2025 Core<br/>10.99.99.10 (sabit)<br/>AD DS · DNS · DHCP"]
            PC["CANLAB-PC01<br/>Windows 11 Enterprise<br/>10.99.99.100 (DHCP)<br/>canlab.local üyesi"]
            PC <-- "DHCP · DNS · oturum · PowerShell" --> DC
        end
        NAT["NAT kartı<br/>yalnızca etkinleştirme için, kapalı"]
        DC -.-> NAT
    end
    NAT -.-> INET["İnternet"]
    NET -. "bağlantı yok (Bridged kullanılmadı)" .- LAN["Fiziksel ağ"]
```

| Bilgi | Değer |
| --- | --- |
| Domain | canlab.local · NetBIOS: CANLAB · işlev düzeyi Windows2025Domain |
| DHCP kapsamı | 10.99.99.100 – 10.99.99.200 · kira süresi 8 gün · DNS 10.99.99.10 |
| OU yapısı | CANLAB → Kullanicilar (BT, Muhasebe, Uretim) · Bilgisayarlar · Gruplar · Sunucular · Ayrilanlar |
| Kullanıcılar ve gruplar | 7 test kullanıcısı (3'ü CSV'den toplu açıldı), departman başına bir güvenlik grubu (GRP-BT, GRP-Muhasebe, GRP-Uretim) |
| GPO'lar | PC-USB-Depolama-Engelle (Bilgisayarlar OU) · parola ve kilitleme politikası (Default Domain Policy) |
| Paylaşım | `\\CANLAB-DC01\Departmanlar` · grup bazlı NTFS izinleri · erişim tabanlı numaralandırma · M: sürücüsü |
| VM kaynakları | DC: 4 GB RAM, 2 CPU, 50 GB disk · İstemci: 4 GB RAM, 2 CPU, 64 GB disk (ikisi de dinamik) |
| Lisans | Microsoft'un ücretsiz deneme (Evaluation) sürümleri |

## İçerik

| Dosya | Ne var |
| --- | --- |
| [docs/01-kurulum.md](docs/01-kurulum.md) | Kurulum adımları ve kullanılan komutlar (8 aşama) |
| [docs/02-senaryolar.md](docs/02-senaryolar.md) | Senaryo kitapçığı: adım adım komutlar, beklenen sonuç ve lab'da alınan gerçek sonuç |
| [docs/03-sorunlar.md](docs/03-sorunlar.md) | Karşılaşılan sorunlar: belirti, sebep, çözüm |
| [docs/04-kavramlar.md](docs/04-kavramlar.md) | Temel kavramlar ve sık sorulan sorular |
| [docs/05-kopya-kagidi.md](docs/05-kopya-kagidi.md) | Sık kullanılan komutlar |
| [scripts/01-ou-kullanici.ps1](scripts/01-ou-kullanici.ps1) | OU, test kullanıcıları ve grupları tek seferde oluşturan script |

## Senaryolar

| # | Senaryo | Durum |
| --- | --- | --- |
| 1 | Yanlışlıkla silinen kullanıcıyı AD Geri Dönüşüm Kutusu'ndan geri getirmek | Tamamlandı |
| 2 | Hesabı hangi bilgisayarın kilitlediğini bulmak (olay 4740) | Tamamlandı |
| 3 | Yardım masasına yalnızca parola sıfırlama ve kilit açma yetkisi devretmek | Tamamlandı |
| 4 | İşten ayrılan çalışanın hesabını kapatmak | Tamamlandı |
| 5 | Kullanıcı tarafı GPO: ekran kilidi | Tamamlandı |
| 6 | CSV'den toplu kullanıcı açma | Tamamlandı |

## Öne çıkan sorunlar

Lab'ın en öğretici kısmı, beklendiği gibi gitmeyen adımlar oldu. Birkaç örnek (tamamı [docs/03-sorunlar.md](docs/03-sorunlar.md) içinde):

- **Kilitlenme testi sessizce başarısız oldu.** Hatalar `2>$null` ile gizlendiği için bağlantının hiç kurulmadığı (hata 1219) görülmemişti; eski bir 4740 kaydı da yeni sanılabilirdi. Ders: test sırasında hataları gizleme, zaman damgasına bak.
- **6 yanlış denemede hesap kilitlenmedi.** `BadLogonCount` 3'te kalmıştı; aynı yanlış parolanın tekrarı her seferinde sayılmıyor gibiydi. Farklı parolalarla tekrarlanınca hesap kilitlendi ve kaynak bilgisayar bulundu.
- **Yetki devri doğru olduğu halde `net user` "Access is denied" verdi.** Grup üyeliği `whoami /groups` ile doğrulandı; aynı işlem LDAP (ADSI) üzerinden çalıştı. Ders: yetki devrini, yardım masasının gerçekte kullanacağı araçla test et.
- **Administrator parolası beklenmedik şekilde değişti.** Test komutu yanlış (yönetici) pencerede de çalışmıştı. DC'deki 4724 olaylarıyla kimin, ne zaman sıfırladığı bulundu; yetki devrinde açık olmadığı doğrulandı.
- **Ekran kilidi GPO'su uygulandığı halde çalışmadı.** `gpresult` ve kayıt defteri adım adım kontrol edildi; ayar ancak yeniden oturum açınca etkili oldu.
- **GPO sunucuda görünmedi.** `gpresult` DC üzerinde çalıştırılmıştı; DC, GPO'nun bağlı olduğu OU'da değil. Hata değil, GPO kapsamının kanıtı.

## Kendin kurmak istersen

- VirtualBox 7, Windows Server 2025 ve Windows 11 Enterprise deneme ISO'ları (Microsoft Evaluation Center)
- En az 16 GB RAM ve yaklaşık 60 GB boş disk
- Ağ kartı **Dahili Ağ** (Internal Network) olmalı; lab'ı fiziksel ağa (Bridged) bağlama, kendi DHCP sunucusu ağdaki cihazlara adres dağıtabilir
- Anlık görüntüleri VM'ler kapalıyken al; açıkken alınan görüntü RAM'i de kaydeder ve disk hızla dolar
- Adımlar: [docs/01-kurulum.md](docs/01-kurulum.md)

> Dokümanlardaki parolalar yalnızca bu izole lab için uydurulmuş test parolalarıdır.

## Sonraki adımlar

- [x] Domain, DNS, DHCP, OU, kullanıcı ve gruplar
- [x] Parola ve kilitleme politikası, USB engelleme GPO'su
- [x] Departman klasörleri, grup bazlı izinler, M: sürücüsü
- [x] Ters DNS bölgesi
- [x] Senaryo 1–6
- [ ] RSAT ile grafik arayüzden yönetim (Group Policy Management). Ana makinenin diski yetmediği için ertelendi.

## Hazırlayan

**Muhammet Can Topaloğlu** · BT Uzmanı · [LinkedIn](https://www.linkedin.com/in/mcantopaloglu) · [GitHub](https://github.com/MuhammetCanTopaloglu)
