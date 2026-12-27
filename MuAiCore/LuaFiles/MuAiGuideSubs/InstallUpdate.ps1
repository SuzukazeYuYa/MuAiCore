[CmdletBinding(DefaultParameterSetName = 'Install')]
param(
    [Parameter(Mandatory = $true, ParameterSetName = 'Install')]
    [string]$SourceRoot,
    [Parameter(Mandatory = $true)]
    [string]$TargetRoot,
    [Parameter(Mandatory = $true)]
    [string]$WorkRoot,
    [ValidateSet('main', 'String')]
    [string]$UpdateBranch = 'main',
    [switch]$PreserveUpdateChannels,
    [Parameter(Mandatory = $true, ParameterSetName = 'Download')]
    [switch]$Download,
    [Parameter(Mandatory = $true, ParameterSetName = 'Download')]
    [ValidateSet('GitHub','Mirror')]
    [string]$DownloadSource,
    [Parameter(Mandatory = $true, ParameterSetName = 'Cleanup')]
    [switch]$Cleanup
)

$ErrorActionPreference = 'Stop'
# 事务版本独立于发布版本；切换渠道时不退回旧的批量改名安装器。
$installerTransactionVersion = 5
$backupRoot = Join-Path $WorkRoot 'Rollback'
$createdFiles = [System.Collections.Generic.List[string]]::new()
$changedFiles = [System.Collections.Generic.List[object]]::new()
$patchedFiles = @{}
$preservedFiles = @{}
$transactionStarted = $false
$removedFiles = [System.Collections.Generic.List[string]]::new()
$channelsRelative = 'MuAiCore\LuaFiles\MuAiGuideSubs\UpdateChannels.lua'
$installerRelative = 'MuAiCore\LuaFiles\MuAiGuideSubs\InstallUpdate.ps1'
$httpRelative = 'MuAiCore\LuaFiles\MuAiGuideSubs\AsyncHttp.lua'
$workerRelative = 'MuAiCore\LuaFiles\MuAiGuideSubs\HttpRequest.ps1'
$channelFiles = @($channelsRelative, $installerRelative, $httpRelative)

