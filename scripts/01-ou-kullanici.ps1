# CANLAB - OU, kullanici ve grup olusturma
# Calistirma: powershell -ExecutionPolicy Bypass -File C:\Lab\01-ou-kullanici.ps1
$ErrorActionPreference = "Stop"
Import-Module ActiveDirectory

$dc   = "DC=canlab,DC=local"
$root = "OU=CANLAB,$dc"

Write-Host "1/5 OU yapisi olusturuluyor..." -ForegroundColor Cyan
New-ADOrganizationalUnit -Name "CANLAB" -Path $dc
"Kullanicilar","Bilgisayarlar","Gruplar","Sunucular" | ForEach-Object {
    New-ADOrganizationalUnit -Name $_ -Path $root
}
"BT","Muhasebe","Uretim" | ForEach-Object {
    New-ADOrganizationalUnit -Name $_ -Path "OU=Kullanicilar,$root"
}

Write-Host "2/5 Yeni bilgisayarlar Bilgisayarlar OU'suna yonlendiriliyor..." -ForegroundColor Cyan
redircmp "OU=Bilgisayarlar,$root"

Write-Host "3/5 Test kullanicilari icin parola" -ForegroundColor Cyan
Write-Host "    (Ingilizce harf + buyuk harf + rakam; i/s/g/u/o/c Turkce harf yok)" -ForegroundColor Yellow
$pw = Read-Host "Test kullanici parolasi" -AsSecureString

$users = @(
    @{Ad="Ali";  Soyad="Yilmaz"; Kadi="ali.yilmaz";  Bolum="BT"},
    @{Ad="Ayse"; Soyad="Demir";  Kadi="ayse.demir";  Bolum="Muhasebe"},
    @{Ad="Emre"; Soyad="Kaya";   Kadi="emre.kaya";   Bolum="Uretim"},
    @{Ad="Elif"; Soyad="Celik";  Kadi="elif.celik";  Bolum="Muhasebe"}
)

Write-Host "4/5 Kullanicilar olusturuluyor..." -ForegroundColor Cyan
foreach ($u in $users) {
    New-ADUser -Name "$($u.Ad) $($u.Soyad)" `
        -GivenName $u.Ad -Surname $u.Soyad `
        -SamAccountName $u.Kadi `
        -UserPrincipalName "$($u.Kadi)@canlab.local" `
        -Department $u.Bolum `
        -Path "OU=$($u.Bolum),OU=Kullanicilar,$root" `
        -AccountPassword $pw -Enabled $true -ChangePasswordAtLogon $true
}

Write-Host "5/5 Gruplar olusturuluyor ve uyeler ekleniyor..." -ForegroundColor Cyan
"BT","Muhasebe","Uretim" | ForEach-Object {
    New-ADGroup -Name "GRP-$_" -GroupScope Global -GroupCategory Security -Path "OU=Gruplar,$root"
}
foreach ($u in $users) {
    Add-ADGroupMember -Identity "GRP-$($u.Bolum)" -Members $u.Kadi
}

Write-Host ""
Write-Host "=== KONTROL ===" -ForegroundColor Green
Get-ADOrganizationalUnit -Filter * -SearchBase $root | Format-Table Name, DistinguishedName -AutoSize
Get-ADUser -Filter * -SearchBase $root -Properties Department | Format-Table Name, SamAccountName, Department -AutoSize
"BT","Muhasebe","Uretim" | ForEach-Object {
    $m = (Get-ADGroupMember "GRP-$_" | Select-Object -ExpandProperty Name) -join ", "
    Write-Host ("GRP-{0}: {1}" -f $_, $m)
}
Write-Host "Tamam." -ForegroundColor Green
