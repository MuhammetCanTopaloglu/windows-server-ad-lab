# Senaryo kitapçığı

Gerçek hayatta sık yaşanan durumların lab'da uygulaması; her senaryo kopyalayıp yapıştıracak şekilde hazır.

**Başlamadan:** VM'leri aç (önce DC01), PC01'de `CANLAB\Administrator` ile gir, Windows Update'in duraklatılmış olduğunu kontrol et. `[CANLAB-DC01]` yazan komutlar `Enter-PSSession CANLAB-DC01` sonrası, `[PC01]` yazanlar `Exit-PSSession` sonrası çalıştırılır.

| # | Senaryo | Durum |
| --- | --- | --- |
| 1 | Yanlışlıkla silinen kullanıcıyı geri getirmek | Yapıldı (4 Aralık) |
| 2 | Hesabı hangi bilgisayarın kilitlediğini bulmak | Yapıldı (7 Aralık) |
| 3 | Yardım masasına yetki devri | Yapıldı (7 Aralık) |
| 4 | İşten ayrılan çalışan | Yapıldı (7 Aralık) |
| 5 | Kullanıcı tarafı GPO: ekran kilidi | Yapıldı (7 Aralık) |
| 6 | CSV'den toplu kullanıcı açma | Yapıldı (7 Aralık) |

## Senaryo 1 – Yanlışlıkla silinen kullanıcıyı geri getirmek

AD Geri Dönüşüm Kutusu açıkken silinen kullanıcı, grup üyelikleri ve parolasıyla birlikte geri gelir. Bu özellik bir kez açılınca kapatılamaz.

```powershell
# [CANLAB-DC01] Geri Dönüşüm Kutusu'nu aç (bir kez yeterli)
Enable-ADOptionalFeature -Identity "Recycle Bin Feature" -Scope ForestOrConfigurationSet -Target "canlab.local" -Confirm:$false

# Sil ve silindiğini gör
Remove-ADUser elif.celik -Confirm:$false
Get-ADUser elif.celik

# Silinmiş nesneyi bul ve geri getir
Get-ADObject -Filter 'SamAccountName -eq "elif.celik"' -IncludeDeletedObjects -Properties LastKnownParent | Select-Object Name, LastKnownParent
Get-ADObject -Filter 'SamAccountName -eq "elif.celik"' -IncludeDeletedObjects | Restore-ADObject

# Doğrula
Get-ADUser elif.celik | Select-Object Name, Enabled, DistinguishedName
Get-ADPrincipalGroupMembership elif.celik | Select-Object Name
```

**Gerçek hayatta:** "Yanlışlıkla silinen kullanıcıyı AD Geri Dönüşüm Kutusu'ndan grup üyelikleriyle birlikte geri getiririm; bu özelliğin açık olduğundan önceden emin olurum."

## Senaryo 2 – Hesabı hangi bilgisayarın kilitlediğini bulmak

"Hesabım sürekli kilitleniyor ama ben yanlış girmiyorum" şikayetinin cevabı: DC'deki 4740 olayı kilitleyen bilgisayarı gösterir.

```powershell
# [PC01] Telefonda eski parolası kalmış kullanıcıyı taklit et: 6 FARKLI yanlış parola
# Sunucuya IP ile bağlan; her turda $_ 1..6 olur → YanlisParola1, YanlisParola2...
1..6 | ForEach-Object { net use \\10.99.99.10\IPC$ /user:CANLAB\ayse.demir "YanlisParola$_" }

# [CANLAB-DC01] Hesap kilitlendi mi, sayaç kaçta?
Get-ADUser ayse.demir -Properties LockedOut, BadLogonCount | Select-Object Name, LockedOut, BadLogonCount

# Kilitlenme olayını ve kaynağını bul
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4740} -MaxEvents 5 | Select-Object TimeCreated, @{n='Kullanici';e={$_.Properties[0].Value}}, @{n='KilitleyenBilgisayar';e={$_.Properties[1].Value}}

# Kilidi aç ve doğrula
Unlock-ADAccount ayse.demir
Get-ADUser ayse.demir -Properties LockedOut | Select-Object Name, LockedOut
```

**Beklenen:** Denemelerde önce 1326 (yanlış parola), eşik aşılınca 1909 (hesap kilitli) hatası. DC'de `LockedOut: True`, 4740 listesinin en üstünde **bugünün tarihli** satır ve KilitleyenBilgisayar sütununda CANLAB-PC01.

