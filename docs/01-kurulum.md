# Kurulum adımları ve komutlar

Lab sekiz aşamada kuruldu. Sunucu tarafındaki her iş Server Core üzerinde, grafik arayüz olmadan PowerShell ile yapıldı.

## 1. Sunucunun ilk ayarları (CANLAB-DC01)

| Komut | Ne yapar |
| --- | --- |
| `Set-WinUserLanguageList tr-TR -Force` | Klavyeyi Türkçe yapar. Oturumu kapatıp açınca geçerli olur. |
| `Set-NetIPInterface -InterfaceAlias "Ethernet" -Dhcp Disabled` | Dahili ağ kartında DHCP'yi kapatır. |
| `New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 10.99.99.10 -PrefixLength 24` | Karta sabit IP verir. Bir DC'nin IP'si sabit olmalı. |
| `Set-TimeZone -Id "Turkey Standard Time"` | Saat dilimini ayarlar. |
| `Test-NetConnection www.microsoft.com -Port 443` | Bir adrese belirli bir porttan ulaşılıyor mu, test eder. |
| `slmgr /ato` · `slmgr /xpr` | Windows'u etkinleştirir · lisansın bitiş tarihini gösterir. |
| `Rename-Computer -NewName "CANLAB-DC01" -Restart` | Bilgisayar adını değiştirir. Sunucu DC olmadan önce yapılmalı. |
| `net user Administrator *` | Yerel hesabın parolasını gizli girişle değiştirir. |
| `Set-ItemProperty HKCU:\Console QuickEdit 0` | Konsola tıklayınca komutun donmasını engeller. |

## 2. Active Directory ve DNS

| Komut | Ne yapar |
| --- | --- |
| `Set-DnsClient -InterfaceAlias "Ethernet 2" -RegisterThisConnectionsAddress $false` | NAT kartının IP'sinin domain DNS'ine kaydolmasını engeller. |
| `Install-WindowsFeature AD-Domain-Services -IncludeManagementTools` | AD DS rolünü ve yönetim araçlarını kurar. |
| `Install-ADDSForest -DomainName "canlab.local" -DomainNetbiosName "CANLAB" -InstallDns` | Yeni bir orman ve domain oluşturur, DNS'i kurar. DSRM parolası ister ve sunucuyu yeniden başlatır. |
| `Get-ADDomain` | Domain adı, NetBIOS adı ve işlev düzeyini gösterir. |
| `Get-Service adws, kdc, netlogon, dns` | AD için gereken dört servisin durumunu gösterir. |
| `Resolve-DnsName canlab.local` | Domain adının hangi IP'ye çözüldüğünü gösterir. |

## 3. DHCP

| Komut | Ne yapar |
| --- | --- |
| `Install-WindowsFeature DHCP -IncludeManagementTools` | DHCP rolünü kurar. |
| `Add-DhcpServerSecurityGroup` ve `Restart-Service dhcpserver` | DHCP yönetici gruplarını oluşturur ve servisi yeniden başlatır. |
| `Add-DhcpServerInDC -DnsName "CANLAB-DC01.canlab.local" -IPAddress 10.99.99.10` | DHCP sunucusunu AD'de yetkilendirir. Yetkisiz bir DHCP sunucusu domain'de adres dağıtmaz. |
| `Add-DhcpServerv4Scope -Name "CANLAB-LAN" -StartRange 10.99.99.100 -EndRange 10.99.99.200 -SubnetMask 255.255.255.0 -State Active` | Dağıtılacak adres aralığını (kapsamı) oluşturur. |
| `Set-DhcpServerv4OptionValue -ScopeId 10.99.99.0 -DnsServer 10.99.99.10 -DnsDomain "canlab.local"` | İstemcilere DNS sunucusu (seçenek 6) ve domain adı (seçenek 15) bilgisini verir. |
| `Get-DhcpServerv4Scope` · `Get-DhcpServerv4Binding` · `Get-DhcpServerv4OptionValue -ScopeId 10.99.99.0` | Kapsamı, hangi karta bağlı olduğunu ve seçenekleri kontrol eder. |

## 4. İstemci (CANLAB-PC01)

