# Kopya kâğıdı

Günlük işlerde en çok kullanılan komutlar. Ezberlemek gerekmez; ne işe yaradıklarını bilmek yeterli.

| Alan | Komut | Ne zaman kullanılır |
| --- | --- | --- |
| Ağ | `ipconfig /all` | IP, ağ geçidi, DNS ve DHCP sunucusunu tek seferde görmek için |
| Ağ | `ipconfig /release` · `ipconfig /renew` | DHCP adresini bırakıp yenisini istemek için |
| Ağ | `ipconfig /flushdns` | Eski DNS kayıtları önbellekte kaldığında |
| Ağ | `Test-NetConnection <sunucu> -Port 445` | Bir porta erişilip erişilemediğini test etmek için. Ping'in engellendiği yerlerde de çalışır. |
| DNS | `nslookup <ad>` · `Resolve-DnsName <ad>` | Bir adın hangi IP'ye çözüldüğünü görmek için |
| DNS | `nltest /dsgetdc:canlab.local` | İstemcinin hangi DC'yi bulduğunu görmek için |
| AD | `Get-ADUser ayse.demir -Properties *` | Bir kullanıcının tüm bilgilerini görmek için |
| AD | `net user ayse.demir /domain` | RSAT olmayan bir bilgisayardan kullanıcı bilgisi görmek için |
| AD | `Search-ADAccount -LockedOut` · `Unlock-ADAccount ayse.demir` | Kilitlenen hesapları bulmak ve açmak için |
| AD | `Set-ADAccountPassword ayse.demir -Reset` | Kullanıcının parolasını sıfırlamak için |
| AD | `Get-ADGroupMember GRP-Muhasebe` | Bir grubun üyelerini görmek için |
| AD | `Get-ADComputer -Filter *` | Domain'deki bilgisayarları listelemek için |
| GPO | `gpupdate /force` | Politikayı hemen uygulatmak için |
| GPO | `gpresult /r` · `gpresult /h rapor.html` | Hangi GPO'ların uygulandığını görmek için. Ayrıntılı HTML rapor da alınabilir. |
| Olay günlüğü | `Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4740}` | Hesap kilitlenmelerini ve kaynağını görmek için |
| Sağlık | `dcdiag` | DC'nin genel sağlık testi için |
| Sağlık | `netdom query fsmo` | FSMO rollerinin hangi DC'de olduğunu görmek için |
| Sağlık | `w32tm /query /status` | Saat eşitlemesinin kaynağını ve durumunu görmek için |
| Yardım | `Get-Command *ADUser*` | İçinde belirli bir kelime geçen komutları bulmak için |
| Yardım | `Get-Help New-ADUser -Examples` | Bir komutun hazır kullanım örneklerini görmek için |
| Yardım | `-WhatIf` | Komutu çalıştırmadan, ne yapacağını görmek için. Örnek: `Remove-ADUser x -WhatIf` |
| Yardım | Tab tuşu · Yukarı ok | Komut ve parametre adlarını tamamlamak · önceki komutu geri getirmek için |