**7 Aralık sonucu:** 09:59'da kilitlendi, `BadLogonCount: 5`, kaynak CANLAB-PC01.

**Dikkat edilecekler:**
- 4740 listesinde **TimeCreated** sütununa bak; eski bir kilitlenme kaydını yeni sanma (ilk denemede yalnızca 1 Aralık kaydı vardı).
- `2>$null` hataları gizler; test sırasında kullanma, yoksa neyin ters gittiğini göremezsin.
- Aynı yanlış parolanın tekrarı her seferinde sayılmayabilir; testte farklı parolalar kullan (ayrıntı: [sorunlar](03-sorunlar.md)).

**Gerçek hayatta:** "DC'de 4740 olayına bakarım, kaynağı bulurum; o cihazda eski parolanın kaldığı yeri ararım: telefondaki mail hesabı, kayıtlı ağ sürücüleri, Kimlik Bilgisi Yöneticisi, zamanlanmış görevler, servisler."

## Senaryo 3 – Yardım masasına yetki devri

BT grubundaki Ali'yi yönetici yapmadan, yalnızca Kullanicilar OU'sundaki kullanıcıların parolasını sıfırlayıp kilidini açabilecek hale getirmek.

```powershell
# [CANLAB-DC01] GRP-BT'ye Kullanicilar OU'sunda parola sıfırlama ve kilit açma yetkisi
$ou = "OU=Kullanicilar,OU=CANLAB,DC=canlab,DC=local"
dsacls $ou /I:S /G "CANLAB\GRP-BT:CA;Reset Password;user"
dsacls $ou /I:S /G "CANLAB\GRP-BT:WP;pwdLastSet;user"
dsacls $ou /I:S /G "CANLAB\GRP-BT:WP;lockoutTime;user"

# Ali'ye bilinen bir parola ver (test için)
Set-ADAccountPassword ali.yilmaz -Reset -NewPassword (Read-Host "Ali icin parola" -AsSecureString)
Set-ADUser ali.yilmaz -ChangePasswordAtLogon $false
```

Test: PC01'de oturumu kapatmadan, Ali'nin kimliğiyle ayrı bir pencere aç (`Exit-PSSession` sonrası):

```powershell
# [PC01] Ali'nin parolası sorulur, Ali yetkisiyle yeni pencere açılır
runas /user:CANLAB\ali.yilmaz powershell
```

Açılan pencerede (başlıkta "running as CANLAB\ali.yilmaz" yazar):

```powershell
# Ali kim, GRP-BT oturumda görünüyor mu?
whoami
whoami /groups | findstr /i GRP-BT

# Ayşe'nin parolasını LDAP (ADSI) ile sıfırla: hata vermeden dönmeli
$u = ([adsisearcher]"(sAMAccountName=ayse.demir)").FindOne().GetDirectoryEntry()
$u.Invoke("SetPassword", "Yeni2026Parola")

# OU dışındaki hesap: "Access is denied (E_ACCESSDENIED)" vermeli
# Hedef bilerek devre dışı Guest hesabı: yanlış pencerede çalışsa bile zararsız
$g = ([adsisearcher]"(sAMAccountName=Guest)").FindOne().GetDirectoryEntry()
$g.Invoke("SetPassword", "Yeni2026Parola")
```

Doğrulama (Ali penceresini kapat, kendi pencerende):

```powershell
# [CANLAB-DC01] Parolanın gerçekten değiştiğini gör
Get-ADUser ayse.demir -Properties PasswordLastSet | Select-Object Name, PasswordLastSet
```

> Dikkat: Bu test Ayşe'nin parolasını değiştirir; yeni parola `Yeni2026Parola`.
>
> Bu komutlar **yalnızca Ali'nin penceresinde** çalıştırılır (başlıkta "running as CANLAB\ali.yilmaz"). Yönetici penceresinde çalışırsa tam yetkiyle çalışır ve hedef hesabın parolası gerçekten değişir.
>
> `net user ayse.demir ... /domain` ile test etme: yetki devri doğru olsa bile "System error 5 / Access is denied" verir (ayrıntı: [sorunlar](03-sorunlar.md)). PC01'de AD PowerShell modülü (RSAT) olmadığı için LDAP yolu ADSI ile denendi.