| Komut | Ne yapar |
| --- | --- |
| `ipconfig /renew` · `ipconfig` | DHCP'den yeni adres ister · IP ayarlarını gösterir. |
| `nslookup canlab.local` | İstemcinin DNS üzerinden DC'yi bulup bulamadığını test eder. |
| `Add-Computer -DomainName canlab.local -NewName CANLAB-PC01 -Restart` | Bilgisayarın adını değiştirir ve domain'e katar. Grafik yol: `sysdm.cpl` → Change. |
| `whoami` | Hangi hesapla oturum açıldığını gösterir. |

## 5. Uzaktan yönetim, OU'lar ve kullanıcılar

Bu adımlar Windows 11 istemciden, sunucuya uzaktan bağlanarak yapıldı. Hazır script: [`scripts/01-ou-kullanici.ps1`](../scripts/01-ou-kullanici.ps1).

| Komut | Ne yapar |
| --- | --- |
| `Enter-PSSession CANLAB-DC01` · `Exit-PSSession` | Sunucuya uzaktan PowerShell (WinRM) ile bağlanır · oturumdan çıkar. |
| `New-ADOrganizationalUnit -Name "BT" -Path "OU=Kullanicilar,OU=CANLAB,DC=canlab,DC=local"` | OU oluşturur. |
| `redircmp "OU=Bilgisayarlar,OU=CANLAB,DC=canlab,DC=local"` | Domain'e yeni katılan bilgisayarların varsayılan yerini değiştirir. |
| `Get-ADComputer CANLAB-PC01 \| Move-ADObject -TargetPath "OU=Bilgisayarlar,..."` | Mevcut bir nesneyi başka bir OU'ya taşır. |
| `$pw = Read-Host "Parola" -AsSecureString` | Parolayı ekranda göstermeden alır. |
| `New-ADUser ... -AccountPassword $pw -Enabled $true -ChangePasswordAtLogon $true` | Kullanıcı oluşturur. Kullanıcı ilk girişte parolasını değiştirmek zorunda kalır. |
| `New-ADGroup -Name "GRP-Muhasebe" -GroupScope Global -GroupCategory Security` | Güvenlik grubu oluşturur. |
| `Add-ADGroupMember -Identity "GRP-Muhasebe" -Members ayse.demir` | Kullanıcıyı gruba ekler. |

## 6. Parola politikası, hesap kilitleme ve ilk GPO

1 Aralık'ta yapıldı. Ayşe'nin hesabı bilerek 5 kez yanlış parolayla kilitlendi, sonra yardım masası gibi açılıp parolası sıfırlandı.

| Komut | Ne yapar |
| --- | --- |
| `Set-ADDefaultDomainPasswordPolicy -Identity canlab.local -MinPasswordLength 10 -MaxPasswordAge 90.00:00:00 -LockoutThreshold 5 -LockoutDuration 00:15:00 -LockoutObservationWindow 00:15:00` | Parola en az 10 karakter, 90 günde bir değişir. 5 yanlış denemede hesap 15 dakika kilitlenir. |
| `Get-ADUser ayse.demir -Properties LockedOut, BadLogonCount, LastBadPasswordAttempt` | Hesap kilitli mi, kaç yanlış deneme yapıldı, sonuncusu ne zaman, bunları gösterir. |
| `Search-ADAccount -LockedOut` | Domain'deki tüm kilitli hesapları listeler. |
| `Unlock-ADAccount ayse.demir` | Hesabın kilidini açar. |
| `Set-ADAccountPassword ayse.demir -Reset -NewPassword (Read-Host "Yeni parola" -AsSecureString)` | Parolayı sıfırlar. Yeni parola, politikaya uymak zorunda. |
| `Set-ADUser ayse.demir -ChangePasswordAtLogon $true` | Kullanıcı ilk girişte parolasını değiştirmek zorunda kalır, böylece yardım masası parolayı bilmez. |
| `New-GPO -Name "PC-USB-Depolama-Engelle"` | Boş bir GPO oluşturur. |
| `New-GPLink -Name "PC-USB-Depolama-Engelle" -Target "OU=Bilgisayarlar,OU=CANLAB,DC=canlab,DC=local"` | GPO'yu OU'ya bağlar. GPO yalnızca bağlandığı OU'daki nesnelere uygulanır. |
| `Set-GPRegistryValue -Name "PC-USB-Depolama-Engelle" -Key "HKLM\Software\Policies\Microsoft\Windows\RemovableStorageDevices" -ValueName "Deny_All" -Type DWord -Value 1` | "Tüm çıkarılabilir depolama sınıfları: Tüm erişimi reddet" ayarını GPO'ya yazar. |
| `gpupdate /force` · `gpresult /r /scope computer` | İstemcide politikayı hemen uygular · hangi GPO'ların uygulandığını gösterir. |

