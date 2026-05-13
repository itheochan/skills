<#
.SYNOPSIS
在指定目录下，创建预定义目标路径的符号链接
.DESCRIPTION
预先写死所有链接的目标文件夹，执行时输入根目录，
自动在该根目录下创建对应名称的符号链接
#>

# ======================== 第一步：配置链接的目标路径（核心配置）========================
# 格式："链接名称" = "目标文件夹绝对路径"
$linkTargets = @{
    "karpathy-guidelines" = "D:\Repositories\github\karpathy-skills\skills\karpathy-guidelines"
}

Write-host ""
Write-host "🔧 当前预定义的 skills 配置：karpathy-guidelines"
Write-host "  你可能想要添加的 skills 目录:"
Write-host "  📍 D:\Repositories\github\superpowers\skills"
Write-host "  📍 D:\Repositories\itheochan\skills\skills"
Write-host "  📍 D:\Repositories\github\awesome-copilot\skills"
Write-host "----------------------------------------------------"

$appendSkillDir = Read-Host "添加 skills 目录（空行跳过）"
while($appendSkillDir -ne ""){
    if(Test-Path $appendSkillDir) {
        # 识别目录是 skills 根目录还是具体的技能目录：$appendSkillDir\SKILL.md 文件存在则是技能目录，否则当作根目录处理
        if(Test-Path (Join-Path -Path $appendSkillDir -ChildPath "SKILL.md")) {
            $skillName = Split-Path -Path $appendSkillDir -Leaf
            if(-not $linkTargets.ContainsKey($skillName)) {
                $linkTargets[$skillName] = (Get-Item -Path $appendSkillDir).FullName
                Write-Host "✅ 识别到技能:$skillName -> $($linkTargets[$skillName])"
            }else{
                Write-Warning "⚠️ 技能已存在,未添加:$skillName"
            }
        } else {
            $appendedSkills = @() # 用于记录新添加的技能
            $failedSkills = @() # 用于记录添加失败的技能
            # 遍历 skills 目录下的所有1级子目录，添加到链接目标列表 （链接名称为子目录名称，目标路径为子目录绝对路径）
            Get-ChildItem -Path $appendSkillDir -Directory | ForEach-Object {
                $skillName = $_.Name
                if(-not $linkTargets.ContainsKey($skillName)) {
                    $appendedSkills += $_.Name
                    $linkTargets[$_.Name] = $_.FullName
                }else{
                    $failedSkills += $_.Name
                }
            }
            if($appendedSkills.Count -gt 0) {
                Write-Host "✅ 已成功识别以下技能:$($appendedSkills -join ', ')"
            }
            if($failedSkills.Count -gt 0) {
                Write-Warning "⚠️ 以下技能已存在,未添加:$($failedSkills -join ', ')"
            }
        }
    }
    else {
        Write-Warning "⚠️ 输入的路径不存在,已跳过:$appendSkillDir"
    }
    
    $appendSkillDir = Read-Host "添加 skills 目录(空行跳过)"
}

# ======================== 第二步：交互输入要创建链接的根目录 ========================
$rootDirInput = Read-Host "你想要把技能添加到哪儿（例如 ~\.copilot\skills，输入“~”则一键查找当前用户目录下的 skills 文件夹并添加）"

$agentSkillRootDirs = @()
if($rootDirInput -eq "~") {
    $userProfile = [Environment]::GetFolderPath("UserProfile")
    # 查找用户目录下所有 .{agent}\skills 文件夹（递归查找）
    $agentSkillRootDirs = Get-ChildItem -Path $userProfile -Directory -Recurse -Depth 2 | Where-Object { $_.Name -eq "skills" -and $_.Parent.Name -like ".*" } | Select-Object -ExpandProperty FullName
    if($agentSkillRootDirs.Count -eq 0) {
        Write-Warning "⚠️ 未在用户目录下找到任何 .{agent}\skills 目录"
        Write-Host "💡 提示：你可以手动输入路径，例如: $env:USERPROFILE\.copilot\skills"
    }
}else{
    $agentSkillRootDirs += $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($rootDirInput.Trim())
}

Write-Host "即将开始添加 skills 链接...`n"

# 遍历所有目标根目录，执行链接创建
foreach($rootDir in $agentSkillRootDirs) {
    # 自动创建根目录（若不存在）
    if (-not (Test-Path $rootDir)) {
        Write-Host "📁 根目录不存在，正在创建：$rootDir"
        New-Item -Path $rootDir -ItemType Directory -Force | Out-Null
    }

    # ======================== 第三步：批量创建符号链接 ========================
    Write-Host "----`n🚀 开始在 [$rootDir] 下创建符号链接..."
    $successCount = 0
    $failCount = 0

    foreach ($linkName in $linkTargets.Keys) {
        $targetPath = $linkTargets[$linkName]
        $linkPath = Join-Path -Path $rootDir -ChildPath $linkName

        # 校验目标路径是否存在
        if (-not (Test-Path $targetPath)) {
            Write-Warning "⚠️ 跳过 [$linkName]：目标路径不存在 $targetPath"
            $failCount++
            continue
        }

        # 创建符号链接
        try {
            cmd.exe /c mklink /D "$linkPath" "$targetPath" 2>&1 | Out-Null
            Write-Host "✅ 成功创建：$linkName -> $targetPath"
            $successCount++
        }
        catch {
            Write-Error "❌ 创建失败 [$linkName]：$($_.Exception.Message)"
            $failCount++
        }
    }

    # ======================== 第四步：执行结果汇总 ========================
    Write-Host "📊 成功创建：$successCount 个链接"
    Write-Host "❌ 失败/跳过：$failCount 个链接"
    Write-Host "📍 链接根目录：$rootDir `n"
}

# 可选：列出创建后的链接（取消注释即可查看）
# Write-Host "`n📋 已创建的链接列表："
# Get-ChildItem -Path $rootDir -Directory | Select-Object Name, Target