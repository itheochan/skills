<#
.SYNOPSIS
在指定目录下，同步预定义技能目录到目标目录，支持覆盖更新。
.DESCRIPTION
预先写死所有同步源目录，执行时输入目标根目录，
自动把这些技能复制到目标目录下，现有目录会被覆盖更新。
#>

# ======================== 第一步：配置同步的源目录（核心配置）========================
# 格式："技能名称" = "源目录绝对路径"
$syncSources = @{
    "karpathy-guidelines" = "D:\Repositories\github\karpathy-skills\skills\karpathy-guidelines"
}

function Sync-SkillTarget {
    param(
        [Parameter(Mandatory)] [string]$SourcePath,
        [Parameter(Mandatory)] [string]$DestinationPath
    )

    if (-not (Test-Path $SourcePath)) {
        return @{ Status = 'SourceMissing'; SourcePath = $SourcePath; DestinationPath = $DestinationPath }
    }

    try {
        if (Test-Path $DestinationPath) {
            Remove-Item -Path $DestinationPath -Recurse -Force -ErrorAction Stop
        }

        Copy-Item -Path $SourcePath -Destination $DestinationPath -Recurse -Force -ErrorAction Stop
        return @{ Status = 'Synced'; SourcePath = $SourcePath; DestinationPath = $DestinationPath }
    }
    catch {
        return @{ Status = 'Failed'; Error = $_.Exception.Message; SourcePath = $SourcePath; DestinationPath = $DestinationPath }
    }
}

Write-Host ""
Write-Host "🔧 当前预定义的 sync-skills 配置：karpathy-guidelines"
Write-Host "  你可能想要添加的 skills 目录:"
Write-Host "  📍 D:\Repositories\github\superpowers\skills"
Write-Host "  📍 D:\Repositories\itheochan\skills\skills"
Write-Host "  📍 D:\Repositories\github\awesome-copilot\skills"
Write-Host "----------------------------------------------------"

$appendSkillDir = Read-Host "添加 skills 目录（空行跳过）"
while ($appendSkillDir -ne "") {
    if (Test-Path $appendSkillDir) {
        $resolvedPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($appendSkillDir.Trim())
        if (Test-Path (Join-Path -Path $resolvedPath -ChildPath "SKILL.md")) {
            $skillName = Split-Path -Path $resolvedPath -Leaf
            if (-not $syncSources.ContainsKey($skillName)) {
                $syncSources[$skillName] = $resolvedPath
                Write-Host "✅ 识别到技能: $skillName -> $resolvedPath"
            }
            else {
                Write-Warning "⚠️ 技能已存在，未添加: $skillName"
            }
        }
        else {
            $appendedSkills = @()
            $failedSkills = @()
            Get-ChildItem -Path $resolvedPath -Directory | ForEach-Object {
                $skillName = $_.Name
                if (-not $syncSources.ContainsKey($skillName)) {
                    $appendedSkills += $skillName
                    $syncSources[$skillName] = $_.FullName
                }
                else {
                    $failedSkills += $skillName
                }
            }

            if ($appendedSkills.Count -gt 0) {
                Write-Host "✅ 已成功识别以下技能: $($appendedSkills -join ', ')"
            }
            if ($failedSkills.Count -gt 0) {
                Write-Warning "⚠️ 以下技能已存在，未添加: $($failedSkills -join ', ')"
            }
        }
    }
    else {
        Write-Warning "⚠️ 输入的路径不存在，已跳过: $appendSkillDir"
    }

    $appendSkillDir = Read-Host "添加 skills 目录(空行跳过)"
}

# ======================== 第二步：交互输入要同步到的目标根目录 ========================
$rootDirInput = Read-Host "你想要把技能同步到哪儿（例如 ~\.agents\skills，输入“~”则一键查找当前用户目录下的 skills 文件夹并同步）"

Write-Host "`n 输入的目标根目录为：$rootDirInput`n"

$skillTargetRootDirs = @()
if ($rootDirInput -eq "~") {
    $userProfile = [Environment]::GetFolderPath("UserProfile")
    $skillTargetRootDirs = Get-ChildItem -Path $userProfile -Directory -Recurse -Depth 2 | Where-Object { $_.Name -eq 'skills' -and $_.Parent.Name -like '.*' } | Select-Object -ExpandProperty FullName
    if ($skillTargetRootDirs.Count -eq 0) {
        Write-Warning "⚠️ 未在用户目录下找到任何 .{agent}\skills 目录"
        Write-Host "💡 提示：你可以手动输入路径，例如: $env:USERPROFILE\.copilot\skills"
    }
}
elseif ($rootDirInput) {
    $skillTargetRootDirs += $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($rootDirInput.Trim())
}
else {
    Write-Warning "⚠️ 未指定任何有效目标根目录，脚本退出。"
    return
}

if ($skillTargetRootDirs.Count -eq 0) {
    Write-Warning "⚠️ 未指定任何有效目标根目录，脚本退出。"
    return
}

Write-Host "即将开始同步 skills...`n"

foreach ($rootDir in $skillTargetRootDirs) {
    if (-not (Test-Path $rootDir)) {
        Write-Host "📁 根目录不存在，正在创建：$rootDir"
        New-Item -Path $rootDir -ItemType Directory -Force | Out-Null
    }

    Write-Host "----`n🚀 开始在 [$rootDir] 下同步目录..."
    $successCount = 0
    $failCount = 0

    foreach ($skillName in $syncSources.Keys) {
        $sourcePath = $syncSources[$skillName]
        $destinationPath = Join-Path -Path $rootDir -ChildPath $skillName

        if (-not (Test-Path $sourcePath)) {
            Write-Warning "⚠️ 跳过 [$skillName]：源路径不存在 $sourcePath"
            $failCount++
            continue
        }

        $result = Sync-SkillTarget -SourcePath $sourcePath -DestinationPath $destinationPath
        switch ($result.Status) {
            'Synced' {
                Write-Host "✅ 成功同步：$skillName -> $destinationPath"
                $successCount++
            }
            'SourceMissing' {
                Write-Warning "⚠️ 跳过 [$skillName]：源路径不存在 $sourcePath"
                $failCount++
            }
            'Failed' {
                Write-Warning "❌ 同步失败 [$skillName]：$($result.Error)"
                $failCount++
            }
        }
    }

    Write-Host "📊 成功同步：$successCount 个技能"
    Write-Host "❌ 失败/跳过：$failCount 个技能"
    Write-Host "📍 目标根目录：$rootDir `n"
}

# 可选：取消注释查看同步后的目录列表
# Write-Host "`n📋 已同步的技能列表："
# Get-ChildItem -Path $rootDir -Directory | Select-Object Name, FullName