## 7. Departman klasörleri ve izinler

2 Aralık'ta yapıldı. Ayşe ile yapılan testte yalnızca Muhasebe klasörü göründü ve yazılabildi; Uretim klasörüne doğrudan gidince erişim engellendi. Yönetici işleri Ayşe'nin oturumundan, `-Credential` ile ayrı bir yönetici kimliğiyle yapıldı.

| Komut | Ne yapar |
| --- | --- |
| `New-Item -Path C:\Paylasim\Muhasebe -ItemType Directory` | Klasör oluşturur (Muhasebe, Uretim, BT). |
| `New-SmbShare -Name "Departmanlar" -Path "C:\Paylasim" -FullAccess "CANLAB\Domain Admins" -ChangeAccess "CANLAB\Domain Users"` | Tek bir ağ paylaşımı açar. Paylaşım izni geniş tutulur, asıl kısıtlama NTFS'te yapılır. |
| `Set-SmbShare -Name "Departmanlar" -FolderEnumerationMode AccessBased` | Erişim tabanlı numaralandırma: kullanıcı yetkisi olmayan klasörleri listede hiç görmez. |
| `icacls C:\Paylasim\Muhasebe /inheritance:r` | Üst klasörden gelen izinleri kaldırır. |
| `icacls C:\Paylasim\Muhasebe /grant "CANLAB\GRP-Muhasebe:(OI)(CI)M"` | Departman grubuna klasör ve altındaki her şey için Değiştirme yetkisi verir. (OI)(CI) izni dosyalara ve alt klasörlere taşır. |
| `Enter-PSSession CANLAB-DC01 -Credential CANLAB\Administrator` | Normal kullanıcı oturumundan, ayrı bir yönetici kimliğiyle sunucuya bağlanır. |

Paylaşım ve NTFS izinleri birlikte çalışır; ikisinden daha kısıtlayıcı olan geçerli olur. İzin kullanıcıya değil gruba verildiği için, departman değiştiren bir kullanıcıda yalnızca grup üyeliği değişir.

## 8. Ters DNS ve ağ sürücüsü eşleme

4 Aralık'ta yapıldı. `nslookup` artık sunucuyu adıyla gösteriyor; Ayşe giriş yapınca M: sürücüsü geliyor ve içinde yalnızca Muhasebe klasörü görünüyor.

| Komut | Ne yapar |
| --- | --- |
| `Add-DnsServerPrimaryZone -NetworkId "10.99.99.0/24" -ReplicationScope Forest` | Ters DNS bölgesi oluşturur: IP'den isme çözümleme (PTR kayıtları). |
| `Add-DnsServerResourceRecordPtr -ZoneName "99.99.10.in-addr.arpa" -Name "10" -PtrDomainName "CANLAB-DC01.canlab.local"` | 10.99.99.10 için PTR kaydı ekler. |
| `ipconfig /registerdns` | İstemcinin kendi DNS kayıtlarını yeniden kaydettirir. |
| `Set-Content -Path "C:\Windows\SYSVOL\sysvol\canlab.local\scripts\departman.bat" -Value "net use M: \\CANLAB-DC01\Departmanlar /persistent:no"` | Oturum açma scriptini NETLOGON klasörüne yazar. |
| `Get-ADUser -Filter * -SearchBase "OU=Kullanicilar,..." \| Set-ADUser -ScriptPath "departman.bat"` | Scripti OU'daki tüm kullanıcılara atar. |
| `net user ayse.demir /domain` | RSAT olmadan bir kullanıcının bilgilerini (oturum açma scripti dahil) gösterir. |

Ders: Script, kullanıcı oturum açarken çalışır. Ayşe script atanmadan önce oturum açmıştı, bu yüzden sürücü oturum kapatıp açınca geldi. Günümüzde aynı iş genelde GPO'nun Drive Maps özelliğiyle (Group Policy Preferences) yapılır.
