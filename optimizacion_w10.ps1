# ===============================================
# OPTIMIZADOR Y LIMPIEZA PARA WINDOWS 10
# Autor: Tigerskin96 (David Díaz)
# ===============================================

# Verifica permisos de administrador
If (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltinRole] "Administrator")) {
    Write-Host "❌ Debes ejecutar este script como administrador." -ForegroundColor Red
    Exit
}

Write-Host "🧹 Iniciando limpieza y optimización del sistema..." -ForegroundColor Cyan

# -----------------------------
# Limpieza de archivos temporales y caché
# -----------------------------
Write-Host "Eliminando archivos temporales..." -ForegroundColor Yellow
Remove-Item -Path "$env:TEMP\*" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -Path "C:\Windows\Temp\*" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -Path "C:\Windows\Prefetch\*" -Recurse -Force -ErrorAction SilentlyContinue

# Limpieza del caché de actualizaciones
Write-Host "Limpiando caché de Windows Update..." -ForegroundColor Yellow
net stop wuauserv
Remove-Item -Path "C:\Windows\SoftwareDistribution\Download\*" -Recurse -Force -ErrorAction SilentlyContinue
net start wuauserv

# -----------------------------
# Limpieza de registros del sistema
# -----------------------------
Write-Host "Limpiando registros de eventos..." -ForegroundColor Yellow
wevtutil el | ForEach-Object { wevtutil cl $_ } 2>$null

# -----------------------------
# Liberar espacio en disco
# -----------------------------
Write-Host "Liberando espacio en disco..." -ForegroundColor Yellow
Start-Process cleanmgr -ArgumentList "/sagerun:1" -Wait

# -----------------------------
# Desactivar servicios innecesarios
# -----------------------------
Write-Host "Desactivando servicios innecesarios..." -ForegroundColor Yellow

$servicios = @(
    "DiagTrack", # Telemetría
    "dmwappushservice", # Telemetría
    "SysMain", # Superfetch (en SSD no es necesario)
    "Fax", "RetailDemo", "RemoteRegistry", "WerSvc" # Servicios poco útiles
)

foreach ($srv in $servicios) {
    Get-Service -Name $srv -ErrorAction SilentlyContinue | ForEach-Object {
        Stop-Service $_.Name -Force -ErrorAction SilentlyContinue
        Set-Service $_.Name -StartupType Disabled
        Write-Host "Servicio desactivado: $srv" -ForegroundColor DarkGray
    }
}

# -----------------------------
# Optimizar inicio automático
# -----------------------------
Write-Host "Optimizando programas de inicio..." -ForegroundColor Yellow
Get-CimInstance Win32_StartupCommand | ForEach-Object {
    Write-Host "Deshabilitando: $($_.Name)" -ForegroundColor DarkGray
    Remove-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" -Name $_.Name -ErrorAction SilentlyContinue
}

# -----------------------------
# Optimización del sistema
# -----------------------------
Write-Host "Aplicando configuraciones de rendimiento..." -ForegroundColor Yellow

# Modo máximo rendimiento
powercfg -setactive SCHEME_MIN

# Desactivar animaciones y efectos visuales
Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" -Name "UserPreferencesMask" -Value ([byte[]](0x90,0x12,0x03,0x80,0x10,0x00,0x00,0x00))
Stop-Process -Name explorer -Force
Start-Process explorer

# -----------------------------
# Limpieza del navegador Edge / Chrome (si existen)
# -----------------------------
Write-Host "Limpiando caché de navegadores..." -ForegroundColor Yellow
$paths = @(
    "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache\*",
    "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache\*"
)
foreach ($p in $paths) { Remove-Item $p -Recurse -Force -ErrorAction SilentlyContinue }

# -----------------------------
# Desfragmentación y optimización de disco (si no es SSD)
# -----------------------------
Write-Host "Optimizando disco..." -ForegroundColor Yellow
defrag C: /O /V

# -----------------------------
# Limpieza final
# -----------------------------
Write-Host "🧼 Limpieza completa. Reiniciando explorer.exe..." -ForegroundColor Cyan
Stop-Process -Name explorer -Force
Start-Process explorer

Write-Host "`n Optimización y limpieza finalizada con éxito." -ForegroundColor Green