**7 Aralık sonucu:** Ayşe'nin parolası Ali ile sıfırlandı, Administrator'da erişim reddedildi. Aynı komut yanlışlıkla yönetici penceresinde de çalıştığı için Administrator parolası değişti; 4724 olayıyla bulundu (bkz. [sorunlar](03-sorunlar.md)). Bu yüzden negatif test Guest hesabına çevrildi.

**Gerçek hayatta:** "Yardım masasına Domain Admin vermem; yetki devriyle yalnızca gerekli OU'da parola sıfırlama ve kilit açma yetkisi veririm (en az yetki ilkesi)."

## Senaryo 4 – İşten ayrılan çalışan

Hesap silinmez: devre dışı bırakılır, gruplardan çıkarılır, açıklama yazılır ve Ayrilanlar OU'suna taşınır.

```powershell
# [CANLAB-DC01]
New-ADOrganizationalUnit -Name "Ayrilanlar" -Path "OU=CANLAB,DC=canlab,DC=local"
Disable-ADAccount emre.kaya
Get-ADPrincipalGroupMembership emre.kaya | Where-Object Name -ne "Domain Users" | ForEach-Object { Remove-ADGroupMember -Identity $_ -Members emre.kaya -Confirm:$false }
Set-ADUser emre.kaya -Description "Ayrildi: 07.12.2026"
Get-ADUser emre.kaya | Move-ADObject -TargetPath "OU=Ayrilanlar,OU=CANLAB,DC=canlab,DC=local"

# Doğrula
Get-ADUser emre.kaya -Properties Description, MemberOf | Select-Object Name, Enabled, Description, DistinguishedName, MemberOf
```

**Gerçek hayatta:** "Ayrılan çalışanın hesabını hemen devre dışı bırakır, yetkilerini kaldırır, mail ve dosyalarını yöneticisine devrederim; hesabı bir süre sonra silerim."

**7 Aralık sonucu:** Önce `Enabled: True`, gruplar Domain Users + GRP-Uretim. Sonra `Enabled: False`, açıklama "Ayrildi: 07.12.2026", konum `OU=Ayrilanlar`, gruplarda yalnızca Domain Users (birincil grup olduğu için çıkarılamaz).

## Senaryo 5 – Kullanıcı tarafı GPO: ekran kilidi

İşlem yapılmayınca ekran kilitlenir. Test için 60 saniye; gerçek ortamda genelde 600 (10 dakika).

```powershell
# [CANLAB-DC01]
New-GPO -Name "KULLANICI-Ekran-Kilidi" | New-GPLink -Target "OU=Kullanicilar,OU=CANLAB,DC=canlab,DC=local"
$k = "HKCU\Software\Policies\Microsoft\Windows\Control Panel\Desktop"
Set-GPRegistryValue -Name "KULLANICI-Ekran-Kilidi" -Key $k -ValueName "ScreenSaveActive" -Type String -Value "1"
Set-GPRegistryValue -Name "KULLANICI-Ekran-Kilidi" -Key $k -ValueName "ScreenSaverIsSecure" -Type String -Value "1"
Set-GPRegistryValue -Name "KULLANICI-Ekran-Kilidi" -Key $k -ValueName "ScreenSaveTimeOut" -Type String -Value "60"
Set-GPRegistryValue -Name "KULLANICI-Ekran-Kilidi" -Key $k -ValueName "SCRNSAVE.EXE" -Type String -Value "scrnsave.scr"
```

