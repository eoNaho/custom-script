Write-Host '[INFO] Searching for main Adobe programs installed...'

$regPaths = @(
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
)

$mainExecutables = @(
    'Photoshop.exe',
    'Illustrator.exe',
    'AfterFX.exe',
    'Adobe Premiere Pro.exe',
    'PremierePro.exe',
    'MediaEncoder.exe',
    'Acrobat.exe',
    'AcrobatUpdater.exe',
    'InDesign.exe',
    'Animate.exe',
    'Audition.exe',
    'Bridge.exe',
    'LightroomClassic.exe',
    'Lightroom.exe',
    'Dreamweaver.exe',
    'CharacterAnimator.exe',
    'Dimension.exe',
    'Fresco.exe',
    'XD.exe',
    'Prelude.exe',
    'SpeedGrade.exe',
    'AdobeExtensionManager.exe'
)

$executablesFound = @()

foreach ($reg in $regPaths) {
    $programs = Get-ItemProperty $reg -ErrorAction SilentlyContinue |
                Where-Object { $_.DisplayName -like '*Adobe*' -and $_.InstallLocation }

    foreach ($p in $programs) {
        if ($p.InstallLocation -and (Test-Path $p.InstallLocation)) {
            foreach ($exeName in $mainExecutables) {
                $exe = Get-ChildItem -Path $p.InstallLocation -Filter $exeName -Recurse -File -ErrorAction SilentlyContinue |
                       Select-Object -First 1
                if ($exe) {
                    $executablesFound += $exe.FullName
                }
            }
        }
    }
}


$uniqueExecutables = $executablesFound | Sort-Object -Unique

if ($uniqueExecutables.Count -eq 0) {
    Write-Host '[WARNING] No main Adobe executable found.'
    exit
}

Write-Host "[OK] Found $($uniqueExecutables.Count) unique Adobe executables."
Write-Host '[INFO] Creating firewall rules...'

$logPath = "$env:UserProfile\Desktop\Adobe_Firewall_Blocked.txt"

$uniqueExecutables | Out-File -FilePath $logPath -Encoding UTF8

foreach ($exe in $uniqueExecutables) {
    $exeName = [System.IO.Path]::GetFileNameWithoutExtension($exe)

    $ruleNameOut = "Adobe_Block_Internet_OUT_$exeName"
    $ruleNameIn  = "Adobe_Block_Internet_IN_$exeName"

    Get-NetFirewallRule -DisplayName $ruleNameOut -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    Get-NetFirewallRule -DisplayName $ruleNameIn -ErrorAction SilentlyContinue | Remove-NetFirewallRule

    New-NetFirewallRule -DisplayName $ruleNameOut -Direction Outbound -Program $exe -Action Block -Profile Any

    New-NetFirewallRule -DisplayName $ruleNameIn -Direction Inbound -Program $exe -Action Block -Profile Any

    Write-Host "[-] Bloqueado: $exe (IN/OUT)"
}

Write-Host "`n[INFO] List of blocked programs saved in: $logPath"