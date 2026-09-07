<#
.SYNOPSIS
交互式删除指定目标目录下的 skills。
.DESCRIPTION
输入一个或多个目标 skills 根目录，再输入一个或多个 skill 名称，
脚本会匹配同名目录和同名 .md 文件，确认后一次性删除。
#>

function Read-TargetRootDirs {
    $targetRootDirs = [System.Collections.Generic.List[string]]::new()

    while ($true) {
        $rootDirInput = (Read-Host "输入目标根目录（输入 ~ 查找当前用户目录下的 skills 文件夹，空行结束）").Trim()
        if ([string]::IsNullOrWhiteSpace($rootDirInput)) {
            break
        }

        if ($rootDirInput -eq '~') {
            $userProfile = [Environment]::GetFolderPath('UserProfile')
            $matchedDirs = @(Get-ChildItem -Path $userProfile -Directory -Recurse -Depth 2 -ErrorAction SilentlyContinue |
                    Where-Object { $_.Name -eq 'skills' -and $_.Parent.Name -like '.*' } |
                    Select-Object -ExpandProperty FullName)

            if ($matchedDirs.Count -eq 0) {
                Write-Warning "未在用户目录下找到任何 .{agent}\skills 目录。"
                continue
            }

            foreach ($matchedDir in $matchedDirs) {
                if (-not $targetRootDirs.Contains($matchedDir)) {
                    $targetRootDirs.Add($matchedDir)
                }
            }

            continue
        }

        try {
            $resolvedPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($rootDirInput)
        }
        catch {
            Write-Warning "无法解析目标路径，已跳过：$rootDirInput"
            continue
        }

        if (-not (Test-Path -Path $resolvedPath -PathType Container)) {
            Write-Warning "目标目录不存在，已跳过：$resolvedPath"
            continue
        }

        if (-not $targetRootDirs.Contains($resolvedPath)) {
            $targetRootDirs.Add($resolvedPath)
        }
    }

    Write-Host "`n最终匹配的目标文件夹："
    if ($targetRootDirs.Count -eq 0) {
        Write-Host '  （无）'
    }
    else {
        $targetRootDirs | ForEach-Object { Write-Host "  $_" }
    }

    return @($targetRootDirs)
}

function Read-SkillNames {
    $skillNames = [System.Collections.Generic.List[string]]::new()

    while ($true) {
        $skillInput = (Read-Host '输入 skills 名称（英文逗号分隔，空行结束）').Trim()
        if ([string]::IsNullOrWhiteSpace($skillInput)) {
            break
        }

        foreach ($skillName in $skillInput -split ',') {
            $trimmedName = $skillName.Trim()
            if (-not [string]::IsNullOrWhiteSpace($trimmedName) -and -not $skillNames.Contains($trimmedName)) {
                $skillNames.Add($trimmedName)
            }
        }
    }

    return @($skillNames)
}

function Find-SkillTargets {
    param(
        [Parameter(Mandatory)] [string[]]$TargetRootDirs,
        [Parameter(Mandatory)] [string[]]$SkillNames
    )

    $targets = [System.Collections.Generic.List[object]]::new()

    foreach ($skillName in $SkillNames) {
        foreach ($rootDir in $TargetRootDirs) {
            $skillDirectory = Join-Path -Path $rootDir -ChildPath $skillName
            if (Test-Path -Path $skillDirectory -PathType Container) {
                $targets.Add([PSCustomObject]@{
                        SkillName = $skillName
                        TargetPath = $skillDirectory
                        TargetType = '目录'
                    })
            }

            $skillFile = Join-Path -Path $rootDir -ChildPath "$skillName.md"
            if (Test-Path -Path $skillFile -PathType Leaf) {
                $targets.Add([PSCustomObject]@{
                        SkillName = $skillName
                        TargetPath = $skillFile
                        TargetType = '文件'
                    })
            }
        }
    }

    return @($targets)
}

function Show-SkillTargets {
    param(
        [Parameter(Mandatory)] [AllowEmptyCollection()] [object[]]$Targets,
        [Parameter(Mandatory)] [string[]]$SkillNames
    )

    Write-Host "`n按 skill 分组的待删除项目："
    foreach ($skillName in $SkillNames) {
        $skillTargets = @($Targets | Where-Object { $_.SkillName -eq $skillName })
        Write-Host "`n[$skillName]"
        if ($skillTargets.Count -eq 0) {
            Write-Host '  （未找到匹配项）'
            continue
        }

        $skillTargets | ForEach-Object { Write-Host "  [$($_.TargetType)] $($_.TargetPath)" }
    }
}

function Remove-SkillTargets {
    param(
        [Parameter(Mandatory)] [object[]]$Targets
    )

    $successCount = 0
    $failCount = 0
    foreach ($target in $Targets) {
        try {
            Remove-Item -Path $target.TargetPath -Recurse -Force -ErrorAction Stop
            Write-Host "✅ 已删除：$($target.TargetPath)"
            $successCount++
        }
        catch {
            Write-Warning "❌ 删除失败：$($target.TargetPath)；$($_.Exception.Message)"
            $failCount++
        }
    }

    Write-Host "`n📊 删除成功：$successCount 项"
    Write-Host "❌ 删除失败：$failCount 项"
}

Write-Host "`n🗑️ skills 删除工具"

$restartMode = 'Roots'
while ($true) {
    if ($restartMode -eq 'Roots') {
        $targetRootDirs = @(Read-TargetRootDirs)
        if ($targetRootDirs.Count -eq 0) {
            Write-Warning '未指定有效目标文件夹，脚本退出。'
            return
        }

        $restartMode = 'Skills'
    }

    $skillNames = @(Read-SkillNames)
    if ($skillNames.Count -eq 0) {
        Write-Warning '未指定任何 skill，脚本退出。'
        return
    }

    $selectionHandled = $false
    while (-not $selectionHandled) {
        $targets = @(Find-SkillTargets -TargetRootDirs $targetRootDirs -SkillNames $skillNames)
        Show-SkillTargets -Targets $targets -SkillNames $skillNames

        if ($targets.Count -eq 0) {
            Write-Warning '没有找到可删除的匹配项。'
            $selection = (Read-Host '输入 1 重新输入根目录，2 重新输入 skills，其他内容退出').Trim()
        }
        else {
            $selection = (Read-Host "确认以上删除项？输入 y 确认，1 重新输入根目录，2 重新输入 skills").Trim().ToLowerInvariant()
        }

        switch ($selection) {
            '1' {
                $restartMode = 'Roots'
                $selectionHandled = $true
            }
            '2' {
                $restartMode = 'Skills'
                $selectionHandled = $true
            }
            'y' {
                if ($targets.Count -eq 0) {
                    Write-Warning '没有可删除的匹配项。'
                    continue
                }

                Write-Host "`n即将删除以下全部项目："
                $targets | ForEach-Object { Write-Host "  [$($_.SkillName)] [$($_.TargetType)] $($_.TargetPath)" }
                Remove-SkillTargets -Targets $targets

                $nextAction = (Read-Host "删除流程结束：输入 1 重新输入目标根目录，2 重新输入 skills，其他内容退出").Trim()
                if ($nextAction -eq '1') {
                    $restartMode = 'Roots'
                }
                elseif ($nextAction -eq '2') {
                    $restartMode = 'Skills'
                }
                else {
                    return
                }

                $selectionHandled = $true
            }
            default {
                Write-Host '已退出。'
                return
            }
        }
    }
}