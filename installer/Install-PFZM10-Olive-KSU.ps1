[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ModuleFileName = 'PFZM10-Olive-LivePhoto-v0.3.1-KSU.zip'
$ModulePath = Join-Path $ScriptDir $ModuleFileName
$ExpectedModuleSha256 = '210c306edf9d46deb1a9698bcad3188403ffdfe861f7d3ab1c90f1c13aefde3d'
$RequiredPhrase = -join ([char[]](0x6211,0x65E0,0x89C6,0x98CE,0x9669,0x5237,0x5165,0x672C,0x6A21,0x5757))
$ExpectedModel = 'PFZM10'
$ExpectedDisplay = 'PFZM10_16.0.0.202(CN01)'
$ExpectedCameraSha = '0261b6a8a5adc5c2958869525f505f6faed97f80e9bc24ecd50bee6cbc40dc9f'
$AllowedConfigSha = @(
    'b83584ada10b15007648b4965733197ca51c1f74311b66124b956c383b243cb0',
    '4ae06cfe15baf38ee9b86000a171a79f8ccfc39ccc291e5fbda6f82b0c3d4aa0',
    'e46999e5cec713018b234ba9ce6da0c1f3b3d8c0350bb8b5596740c25c0a0a4d'
)
$AllowedFeatureSha = @(
    'b2282aef77902fb5e320a47a44a848c5708b3e5da75928a61f04d6b9b3656b6d',
    '64494a7806ee74a2a3b4e57239b0291c9cc470a311f0841a653f8e4f2e795a2b'
)

function Write-Step {
    param([string]$Message)
    Write-Host "`n==> $Message" -ForegroundColor Cyan
}

function Stop-Installer {
    param([string]$Message)
    throw $Message
}

function Find-AndroidTool {
    param([Parameter(Mandatory)][string]$Name)

    $exe = "$Name.exe"
    $candidates = @(
        (Join-Path $ScriptDir $exe),
        (Join-Path $ScriptDir "platform-tools\$exe"),
        (Join-Path $env:LOCALAPPDATA "Android\Sdk\platform-tools\$exe"),
        (Join-Path ${env:ProgramFiles} "Android\platform-tools\$exe"),
        (Join-Path ${env:SystemDrive} "Android\platform-tools\$exe")
    )

    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf)) {
            return (Resolve-Path -LiteralPath $candidate).Path
        }
    }

    $command = Get-Command $Name -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
    return $null
}

function Invoke-Native {
    param(
        [Parameter(Mandatory)][string]$FilePath,
        [Parameter(Mandatory)][string[]]$Arguments,
        [switch]$AllowFailure
    )

    $lines = & $FilePath @Arguments 2>&1
    $exitCode = $LASTEXITCODE
    $text = ($lines | ForEach-Object { [string]$_ }) -join "`n"
    if (-not $AllowFailure -and $exitCode -ne 0) {
        Stop-Installer "Command failed ($exitCode): $FilePath $($Arguments -join ' ')`n$text"
    }
    [pscustomobject]@{ ExitCode = $exitCode; Output = $text }
}

function Get-AdbDevices {
    param([Parameter(Mandatory)][string]$AdbPath)
    $result = Invoke-Native -FilePath $AdbPath -Arguments @('devices', '-l')
    @($result.Output -split "`r?`n" | Where-Object { $_ -match '^\S+\s+\S+' })
}

function Wait-ForSingleAdbDevice {
    param(
        [Parameter(Mandatory)][string]$AdbPath,
        [int]$TimeoutSeconds = 180
    )

    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    do {
        $lines = Get-AdbDevices -AdbPath $AdbPath
        $ready = @($lines | Where-Object { $_ -match '^\S+\s+device(?:\s|$)' })
        $unauthorized = @($lines | Where-Object { $_ -match '^\S+\s+unauthorized(?:\s|$)' })
        if ($unauthorized.Count -gt 0) {
            Stop-Installer 'ADB authorization is pending. Unlock the phone, accept the RSA prompt, then run again.'
        }
        if ($ready.Count -eq 1) {
            return (($ready[0] -split '\s+')[0])
        }
        if ($ready.Count -gt 1) {
            Stop-Installer 'More than one ADB device is connected. Leave only the target PFZM10 connected.'
        }
        Start-Sleep -Seconds 2
    } while ((Get-Date) -lt $deadline)

    Stop-Installer 'Timed out waiting for exactly one authorized ADB device.'
}

