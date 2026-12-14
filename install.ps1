& {
    $ErrorActionPreference = "Stop"

    # 1. Verificar permisos de administrador
    $admin = [Security.Principal.WindowsPrincipal]::new(
        [Security.Principal.WindowsIdentity]::GetCurrent()
    )

    if (-not $admin.IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator
    )) {
        throw "Ejecuta PowerShell como administrador."
    }

    # 2. Identificar sistema operativo
    Write-Host "`n=== SISTEMA OPERATIVO ===" -ForegroundColor Cyan

    Get-CimInstance Win32_OperatingSystem |
        Select-Object Caption, Version, BuildNumber |
        Format-Table -AutoSize

    # 3. Configuracion de Quad9 Secure + ECS
    $servers = @(
        "9.9.9.11",
        "149.112.112.11",
        "2620:fe::11",
        "2620:fe::fe:11"
    )

    $template = "https://dns11.quad9.net/dns-query"

    # 4. Detectar adaptadores fisicos activos
    Write-Host "`n=== ADAPTADORES ACTIVOS ===" -ForegroundColor Cyan

    $physical = @(Get-NetAdapter -Physical |
        Where-Object { $_.Status -eq "Up" })

    $adapters = @(Get-NetIPConfiguration |
        Where-Object {
            $_.InterfaceIndex -in $physical.InterfaceIndex -and
            ($_.IPv4DefaultGateway -or $_.IPv6DefaultGateway)
        })

    if (-not $adapters) {
        throw "No se encontraron adaptadores fisicos con puerta de enlace."
    }

    $adapters |
        Select-Object InterfaceAlias, InterfaceIndex |
        Format-Table -AutoSize

    # 5. Revisar DNS anteriores
    Write-Host "`n=== DNS ANTERIORES ===" -ForegroundColor Cyan

    foreach ($adapter in $adapters) {
        Get-DnsClientServerAddress `
            -InterfaceIndex $adapter.InterfaceIndex |
            Format-Table -AutoSize
    }

    # 6. Verificar compatibilidad con DoH
    if (-not (Get-Command Add-DnsClientDohServerAddress `
        -ErrorAction SilentlyContinue)) {
        throw "Windows no soporta DoH nativo mediante estos comandos. No se han modificado los DNS."
    }

    # 7. Configurar DNS over HTTPS
    Write-Host "`n=== CONFIGURANDO DOH ===" -ForegroundColor Cyan

    foreach ($ip in $servers) {

        $existing = Get-DnsClientDohServerAddress `
            -ServerAddress $ip `
            -ErrorAction SilentlyContinue

        if ($existing) {
            Set-DnsClientDohServerAddress `
                -ServerAddress $ip `
                -DohTemplate $template `
                -AllowFallbackToUdp $false `
                -AutoUpgrade $true
        }
        else {
            Add-DnsClientDohServerAddress `
                -ServerAddress $ip `
                -DohTemplate $template `
                -AllowFallbackToUdp $false `
                -AutoUpgrade $true
        }
    }

    # 8. Aplicar Quad9 a los adaptadores activos
    foreach ($adapter in $adapters) {

        Set-DnsClientServerAddress `
            -InterfaceIndex $adapter.InterfaceIndex `
            -ServerAddresses $servers

        Write-Host "Quad9 aplicado a $($adapter.InterfaceAlias)" `
            -ForegroundColor Green
    }

    # 9. Limpiar cache DNS
    Clear-DnsClientCache

    # 10. Revisar configuracion final
    Write-Host "`n=== DNS CONFIGURADOS ===" -ForegroundColor Cyan

    foreach ($adapter in $adapters) {
        Get-DnsClientServerAddress `
            -InterfaceIndex $adapter.InterfaceIndex |
            Format-Table -AutoSize
    }

    Write-Host "`n=== CIFRADO DOH ===" -ForegroundColor Cyan

    Get-DnsClientDohServerAddress |
        Where-Object { $_.ServerAddress -in $servers } |
        Format-Table -AutoSize

    # 11. Verificar protocolo DNS efectivo
    Write-Host "`n=== VERIFICACION DE QUAD9 ===" -ForegroundColor Cyan

    try {
        $result = Resolve-DnsName `
            -Type TXT `
            -Name "proto.on.quad9.net." `
            -DnsOnly `
            -ErrorAction Stop

        $result | Format-Table -AutoSize

        if ($result.Strings -contains "doh") {
            Write-Host "[OK] Quad9 funcionando mediante HTTPS cifrado." `
                -ForegroundColor Green
        }
        else {
            Write-Host "[AVISO] No se ha confirmado el cifrado DoH." `
                -ForegroundColor Yellow
        }
    }
    catch {
        Write-Host "[ERROR] No se pudo verificar Quad9." `
            -ForegroundColor Red
    }

    # 12. Verificar DNSSEC
    Write-Host "`n=== VERIFICACION DNSSEC ===" -ForegroundColor Cyan

    try {
        Resolve-DnsName "dnssec-failed.org" `
            -DnsOnly `
            -ErrorAction Stop | Out-Null

        Write-Host "[AVISO] El dominio con DNSSEC invalido resolvio." `
            -ForegroundColor Yellow
    }
    catch {
        if ($_.FullyQualifiedErrorId -like "RCODE_SERVER_FAILURE*") {
            Write-Host "[OK] Resultado compatible con validacion DNSSEC." `
                -ForegroundColor Green
        }
        else {
            Write-Host "[AVISO] Prueba DNSSEC no concluyente." `
                -ForegroundColor Yellow
        }
    }

    Write-Host "`n=== CONFIGURACION FINALIZADA ===" `
        -ForegroundColor Cyan
}