function Test-WithinPath {
    param([string]$Path, [string]$Root)

    return $Path.Equals($Root, [System.StringComparison]::OrdinalIgnoreCase) -or
        $Path.StartsWith($Root + '\', [System.StringComparison]::OrdinalIgnoreCase)
}

function Resolve-PackagePath([string]$Root, [string]$Relative) {
    $name = $Relative.Replace('/', '\')
    $invalidChars = [IO.Path]::GetInvalidFileNameChars()
    foreach ($part in $name.Split('\')) {
        if ($part.Length -eq 0 -or $part.IndexOfAny($invalidChars) -ge 0 -or
            $part -match '[. ]$' -or $part -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)') {
            throw "Invalid package path: $Relative"
        }
    }
    $destination = [IO.Path]::GetFullPath([IO.Path]::Combine($Root, $name))
    if ($destination -eq $Root -or -not (Test-WithinPath $destination $Root)) {
        throw "Package path is outside the destination: $Relative"
    }
    return $destination
}

# 先检查所有条目，再写入全新的解压目录。读取时也核对体积，避免信任虚报的长度。
function Expand-CheckedArchive([string]$Archive, [string]$Destination, [long]$MaximumExpandedBytes = 256MB) {
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    $root = [IO.Path]::GetFullPath($Destination).TrimEnd([char[]]'\/')
    if (Test-Path -LiteralPath $root) { throw 'Archive destination already exists.' }
    $zip = [IO.Compression.ZipFile]::OpenRead($Archive)
    try {
        $paths = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        $plan = [Collections.Generic.List[object]]::new()
        $total = [long]0
        foreach ($entry in $zip.Entries) {
            $directory = $entry.FullName.EndsWith('/') -or $entry.FullName.EndsWith('\')
            $relative = if ($directory) { $entry.FullName.Substring(0, $entry.FullName.Length - 1) } else { $entry.FullName }
            $path = Resolve-PackagePath $root $relative
            if (-not $paths.Add($path)) { throw "Duplicate ZIP path: $relative" }
            if ((($entry.ExternalAttributes -shr 16) -band 0xF000) -eq 0xA000 -or
                ($entry.ExternalAttributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw "Linked ZIP path: $relative"
            }
            $length = $entry.Length
            if ($length -lt 0 -or ($directory -and $length -ne 0)) { throw "Invalid ZIP entry size: $relative" }
            if ($length -gt $MaximumExpandedBytes - $total) { throw 'ZIP expanded size exceeds the limit.' }
            $total += $length
            $plan.Add(@{ Entry = $entry; Path = $path; Directory = $directory })
        }

        [IO.Directory]::CreateDirectory($root) | Out-Null
        $buffer = [byte[]]::new(64KB)
        foreach ($item in $plan) {
            if ($item.Directory) {
                [IO.Directory]::CreateDirectory($item.Path) | Out-Null
                continue
            }
            [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($item.Path)) | Out-Null
            $inputStream = $item.Entry.Open()
            try {
                $outputStream = [IO.File]::Open($item.Path, [IO.FileMode]::CreateNew)
                try {
                    $remaining = $item.Entry.Length
                    while (($read = $inputStream.Read($buffer, 0, $buffer.Length)) -gt 0) {
                        if ($read -gt $remaining) { throw "ZIP entry exceeds its stated size: $($item.Entry.FullName)" }
                        $outputStream.Write($buffer, 0, $read)
                        $remaining -= $read
                    }
                    if ($remaining -ne 0) { throw "ZIP entry is incomplete: $($item.Entry.FullName)" }
                }
                finally { $outputStream.Dispose() }
            }
            finally { $inputStream.Dispose() }
        }
    }
    finally { $zip.Dispose() }
}

function Get-UpdateWorkDirectory {
    $work = (Resolve-Path -LiteralPath $WorkRoot).ProviderPath.TrimEnd('\')
    $target = (Resolve-Path -LiteralPath $TargetRoot).ProviderPath.TrimEnd('\')
    $parent = [IO.Path]::GetDirectoryName($work)
    $token = [IO.Path]::GetFileName($work)
    $name = [regex]::Match($token, '^MuAiCoreUpdater_([0-9]+)_[0-9]+_[0-9]+$')
    if (-not $name.Success -or $target -ne (Join-Path $parent 'LuaMods') -or
        ((Get-Item -LiteralPath $work).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Invalid update work directory.'
    }
    return $work
}

if ($Cleanup) {
    $work = Get-UpdateWorkDirectory
    try {
        foreach ($file in @('downloading','extracting','installing','worker.log','installer.log','installer.err','result','worker.exit','ack')) {
            [IO.File]::Delete((Join-Path $work $file))
        }
        [IO.Directory]::Delete($work, $false)
    } catch {
        [IO.File]::WriteAllText((Join-Path $work 'cleanup-error.txt'), $_.Exception.Message)
        exit 1
    }
    exit 0
}

# 后台完成下载、解压、安装和大目录清理。Lua 只读取进度与最终回执。
function Invoke-DownloadUpdate {
    $work = Get-UpdateWorkDirectory
    $target = (Resolve-Path -LiteralPath $TargetRoot).ProviderPath.TrimEnd('\')
    $parent = [IO.Path]::GetDirectoryName($work)
    $token = [IO.Path]::GetFileName($work)
    $name = [regex]::Match($token, '^MuAiCoreUpdater_([0-9]+)_')
    $pending = Join-Path $parent ('MuAiCoreUpdatePending_' + $name.Groups[1].Value + '.txt')
    $lock = $null
    $result = 'preflight'
    $detail = ''
    try {
        try {
            $lock = [IO.FileStream]::new((Join-Path $parent 'MuAiCoreUpdate.lock'), [IO.FileMode]::OpenOrCreate,
                [IO.FileAccess]::ReadWrite, [IO.FileShare]::None, 4096, [IO.FileOptions]::DeleteOnClose)
        } catch [IO.IOException] {
            if (($_.Exception.GetBaseException().HResult -band 65535) -in @(32,33)) { $result = 'busy' }
            throw
        }
        if ([IO.File]::ReadAllText($pending).Trim() -ne $token) { throw 'Update request was replaced.' }
        [IO.File]::WriteAllText((Join-Path $work 'downloading'), '')
        $zip = Join-Path $work 'repository.zip'
        $url = if ($UpdateBranch -eq 'String' -or $DownloadSource -eq 'GitHub') {
            "https://codeload.github.com/SuzukazeYuYa/MuAiCore/zip/refs/heads/$UpdateBranch"
        } else { 'https://muai-guide-main-1435131442.cos.ap-shanghai.myqcloud.com/MuAiCore-main.zip' }
        & curl.exe --fail --silent --show-error --location --proto '=https' --proto-redir '=https' `
            --connect-timeout 5 --max-time 90 --output $zip $url
        if ($LASTEXITCODE -ne 0) { throw "Download failed ($LASTEXITCODE)." }
        $size = (Get-Item -LiteralPath $zip).Length
        if ($size -lt 1024 -or $size -gt 209715200) { throw "Invalid ZIP size: $size" }
        [IO.File]::WriteAllText((Join-Path $work 'extracting'), '')
        $unpacked = Join-Path $work 'Extracted'
        Expand-CheckedArchive $zip $unpacked
        $package = Join-Path $unpacked ('MuAiCore-' + $UpdateBranch)
        if (-not (Test-Path -LiteralPath (Join-Path $package 'MuAiCore\MuAiCore.lua') -PathType Leaf) -or
            -not (Test-Path -LiteralPath (Join-Path $package 'MuAiCore\module.def') -PathType Leaf) -or
            -not (Test-Path -LiteralPath (Join-Path $package 'TensorReactions') -PathType Container)) {
            throw 'Invalid archive layout.'
        }
        if ([IO.File]::ReadAllText($pending).Trim() -ne $token) { throw 'Update request was replaced.' }
        [IO.File]::WriteAllText((Join-Path $work 'installing'), '')
        $result = 'unknown'
        $receipt = Join-Path $work 'installer.log'
        $errors = Join-Path $work 'installer.err'
        $arguments = @('-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass',
            '-File', ('"' + $PSCommandPath + '"'), '-SourceRoot', ('"' + $package + '"'),
            '-TargetRoot', ('"' + $target + '"'), '-WorkRoot', ('"' + $work + '"'),
            '-PreserveUpdateChannels', '-UpdateBranch', $UpdateBranch)
        $process = Start-Process -FilePath 'powershell.exe' -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru -RedirectStandardOutput $receipt -RedirectStandardError $errors
        $installExit = $process.ExitCode
        $lines = @(Get-Content -LiteralPath $receipt)
        if ($installExit -eq 0 -and $lines -ccontains '__MUAI_UPDATE_INSTALLED__') { $result = 'installed' }
        elseif ($installExit -ne 0 -and $lines -ccontains '__MUAI_ROLLBACK_INCOMPLETE__') { $result = 'incomplete' }
        elseif ($installExit -ne 0 -and $lines -ccontains '__MUAI_ROLLBACK_COMPLETE__') { $result = 'rolledback' }
        elseif ($installExit -ne 0 -and $lines -ccontains '__MUAI_UPDATE_PREFLIGHT_FAILED__') { $result = 'preflight' }
        if ($result -ne 'installed') {
            $reason = (Get-Content -LiteralPath $errors -TotalCount 12) -join ' '
            $detail = "Installer exit $installExit. " + $reason.Substring(0, [Math]::Min($reason.Length, 1500))
        }
    } catch { $detail = $_.Exception.Message }
    finally {
        $retain = $result -in @('unknown','incomplete')
        if (-not $retain) {
            try {
                foreach ($entry in @('repository.zip','Extracted','Patched','Rollback')) {
                    $path = [IO.Path]::GetFullPath((Join-Path $work $entry))
                    if ([IO.Path]::GetDirectoryName($path) -ne $work) { throw 'Invalid cleanup path.' }
                    if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Recurse -Force -ErrorAction Stop }
                }
            } catch { $retain = $true; $detail += ' ' + $_.Exception.Message }
        }
        if ($lock) { $lock.Dispose() }
        $keep = if ($retain) { 'keep' } else { 'clean' }
        [IO.File]::WriteAllText((Join-Path $work 'result.tmp'), "$result`n$keep`n$detail", [Text.UTF8Encoding]::new($false))
        [IO.File]::Move((Join-Path $work 'result.tmp'), (Join-Path $work 'result'))
    }
    return $result
}

if ($Download) {
    if ((Invoke-DownloadUpdate) -eq 'installed') { exit 0 }
    exit 1
}

# 安装和回滚只允许写目标根内的普通文件。已有父目录和文件都要检查。
function Assert-InstallDestination([string]$Destination) {
    if (-not (Test-WithinPath $Destination $TargetRoot) -or $Destination -eq $TargetRoot) {
        throw "Invalid installation target: $Destination"
    }
    $path = $Destination
    while ($true) {
        try { $attributes = [IO.File]::GetAttributes($path) }
        catch [IO.FileNotFoundException] { $attributes = $null }
        catch [IO.DirectoryNotFoundException] { $attributes = $null }
        if ($null -ne $attributes) {
            if ($attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked installation path: $path" }
            $isDirectory = [bool]($attributes -band [IO.FileAttributes]::Directory)
            if ($isDirectory -eq ($path -eq $Destination)) { throw "Unexpected installation path type: $path" }
        }
        if ($path -eq $TargetRoot) { break }
        $path = [IO.Path]::GetDirectoryName($path)
    }
}

function Assert-UnlinkedSource([string]$Path) {
    for ($part = $Path; $part; $part = [IO.Path]::GetDirectoryName($part)) {
        if ([IO.File]::GetAttributes($part) -band [IO.FileAttributes]::ReparsePoint) {
            throw "Linked source path: $part"
        }
    }
}

function Get-InstallSourceFiles([string]$Directory) {
    # 逐层遍历，检查目录后才读取其内容。
    foreach ($item in Get-ChildItem -LiteralPath $Directory) {
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked source path: $($item.FullName)" }
        $relative = Get-RelativePath $SourceRoot $item.FullName
        if ($relative -match '^MuAiCore\\(Configs|Log|Temp)(\\|$)' -or $item.Name -eq '.gitignore') { continue }
        if ($item.PSIsContainer) { Get-InstallSourceFiles $item.FullName }
        else { $item }
    }
}

function Replace-RequiredText {
    param([string]$Content, [string]$Before, [string]$After, [string]$Description)

    $matches = [regex]::Matches($Content, [regex]::Escape($Before)).Count
    if ($matches -ne 1) {
        throw "Unsupported update layout ($Description): expected one anchor, found $matches"
    }
    return $Content.Replace($Before, $After)
}

function Add-ChannelHook {
    param([string]$Content, [string]$Anchor, [string]$Hook, [string]$Marker, [string]$Description)

    $markerCount = [regex]::Matches($Content, [regex]::Escape($Marker)).Count
    if ($markerCount -gt 0) {
        if ($markerCount -ne 1 -or [regex]::Matches($Content, [regex]::Escape($Hook)).Count -ne 1) {
            throw "Incomplete or duplicate update hook: $Description"
        }
        return $Content
    }
    return Replace-RequiredText $Content $Anchor ($Hook + $Anchor) $Description
}

function Prepare-UpdateChannels {
    $incomingChannels = Test-Path -LiteralPath (Join-Path $SourceRoot $channelsRelative) -PathType Leaf
    $keepRunningFiles = $false
    if ($incomingChannels) {
        $incomingInstaller = Join-Path $SourceRoot $installerRelative
        if (-not (Test-Path -LiteralPath $incomingInstaller -PathType Leaf)) {
            throw "Persistent update asset is missing: $installerRelative"
        }
        Assert-UnlinkedSource $incomingInstaller
        $incomingText = [IO.File]::ReadAllText($incomingInstaller)
        $incomingVersion = [regex]::Match($incomingText, '(?m)^\$installerTransactionVersion = ([0-9]+)\s*$')
        $keepRunningFiles = -not $incomingVersion.Success -or [long]$incomingVersion.Groups[1].Value -lt $installerTransactionVersion
    }

    # 有兼容安装器时随包更新。旧事务包改用正在运行的整套渠道文件，避免混用依赖。
    $assetRoot = if ($incomingChannels) { $SourceRoot } else { $TargetRoot }
    $assets = @{}
    foreach ($relative in $channelFiles + $workerRelative) {
        $assets[$relative] = if ($relative -eq $installerRelative -and $keepRunningFiles) { $PSCommandPath }
            elseif ($keepRunningFiles) { Join-Path $PSScriptRoot ([IO.Path]::GetFileName($relative)) }
            else { Join-Path $assetRoot $relative }
    }
    $requiredAssets = @($channelsRelative, $installerRelative)
    foreach ($relative in $requiredAssets) {
        if (-not (Test-Path -LiteralPath $assets[$relative] -PathType Leaf)) {
            throw "Persistent update asset is missing: $relative"
        }
        Assert-UnlinkedSource $assets[$relative]
    }
    $channelsText = [IO.File]::ReadAllText($assets[$channelsRelative])
    if ($channelsText.Contains('AsyncHttp.lua')) {
        if (-not (Test-Path -LiteralPath $assets[$httpRelative] -PathType Leaf)) {
            throw "Persistent update asset is missing: $httpRelative"
        }
        Assert-UnlinkedSource $assets[$httpRelative]
        $requiredAssets += $httpRelative
        if ([IO.File]::ReadAllText($assets[$httpRelative]).Contains('HttpRequest.ps1')) {
            if (-not (Test-Path -LiteralPath $assets[$workerRelative] -PathType Leaf)) {
                throw "Persistent update asset is missing: $workerRelative"
            }
            Assert-UnlinkedSource $assets[$workerRelative]
            $requiredAssets += $workerRelative
        }
    }
    $installerText = [IO.File]::ReadAllText($assets[$installerRelative])
    if (-not $channelsText.Contains('UpdateChannels.init = function(M)') -or
        -not $installerText.Contains('[switch]$PreserveUpdateChannels') -or
        -not $installerText.Contains('MUAI_UPDATE_CHANNELS_BOOTSTRAP_BEGIN')) {
        throw 'Persistent update assets are incompatible; installation was not started.'
    }
    if ($keepRunningFiles) {
        foreach ($relative in $requiredAssets) { $patchedFiles[$relative] = $assets[$relative] }
    } elseif (-not $incomingChannels) {
        foreach ($relative in $channelFiles + $requiredAssets) { $preservedFiles[$relative] = $true }
    }

    $bootstrapHook = @'
    -- MUAI_UPDATE_CHANNELS_BOOTSTRAP_BEGIN
    local updateChannels = FileLoad(MuAiGuideRoot .. 'MuAiGuideSubs\\UpdateChannels.lua')
    if type(updateChannels) ~= 'table' or type(updateChannels.init) ~= 'function' then
        error('更新渠道模块加载失败，无法保留分支选择。')
    end
    updateChannels.init(M)
    -- MUAI_UPDATE_CHANNELS_BOOTSTRAP_END
'@
    $settingsHook = @'
    -- MUAI_UPDATE_CHANNELS_SETTINGS_BEGIN
    M.DrawUpdateBranchSettings()
    -- MUAI_UPDATE_CHANNELS_SETTINGS_END
    GUI:Columns(2, 'BindKey', false)
'@
    $statusHook = @'
    -- MUAI_UPDATE_CHANNELS_STATUS_BEGIN
    if type(M.DrawUpdateBranchStatus) == 'function' then
        M.DrawUpdateBranchStatus()
        return
    end
    -- MUAI_UPDATE_CHANNELS_STATUS_END
'@
    $oldSettings = @'
    GUI:Columns(2, 'BindKey', false)
    GUI:Dummy(6, 0)
    GUI:SameLine()
    GUI:AlignFirstTextHeightToWidgets()
    GUI:Text('更新下载源：  ')
    GUI:NextColumn()
    GUI:PushItemWidth(123)
    M.Config.Main.DownLoadSource = GUI:Combo('##DownLoadSource', M.Config.Main.DownLoadSource, { 'GitHub', '腾讯云' }, 2)
    GUI:PopItemWidth()
    GUI:NextColumn()
'@
    $bootstrapHook = $bootstrapHook.Replace("`r`n", "`n") + "`n"
    $settingsHook = $settingsHook.Replace("`r`n", "`n") + "`n"
    $statusHook = $statusHook.Replace("`r`n", "`n") + "`n"
    $oldSettings = $oldSettings.Replace("`r`n", "`n") + "`n"
    $oldLogLink = "io.popen('start https://docs.qq.com/doc/DWnhXRXBxSXJpU0tS?rtkey=07822459d679f67ae55c279c801Xw1&nlc=1')"
    $oldDynamicLogLink = "io.popen('start ' .. M.GetUpdateLogUrl())"
    $v4LogLinkMarker = '(?m)^[ \t]*-- MUAI_INSTALLER_V4_LOG_LINK: ' + [regex]::Escape($oldDynamicLogLink) + '[ \t]*$'
    $newLogLink = @'
io.popen('start "" "' .. M.GetUpdateLogUrl() .. '"')
'@

    foreach ($relative in @('MuAiCore\LuaFiles\MuAiGuide.lua', 'MuAiCore\LuaFiles\UI\MainUI.lua', 'MuAiCore\LuaFiles\UI\MsgUI.lua')) {
        $sourceFile = Join-Path $SourceRoot $relative
        if (-not (Test-Path -LiteralPath $sourceFile -PathType Leaf)) {
            throw "Update entry file is missing: $relative"
        }
        $content = [System.IO.File]::ReadAllText($sourceFile).Replace("`r`n", "`n")
        if ($relative -eq 'MuAiCore\LuaFiles\MuAiGuide.lua') {
            $content = Add-ChannelHook $content "    M.CheckVersion(true)`n" $bootstrapHook `
                'MUAI_UPDATE_CHANNELS_BOOTSTRAP_BEGIN' 'MuAiGuide startup'
        }
        else {
            if ($relative -eq 'MuAiCore\LuaFiles\UI\MainUI.lua') {
                if ($content.Contains('MUAI_UPDATE_CHANNELS_SETTINGS_BEGIN')) {
                    $content = Add-ChannelHook $content '' $settingsHook `
                        'MUAI_UPDATE_CHANNELS_SETTINGS_BEGIN' 'MainUI settings'
                }
                else {
                    $content = Replace-RequiredText $content $oldSettings $settingsHook 'MainUI download settings'
                }
                $content = Add-ChannelHook $content "    if M.LatestVer == nil then`n" $statusHook `
                    'MUAI_UPDATE_CHANNELS_STATUS_BEGIN' 'MainUI version status'
            }
            # v4 在文本中查找旧表达式。迁移注释不参与 v5 的实际链接校验。
            $markerCount = [regex]::Matches($content, $v4LogLinkMarker).Count
            if ($markerCount -gt 1) { throw "Duplicate v4 update log marker: $relative" }
            $linkText = [regex]::Replace($content, $v4LogLinkMarker, '')
            $anchors = @(@($oldLogLink, $oldDynamicLogLink, $newLogLink) | Where-Object { $linkText.Contains($_) })
            if ($anchors.Count -ne 1) { throw "Unsupported or ambiguous update log link: $relative" }
            $content = Replace-RequiredText $content $anchors[0] $newLogLink 'update log link'
        }
        $patchedPath = Join-Path (Join-Path $WorkRoot 'Patched') $relative
        [System.IO.Directory]::CreateDirectory((Split-Path -Parent $patchedPath)) | Out-Null
        [System.IO.File]::WriteAllText($patchedPath, $content, [System.Text.UTF8Encoding]::new($false))
        $script:patchedFiles[$relative] = $patchedPath
    }
}

function Get-RelativePath {
    param([string]$Root, [string]$Path)

    return $Path.Substring($Root.Length).TrimStart([char[]]'\/')
}

function Get-FileDigest([string]$Path) {
    $stream = [IO.File]::OpenRead($Path)
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        try { return [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-', '') }
        finally { $sha.Dispose() }
    } finally { $stream.Dispose() }
}

function Copy-VerifiedFile {
    param([string]$Source, [string]$Destination)

    # 相同内容不重复替换文件；正常更新只写入实际发生变化的发布资产。
    $sourceHash = Get-FileDigest $Source
    if ((Test-Path -LiteralPath $Destination -PathType Leaf) -and
        (Get-FileDigest $Destination) -eq $sourceHash) {
        return $sourceHash
    }
    $destinationDirectory = Split-Path -Parent $Destination
    [System.IO.Directory]::CreateDirectory($destinationDirectory) | Out-Null

    # 旧内容已在 WorkRoot 中校验备份；直接复制，避免为每个文件重复改名。
    # 写入失败或目标哈希不符时，由外层事务恢复，成功前必须读回目标文件。
    [System.IO.File]::Copy($Source, $Destination, $true)
    if ((Get-FileDigest $Destination) -ne $sourceHash) {
        throw "Copied file hash mismatch: $Destination"
    }
    return $sourceHash
}

function Restore-Backup {
    $restoreErrors = [System.Collections.Generic.List[string]]::new()
    # 只恢复本轮已校验、随后尝试修改的文件；不使用失败或不完整的备份。
    for ($index = $changedFiles.Count - 1; $index -ge 0; $index--) {
        $entry = $changedFiles[$index]
        try {
            Assert-InstallDestination $entry.Destination
            if ((Get-FileDigest $entry.Backup) -ne $entry.Hash) {
                throw "Rollback backup hash mismatch: $($entry.Backup)"
            }
            Copy-VerifiedFile -Source $entry.Backup -Destination $entry.Destination | Out-Null
        }
        catch { $restoreErrors.Add("$($entry.Destination): $($_.Exception.Message)") }
    }

    for ($index = $createdFiles.Count - 1; $index -ge 0; $index--) {
        try {
            Assert-InstallDestination $createdFiles[$index]
            if (Test-Path -LiteralPath $createdFiles[$index]) {
                Remove-Item -LiteralPath $createdFiles[$index] -Force -ErrorAction Stop
            }
        }
        catch { $restoreErrors.Add("$($createdFiles[$index]): $($_.Exception.Message)") }
    }
    if ($restoreErrors.Count -gt 0) { throw ($restoreErrors -join '; ') }
}

try {
    $SourceRoot = [System.IO.Path]::GetFullPath($SourceRoot).TrimEnd([char[]]'\/')
    $TargetRoot = [System.IO.Path]::GetFullPath($TargetRoot).TrimEnd([char[]]'\/')
    $WorkRoot = [System.IO.Path]::GetFullPath($WorkRoot).TrimEnd([char[]]'\/')
    if ((Test-WithinPath $SourceRoot $TargetRoot) -or (Test-WithinPath $TargetRoot $SourceRoot) -or
        (Test-WithinPath $WorkRoot $TargetRoot) -or (Test-WithinPath $TargetRoot $WorkRoot)) {
        throw 'Source, target and work paths must not overlap the installed directory.'
    }
    $backupRoot = [System.IO.Path]::GetFullPath((Join-Path $WorkRoot 'Rollback'))
    $patchedRoot = [System.IO.Path]::GetFullPath((Join-Path $WorkRoot 'Patched'))
    if (-not (Test-WithinPath $backupRoot $WorkRoot) -or -not (Test-WithinPath $patchedRoot $WorkRoot) -or
        (Test-WithinPath $SourceRoot $backupRoot) -or (Test-WithinPath $SourceRoot $patchedRoot) -or
        (Test-WithinPath $backupRoot $SourceRoot) -or (Test-WithinPath $patchedRoot $SourceRoot)) {
        throw 'Unsafe updater preparation or rollback path.'
    }
    Assert-UnlinkedSource $SourceRoot
    $requiredFiles = @(
        'MuAiCore\MuAiCore.lua',
        'MuAiCore\module.def'
    )
    foreach ($requiredFile in $requiredFiles) {
        if (-not (Test-Path -LiteralPath (Join-Path $SourceRoot $requiredFile) -PathType Leaf)) {
            throw "Required update file is missing: $requiredFile"
        }
    }
    if (-not (Test-Path -LiteralPath (Join-Path $SourceRoot 'TensorReactions') -PathType Container)) {
        throw 'Required update directory is missing: TensorReactions'
    }
    $inputFiles = [Collections.Specialized.OrderedDictionary]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($topLevel in @('MuAiCore', 'TensorReactions')) {
        $sourceDirectory = Join-Path $SourceRoot $topLevel
        Assert-UnlinkedSource $sourceDirectory
        foreach ($file in Get-InstallSourceFiles $sourceDirectory) {
            $inputFiles[(Get-RelativePath $SourceRoot $file.FullName)] = $file.FullName
        }
    }
    foreach ($relative in $requiredFiles) { Assert-UnlinkedSource (Join-Path $SourceRoot $relative) }

    if ($PreserveUpdateChannels) {
        Prepare-UpdateChannels
    }

    # v4 只读 Lua 清单。v5 预检两份清单后，在同一事务中清理。
    $removalRules = [ordered]@{
        'RemovedFiles.txt' = '^MuAiCore\\LuaFiles\\[^:]+\.lua$'
        'RemovedAssets.txt' = '^MuAiCore\\(?:LuaFiles\\MuAiGuideSubs\\StartP5Worker\.ps1|Native\\[^\\]+\.(?:dll|exe|txt)|Image\\[^\\]+\.png)$'
    }
    foreach ($manifest in $removalRules.Keys) {
        $removalList = Join-Path (Join-Path $SourceRoot 'MuAiCore') $manifest
        if (-not (Test-Path -LiteralPath $removalList -PathType Leaf)) { continue }
        Assert-UnlinkedSource $removalList
        foreach ($line in [System.IO.File]::ReadAllLines($removalList)) {
            $relative = $line.Trim().Replace('/', '\')
            if ($relative -eq '' -or $relative.StartsWith('#')) { continue }
            if ($relative -notmatch $removalRules[$manifest] -or
                $relative -match '(?:^|\\)(?:Configs|Log|Temp)(?:\\|$)') {
                throw "Invalid removed-file entry in ${manifest}: $relative"
            }
            $destination = Resolve-PackagePath $TargetRoot $relative
            if ($PreserveUpdateChannels -and ($relative -in $channelFiles -or $preservedFiles.ContainsKey($relative))) { continue }
            if (Test-Path -LiteralPath (Join-Path $SourceRoot $relative)) {
                throw "Conflicting removed-file entry: $relative"
            }
            Assert-InstallDestination $destination
            if ($relative -notin $removedFiles) { $removedFiles.Add($relative) }
        }
    }

    foreach ($relative in $patchedFiles.Keys) { $inputFiles[$relative] = $patchedFiles[$relative] }
    $installFiles = [System.Collections.Generic.List[object]]::new()
    foreach ($relativePath in $inputFiles.Keys) {
        if ($preservedFiles.ContainsKey($relativePath)) { continue }
        $destination = Join-Path $TargetRoot $relativePath
        Assert-InstallDestination $destination
        $installFiles.Add(@{ Relative = $relativePath; Destination = $destination; Source = $inputFiles[$relativePath] })
    }

    if (Test-Path -LiteralPath $backupRoot) {
        throw "Previous rollback directory exists. Use a new work directory: $backupRoot"
    }
    [System.IO.Directory]::CreateDirectory($backupRoot) | Out-Null
    $transactionStarted = $true

    # 与覆盖文件共用回滚目录；后续任一安装步骤失败时，旧文件也能恢复。
    foreach ($relative in $removedFiles) {
        $destination = Join-Path $TargetRoot $relative
        Assert-InstallDestination $destination
        if (Test-Path -LiteralPath $destination -PathType Leaf) {
            $backupFile = Join-Path $backupRoot $relative
            $backupHash = Copy-VerifiedFile -Source $destination -Destination $backupFile
            $changedFiles.Add(@{ Backup = $backupFile; Destination = $destination; Hash = $backupHash })
            Remove-Item -LiteralPath $destination -Force -ErrorAction Stop
        }
    }

    foreach ($file in $installFiles) {
        $destination, $relativePath, $copySource = $file.Destination, $file.Relative, $file.Source
        Assert-InstallDestination $destination
        Assert-UnlinkedSource $copySource
        if ((Test-Path -LiteralPath $destination -PathType Leaf) -and
            (Get-FileDigest $copySource) -eq (Get-FileDigest $destination)) {
            continue
        }
        if (Test-Path -LiteralPath $destination -PathType Leaf) {
            $backupFile = Join-Path $backupRoot $relativePath
            $backupDirectory = Split-Path -Parent $backupFile
            [System.IO.Directory]::CreateDirectory($backupDirectory) | Out-Null
            $backupHash = Copy-VerifiedFile -Source $destination -Destination $backupFile
            $changedFiles.Add(@{ Backup = $backupFile; Destination = $destination; Hash = $backupHash })
        }
        else {
            $createdFiles.Add($destination)
        }

        Copy-VerifiedFile -Source $copySource -Destination $destination | Out-Null
    }
}
catch {
    $updateError = $_.Exception.Message
    if (-not $transactionStarted) {
        Write-Output '__MUAI_UPDATE_PREFLIGHT_FAILED__'
        Write-Error "Update preflight failed; installed files were not changed: $updateError" -ErrorAction Continue
        exit 1
    }
    try {
        Restore-Backup
    }
    catch {
        Write-Output '__MUAI_ROLLBACK_INCOMPLETE__'
        Write-Error "Update failed ($updateError) and rollback was incomplete: $($_.Exception.Message). Backups: $backupRoot" -ErrorAction Continue
        exit 2
    }
    Write-Output '__MUAI_ROLLBACK_COMPLETE__'
    Write-Error "Update failed; previous files were restored: $updateError" -ErrorAction Continue
    exit 1
}

try { Remove-Item -LiteralPath $backupRoot -Recurse -Force -ErrorAction Stop }
catch { Write-Warning "Update completed; rollback backup cleanup failed: $backupRoot : $($_.Exception.Message)" }
Write-Output '__MUAI_UPDATE_INSTALLED__'
exit 0