function Invoke-Adb {
    param([Parameter(Mandatory)][string[]]$Arguments, [switch]$AllowFailure)
    $allArgs = @('-s', $script:Serial) + $Arguments
    Invoke-Native -FilePath $script:AdbPath -Arguments $allArgs -AllowFailure:$AllowFailure
}

function Invoke-AdbShell {
    param([Parameter(Mandatory)][string]$Command, [switch]$AllowFailure)
    Invoke-Adb -Arguments @('shell', $Command) -AllowFailure:$AllowFailure
}

function Get-Prop {
    param([Parameter(Mandatory)][string]$Name)
    (Invoke-AdbShell -Command "getprop $Name").Output.Trim()
}

function Get-RootSha256 {
    param([Parameter(Mandatory)][string]$Path)
    $result = Invoke-AdbShell -Command "su -c 'sha256sum $Path'"
    (($result.Output.Trim() -split '\s+')[0]).ToLowerInvariant()
}

try {
    Write-Host 'PFZM10 OLive KernelSU guarded installer' -ForegroundColor Green
    Write-Host 'This installs a systemless module. It does not flash any partition.'

    if (-not (Test-Path -LiteralPath $ModulePath -PathType Leaf)) {
        Stop-Installer "Missing module ZIP beside this installer: $ModuleFileName"
    }

    $actualModuleSha = (Get-FileHash -LiteralPath $ModulePath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($ExpectedModuleSha256 -notmatch '^[a-f0-9]{64}$' -or $actualModuleSha -ne $ExpectedModuleSha256) {
        Stop-Installer "Module ZIP SHA-256 mismatch.`nExpected: $ExpectedModuleSha256`nActual:   $actualModuleSha"
    }

    $script:AdbPath = Find-AndroidTool -Name 'adb'
    if (-not $script:AdbPath) {
        Stop-Installer 'adb.exe was not found. Install Android platform-tools or place platform-tools beside this installer.'
    }
    $fastbootPath = Find-AndroidTool -Name 'fastboot'

    Write-Step '1/5 Detecting device and transport mode'
    $deviceLines = Get-AdbDevices -AdbPath $script:AdbPath
    $adbTargetLines = @($deviceLines | Where-Object { $_ -match '^\S+\s+(?:device|unauthorized|offline|recovery|sideload|rescue)(?:\s|$)' })
    $readyLines = @($deviceLines | Where-Object { $_ -match '^\S+\s+device(?:\s|$)' })
    $unauthorizedLines = @($deviceLines | Where-Object { $_ -match '^\S+\s+unauthorized(?:\s|$)' })
    $offlineLines = @($deviceLines | Where-Object { $_ -match '^\S+\s+offline(?:\s|$)' })
    $recoveryLines = @($deviceLines | Where-Object { $_ -match '^\S+\s+(?:recovery|sideload|rescue)(?:\s|$)' })
    $fastbootLines = @()
    if ($fastbootPath) {
        $fastbootProbe = Invoke-Native -FilePath $fastbootPath -Arguments @('devices') -AllowFailure
        if ($fastbootProbe.ExitCode -eq 0) {
            $fastbootLines = @($fastbootProbe.Output -split "`r?`n" | Where-Object { $_ -match '^\S+\s+fastboot$' })
        }
    }

    if ($unauthorizedLines.Count -gt 0) {
        Stop-Installer 'ADB device is unauthorized. Unlock the phone and accept the RSA prompt.'
    }
    if ($offlineLines.Count -gt 0) {
        Stop-Installer 'ADB device is offline. Reconnect USB, unlock the phone, then run again.'
    }
    if (($adbTargetLines.Count + $fastbootLines.Count) -gt 1) {
        Stop-Installer 'More than one Android device is connected. Leave only the target PFZM10 connected.'
    }

    if ($readyLines.Count -eq 0) {
        if ($recoveryLines.Count -eq 1) {
            $script:Serial = (($recoveryLines[0] -split '\s+')[0])
            Write-Step '2/5 Returning the phone from Recovery/sideload to Android mode'
            Invoke-Native -FilePath $script:AdbPath -Arguments @('-s', $script:Serial, 'reboot') | Out-Null
            $script:Serial = Wait-ForSingleAdbDevice -AdbPath $script:AdbPath
        }
        elseif (-not $fastbootPath) {
            Stop-Installer 'No ADB device was found, and fastboot.exe is unavailable for mode recovery.'
        }
        elseif ($fastbootLines.Count -ne 1) {
            Stop-Installer 'Expected exactly one PFZM10 in ADB or fastboot mode, but none was found.'
        }
        else {
            Write-Step '2/5 Returning the phone from fastboot/fastbootd to Android mode'
            Invoke-Native -FilePath $fastbootPath -Arguments @('reboot') | Out-Null
            $script:Serial = Wait-ForSingleAdbDevice -AdbPath $script:AdbPath
        }
    }
    else {
        Write-Step '2/5 Device is already in the required Android + ADB mode'
        $script:Serial = (($readyLines[0] -split '\s+')[0])
    }

    Invoke-Adb -Arguments @('wait-for-device') | Out-Null
    $bootDeadline = (Get-Date).AddSeconds(180)
    do {
        $bootCompleted = Get-Prop -Name 'sys.boot_completed'
        if ($bootCompleted -eq '1') { break }
        Start-Sleep -Seconds 2
    } while ((Get-Date) -lt $bootDeadline)
    if ($bootCompleted -ne '1') { Stop-Installer 'Android did not finish booting within 180 seconds.' }

    Write-Step '3/5 Checking device, firmware, KernelSU and camera payload conditions'
    $model = Get-Prop -Name 'ro.product.model'
    $display = Get-Prop -Name 'ro.build.display.id'
    $arch = Get-Prop -Name 'ro.product.cpu.abi'
    $slot = Get-Prop -Name 'ro.boot.slot_suffix'
    $verifiedBoot = Get-Prop -Name 'ro.boot.verifiedbootstate'
    $flashLocked = Get-Prop -Name 'ro.boot.flash.locked'

    Write-Host "Serial:        $script:Serial"
    Write-Host "Model:         $model"
    Write-Host "Firmware:      $display"
    Write-Host "ABI:           $arch"
    Write-Host "Active slot:   $slot"
    Write-Host "Verified boot: $verifiedBoot"
    Write-Host "Flash locked:  $flashLocked"

    if ($model -ne $ExpectedModel) { Stop-Installer "Wrong device model: $model" }
    if ($display -ne $ExpectedDisplay) { Stop-Installer "Wrong firmware: $display" }
    if ($arch -notmatch '^arm64') { Stop-Installer "Wrong CPU ABI: $arch" }

    $rootResult = Invoke-AdbShell -Command "su -c 'id'"
    if ($rootResult.Output -notmatch 'uid=0\(root\)') {
        Stop-Installer "Root shell verification failed: $($rootResult.Output)"
    }

    $ksudLookup = Invoke-AdbShell -Command "su -c 'if [ -x /data/adb/ksu/bin/ksud ]; then echo /data/adb/ksu/bin/ksud; elif [ -x /data/adb/ksud ]; then echo /data/adb/ksud; elif command -v ksud >/dev/null 2>&1; then command -v ksud; else exit 127; fi'" -AllowFailure
    $ksudLine = $ksudLookup.Output -split "`r?`n" | Where-Object { $_ -match '^/' } | Select-Object -Last 1
    $ksudPath = if ($ksudLine) { $ksudLine.Trim() } else { '' }
    if (-not $ksudPath) { Stop-Installer 'KernelSU ksud was not found. This installer refuses Magisk-only devices.' }

    $ksuVersion = Invoke-AdbShell -Command "su -c '$ksudPath --version'" -AllowFailure
    if ($ksuVersion.ExitCode -ne 0) { Stop-Installer "KernelSU userspace check failed: $($ksuVersion.Output)" }
    Write-Host "KernelSU:      $($ksuVersion.Output.Trim())"

    $cameraSha = Get-RootSha256 -Path '/product/app/OplusCamera/OplusCamera.apk'
    $configSha = Get-RootSha256 -Path '/odm/etc/camera/config/oplus_camera_config'
    $featureSha = Get-RootSha256 -Path '/odm/etc/camera/config/camera_unit_feature_config.protobuf'
    if ($cameraSha -ne $ExpectedCameraSha) { Stop-Installer "Camera APK SHA-256 mismatch: $cameraSha" }
    if ($AllowedConfigSha -notcontains $configSha) { Stop-Installer "Camera config SHA-256 mismatch: $configSha" }
    if ($AllowedFeatureSha -notcontains $featureSha) { Stop-Installer "Feature config SHA-256 mismatch: $featureSha" }

    $runtimeCheck = Invoke-AdbShell -Command "su -c 'test -f /product/lib64/liblivephoto.frc.jni.so && pm list features | grep -q ^feature:oplus.software.gallery.olive$'" -AllowFailure
    if ($runtimeCheck.ExitCode -ne 0) { Stop-Installer 'Required OLive runtime library or gallery feature is missing.' }

    Write-Host "Camera SHA:    $cameraSha"
    Write-Host "Config SHA:    $configSha"
    Write-Host "Feature SHA:   $featureSha"
    Write-Host 'All guarded installation conditions passed.' -ForegroundColor Green

    Write-Step '4/5 Waiting for the exact destructive-action confirmation phrase'
    Write-Host "Type exactly: $RequiredPhrase" -ForegroundColor Yellow
    $typedPhrase = Read-Host
    if ($typedPhrase -cne $RequiredPhrase) {
        Stop-Installer 'Confirmation phrase mismatch. Nothing was installed and the phone will not reboot.'
    }

    $remoteZip = '/data/local/tmp/pfzm10_olive_livephoto_v031_ksu.zip'
    Write-Host 'Confirmation accepted. Uploading the verified module...'
    Invoke-Adb -Arguments @('push', $ModulePath, $remoteZip) | Out-Null
    $remoteShaResult = Invoke-AdbShell -Command "sha256sum $remoteZip"
    $remoteSha = (($remoteShaResult.Output.Trim() -split '\s+')[0]).ToLowerInvariant()
    if ($remoteSha -ne $ExpectedModuleSha256) {
        Invoke-AdbShell -Command "rm -f $remoteZip" -AllowFailure | Out-Null
        Stop-Installer "On-device ZIP SHA-256 mismatch: $remoteSha"
    }

    $installResult = Invoke-AdbShell -Command "su -c '$ksudPath module install $remoteZip'" -AllowFailure
    Write-Host $installResult.Output
    if ($installResult.ExitCode -ne 0) {
        Invoke-AdbShell -Command "rm -f $remoteZip" -AllowFailure | Out-Null
        Stop-Installer "KernelSU module installation failed with exit code $($installResult.ExitCode)."
    }

    $verifyInstall = Invoke-AdbShell -Command "su -c 'test -f /data/adb/modules_update/pfzm10_olive_livephoto/module.prop || test -f /data/adb/modules/pfzm10_olive_livephoto/module.prop'" -AllowFailure
    Invoke-AdbShell -Command "rm -f $remoteZip" -AllowFailure | Out-Null
    if ($verifyInstall.ExitCode -ne 0) {
        Stop-Installer 'KernelSU returned success, but the staged module directory was not found. Reboot was cancelled.'
    }

    Write-Step '5/5 Module staged successfully; rebooting the phone'
    Invoke-Adb -Arguments @('reboot') | Out-Null
    Write-Host 'Done. The phone is rebooting. Open KernelSU after boot and use the module Action button to verify both active hashes.' -ForegroundColor Green
}
catch {
    Write-Host "`nINSTALLER STOPPED: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