Kontrol (DC'de):

```powershell
# [CANLAB-DC01] GPO doğru OU'ya bağlı mı, ayarlar yazılmış mı?
Get-GPInheritance -Target "OU=Kullanicilar,OU=CANLAB,DC=canlab,DC=local" | Select-Object -ExpandProperty GpoLinks | Select-Object DisplayName, Enabled
Get-GPRegistryValue -Name "KULLANICI-Ekran-Kilidi" -Key $k | Select-Object ValueName, Value
```

Test: PC01'de Ayşe ile oturum aç, Ayşe'nin PowerShell'inde:

```powershell
# [PC01, Ayşe olarak]
gpupdate /force
gpresult /r /scope user     # Applied Group Policy Objects altında KULLANICI-Ekran-Kilidi
Get-ItemProperty "HKCU:\Software\Policies\Microsoft\Windows\Control Panel\Desktop"   # 4 ayar görünmeli
```

Sonra **oturumu kapatıp tekrar aç**, fare imlecini VM penceresinin dışına çıkar ve 1–2 dakika dokunma: ekran kararmalı, bir tuşa basınca parola sorulmalı.

> Ekran koruyucu ayarları oturum açılırken okunur. İlk girişte ilke masaüstü açıldıktan sonra uygulanabildiği için ayar ancak ikinci girişte etkili oldu (ayrıntı: [sorunlar](03-sorunlar.md)).

USB GPO'su bilgisayara (Bilgisayarlar OU), bu GPO kullanıcıya (Kullanicilar OU) uygulanır.

**7 Aralık sonucu:** İlk girişte GPO uygulanmış ve kayıt defterine yazılmış olduğu halde ekran kilitlenmedi; oturum kapatılıp açılınca 1 dakika sonra ekran kilitlendi.

**Gerçek hayatta:** "Kullanıcı ayarlarını GPO ile kullanıcıların OU'suna, bilgisayar ayarlarını bilgisayarların OU'suna bağlarım. 'GPO çalışmıyor' şikâyetinde önce `gpresult` ile uygulanmış mı, sonra kayıt defterinde ayar var mı diye bakarım; bazı kullanıcı ayarları için yeniden oturum açmak gerekir."

## Senaryo 6 – CSV'den toplu kullanıcı açma

Yeni dönemde işe başlayanları bir listeden tek seferde açmak.

```powershell
# [CANLAB-DC01] Örnek CSV oluştur
New-Item -Path C:\Lab -ItemType Directory -Force | Out-Null
@"
Ad,Soyad,Kadi,Bolum
Murat,Aydin,murat.aydin,Uretim
Seda,Yildiz,seda.yildiz,Muhasebe
Kerem,Sahin,kerem.sahin,BT
"@ | Set-Content C:\Lab\yeni-kullanicilar.csv
```

```powershell
# Bu satırı tek başına çalıştır, parolayı istendiğinde elle yaz (en az 10 karakter)
$pw = Read-Host "Gecici parola" -AsSecureString
```

```powershell
Import-Csv C:\Lab\yeni-kullanicilar.csv | ForEach-Object {
    New-ADUser -Name "$($_.Ad) $($_.Soyad)" -GivenName $_.Ad -Surname $_.Soyad -SamAccountName $_.Kadi -UserPrincipalName "$($_.Kadi)@canlab.local" -Department $_.Bolum -Path "OU=$($_.Bolum),OU=Kullanicilar,OU=CANLAB,DC=canlab,DC=local" -AccountPassword $pw -Enabled $true -ChangePasswordAtLogon $true -ScriptPath "departman.bat"
    Add-ADGroupMember -Identity "GRP-$($_.Bolum)" -Members $_.Kadi
}
```

```powershell
# Doğrula: OU, departman, oturum açma scripti ve grup üyelikleri
Get-ADUser -Filter * -SearchBase "OU=Kullanicilar,OU=CANLAB,DC=canlab,DC=local" -Properties Department, ScriptPath | Select-Object Name, Department, ScriptPath, DistinguishedName
"GRP-BT","GRP-Muhasebe","GRP-Uretim" | ForEach-Object { "$_ : " + ((Get-ADGroupMember $_).SamAccountName -join ", ") }
```

`-ScriptPath "departman.bat"` sayesinde yeni kullanıcılar ilk girişte M: sürücüsünü de alır. Kullanıcılar ilk girişte geçici parolayı değiştirmek zorundadır.

**7 Aralık sonucu:** Murat → Uretim, Seda → Muhasebe, Kerem → BT OU'sunda açıldı; üçünde de ScriptPath `departman.bat`. Gruplar: GRP-BT: ali.yilmaz, kerem.sahin · GRP-Muhasebe: ayse.demir, elif.celik, seda.yildiz · GRP-Uretim: murat.aydin (emre.kaya Senaryo 4'te çıkarılmıştı).

**Gerçek hayatta:** "İK'dan gelen listeyi CSV'ye çevirip tek komutla doğru OU, grup ve oturum açma scriptiyle açarım; elle tek tek açmaktan hem hızlı hem hatasız. Geçici parola verir, ilk girişte değiştirmeyi zorunlu tutarım."
