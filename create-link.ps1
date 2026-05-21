<#
.SYNOPSIS
在指定目录下，创建预定义目标路径的目录链接
.DESCRIPTION
预先写死所有链接的目标文件夹，执行时输入根目录，
自动在该根目录下创建对应名称的目录链接。
#>

# ======================== 第一步：配置链接的目标路径（核心配置）========================
# 格式："链接名称" = "目标文件夹绝对路径"
$linkTargets = @{
    "karpathy-guidelines" = "D:\Repositories\github\karpathy-skills\skills\karpathy-guidelines"
}

function New-LinkTarget {
    param(
        [Parameter(Mandatory)] [string]$LinkPath,
        [Parameter(Mandatory)] [string]$TargetPath
    )

    if (Test-Path $LinkPath) {
        return @{ Status = 'Exists'; LinkPath = $LinkPath; TargetPath = $TargetPath }
    }

    try {
        New-Item -ItemType SymbolicLink -Path $LinkPath -Target $TargetPath -Force -ErrorAction Stop | Out-Null
        return @{ Status = 'Created'; Type = 'SymbolicLink'; LinkPath = $LinkPath; TargetPath = $TargetPath }
    }
    catch {
        try {
            New-Item -ItemType Junction -Path $LinkPath -Target $TargetPath -Force -ErrorAction Stop | Out-Null
            return @{ Status = 'Created'; Type = 'Junction'; LinkPath = $LinkPath; TargetPath = $TargetPath; Fallback = $true }
        }
        catch {
            return @{ Status = 'Failed'; Error = $_.Exception.Message; LinkPath = $LinkPath; TargetPath = $TargetPath }
        }
    }
}

Write-host ""
Write-host "🔧 当前预定义的 skills 配置：karpathy-guidelines"
Write-host "  你可能想要添加的 skills 目录:"
Write-host "  📍 D:\Repositories\github\superpowers\skills"
Write-host "  📍 D:\Repositories\itheochan\skills\skills"
Write-host "  📍 D:\Repositories\github\awesome-copilot\skills"
Write-host "----------------------------------------------------"

$appendSkillDir = Read-Host "添加 skills 目录（空行跳过）"
while ($appendSkillDir -ne "") {
    if (Test-Path $appendSkillDir) {
        if (Test-Path (Join-Path -Path $appendSkillDir -ChildPath "SKILL.md")) {
            $skillName = Split-Path -Path $appendSkillDir -Leaf
            if (-not $linkTargets.ContainsKey($skillName)) {
                $linkTargets[$skillName] = (Get-Item -Path $appendSkillDir).FullName
                Write-Host "✅ 识别到技能: $skillName -> $($linkTargets[$skillName])"
            }
            else {
                Write-Warning "⚠️ 技能已存在，未添加: $skillName"
            }
        }
        else {
            $appendedSkills = @()
            $failedSkills = @()
            Get-ChildItem -Path $appendSkillDir -Directory | ForEach-Object {
                $skillName = $_.Name
                if (-not $linkTargets.ContainsKey($skillName)) {
                    $appendedSkills += $skillName
                    $linkTargets[$skillName] = $_.FullName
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

# ======================== 第二步：交互输入要创建链接的根目录 ========================
$rootDirInput = Read-Host "你想要把技能添加到哪儿（例如 ~\.agents\skills，输入“~”则一键查找当前用户目录下的 skills 文件夹并添加）"

$agentSkillRootDirs = @()
if ($rootDirInput -eq "~") {
    $userProfile = [Environment]::GetFolderPath("UserProfile")
    $agentSkillRootDirs = Get-ChildItem -Path $userProfile -Directory -Recurse -Depth 2 | Where-Object { $_.Name -eq 'skills' -and $_.Parent.Name -like '.*' } | Select-Object -ExpandProperty FullName
    if ($agentSkillRootDirs.Count -eq 0) {
        Write-Warning "⚠️ 未在用户目录下找到任何 .{agent}\skills 目录"
        Write-Host "💡 提示：你可以手动输入路径，例如: $env:USERPROFILE\.copilot\skills"
    }
}
else {
    $agentSkillRootDirs += $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($rootDirInput.Trim())
}

if ($agentSkillRootDirs.Count -eq 0) {
    Write-Warning "⚠️ 未指定任何有效目标根目录，脚本退出。"
    return
}

Write-Host "即将开始添加 skills 链接...`n"

foreach ($rootDir in $agentSkillRootDirs) {
    if (-not (Test-Path $rootDir)) {
        Write-Host "📁 根目录不存在，正在创建：$rootDir"
        New-Item -Path $rootDir -ItemType Directory -Force | Out-Null
    }

    Write-Host "----`n🚀 开始在 [$rootDir] 下创建目录链接..."
    $successCount = 0
    $failCount = 0

    foreach ($linkName in $linkTargets.Keys) {
        $targetPath = $linkTargets[$linkName]
        $linkPath = Join-Path -Path $rootDir -ChildPath $linkName

        if (-not (Test-Path $targetPath)) {
            Write-Warning "⚠️ 跳过 [$linkName]：目标路径不存在 $targetPath"
            $failCount++
            continue
        }

        $result = New-LinkTarget -LinkPath $linkPath -TargetPath $targetPath
        switch ($result.Status) {
            'Created' {
                if ($result.Type -eq 'SymbolicLink') {
                    Write-Host "✅ 成功创建符号链接：$linkName -> $targetPath"
                }
                else {
                    Write-Host "✅ 创建 Junction：$linkName -> $targetPath"
                }
                $successCount++
            }
            'Exists' {
                Write-Host "ℹ️ 已存在：$linkName"
            }
            'Failed' {
                Write-Warning "❌ 创建失败 [$linkName]：$($result.Error)"
                $failCount++
            }
        }
    }

    Write-Host "📊 成功创建：$successCount 个链接"
    Write-Host "❌ 失败/跳过：$failCount 个链接"
    Write-Host "📍 链接根目录：$rootDir `n"
}

# 可选：列出创建后的链接（取消注释即可查看）
# Write-Host "`n📋 已创建的链接列表："
# Get-ChildItem -Path $rootDir -Directory | Select-Object Name, Target