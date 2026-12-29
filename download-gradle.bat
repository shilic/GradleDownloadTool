@echo off
chcp 936 >nul
setlocal enabledelayedexpansion

REM ============================================
REM Gradle 下载脚本 - 镜像源加速
REM 功能: 从镜像源下载指定版本 Gradle
REM       按照 Gradle wrapper 标准目录结构存放:
REM       dists\gradle-{ver}\{hash}\gradle-{ver_inner}\
REM       自动计算哈希、下载、解压、创建 .ok 标记
REM 依赖: Windows 内置 PowerShell (.NET Framework 4+)
REM ============================================

REM ====== 配置区域 (默认值, 运行时可修改) ======
set "TARGET_DIR=C:\Users\yfg10\.gradle\wrapper\dists"
set "MIRROR_URL=https://mirrors.cloud.tencent.com/gradle"
REM 备选镜像源 (运行时可交互选择):
REM   腾讯云: https://mirrors.cloud.tencent.com/gradle
REM   阿里云: https://mirrors.aliyun.com/macports/distfiles/gradle
REM   官方源: https://services.gradle.org/distributions
REM ============================================

echo ============================================
echo        Gradle 下载工具 (镜像加速)
echo ============================================
echo.
echo  当前配置:
echo    目标目录: %TARGET_DIR%
echo    镜像源:   %MIRROR_URL%
echo.
echo  镜像源: 1.腾讯云(默认)  2.阿里云  3.官方源  4.自定义
set "MIRROR_CHOICE="
set /p "MIRROR_CHOICE=选择镜像源 (1-4, 回车保持默认): "

if "%MIRROR_CHOICE%"=="2" set "MIRROR_URL=https://mirrors.aliyun.com/macports/distfiles/gradle"
if "%MIRROR_CHOICE%"=="3" set "MIRROR_URL=https://services.gradle.org/distributions"
if "%MIRROR_CHOICE%"=="4" set /p "MIRROR_URL=请输入镜像源地址: "

set "CHANGE_DIR="
set /p "CHANGE_DIR=修改目标目录？(Y/N, 回车保持默认): "
if /i "%CHANGE_DIR%"=="Y" set /p "TARGET_DIR=请输入目标目录: "
if "%TARGET_DIR:~-1%"=="\" set "TARGET_DIR=%TARGET_DIR:~0,-1%"

echo.
echo  最终配置:
echo    目标目录: %TARGET_DIR%
echo    镜像源:   %MIRROR_URL%
echo ============================================
echo.
echo  版本号示例: 6.5-bin  7.5-all  8.0-bin  8.5-all
echo    -bin: 仅二进制(小)  -all: 含源码文档(大)
echo.

set /p "VERSION=请输入 Gradle 版本号: "

if "%VERSION%"=="" (
    echo.
    echo [错误] 版本号不能为空！
    goto :end
)

set "DOWNLOAD_URL=%MIRROR_URL%/gradle-%VERSION%.zip"
set "FILE_NAME=gradle-%VERSION%.zip"
set "OFFICIAL_URL=https://services.gradle.org/distributions/gradle-%VERSION%.zip"

REM ===== 哈希源 URL 选择 =====
echo.
echo  --------------------------------------------
echo  哈希目录名取决于 gradle-wrapper.properties
echo  中的 distributionUrl, 请选择哈希源:
echo    1. 官方源 (默认, 适用于未修改 properties)
echo    2. 与下载源相同 (properties 已改为镜像源)
echo    3. 自定义 URL
set "HASH_CHOICE="
set /p "HASH_CHOICE=选择哈希源 (1-3, 回车保持默认): "

set "HASH_SOURCE_URL=%OFFICIAL_URL%"
if "%HASH_CHOICE%"=="2" set "HASH_SOURCE_URL=%DOWNLOAD_URL%"
if "%HASH_CHOICE%"=="3" set /p "HASH_SOURCE_URL=请输入哈希源 URL: "

echo  --------------------------------------------
echo.
echo  正在计算 wrapper 哈希...
for /f "delims=" %%H in ('powershell -NoProfile -EncodedCommand CgAkAHUAcgBsACAAPQAgACQAZQBuAHYAOgBIAEEAUwBIAF8AUwBPAFUAUgBDAEUAXwBVAFIATAAKAGkAZgAgACgAWwBzAHQAcgBpAG4AZwBdADoAOgBJAHMATgB1AGwAbABPAHIAVwBoAGkAdABlAFMAcABhAGMAZQAoACQAdQByAGwAKQApACAAewAgAFcAcgBpAHQAZQAtAE8AdQB0AHAAdQB0ACAAIgBFAFIAUgBPAFIAXwBFAE0AUABUAFkAXwBVAFIATAAiADsAIABlAHgAaQB0ACAAMQAgAH0ACgAkAG0AZAA1ACAAPQAgAFsAUwB5AHMAdABlAG0ALgBTAGUAYwB1AHIAaQB0AHkALgBDAHIAeQBwAHQAbwBnAHIAYQBwAGgAeQAuAE0ARAA1AF0AOgA6AEMAcgBlAGEAdABlACgAKQAKACQAYgB5AHQAZQBzACAAPQAgAFsAUwB5AHMAdABlAG0ALgBUAGUAeAB0AC4ARQBuAGMAbwBkAGkAbgBnAF0AOgA6AFUAVABGADgALgBHAGUAdABCAHkAdABlAHMAKAAkAHUAcgBsACkACgAkAGgAYQBzAGgAIAA9ACAAJABtAGQANQAuAEMAbwBtAHAAdQB0AGUASABhAHMAaAAoACQAYgB5AHQAZQBzACkACgAkAGgAYwAgAD0AIAAkAGgAYQBzAGgALgBDAGwAbwBuAGUAKAApAAoAWwBBAHIAcgBhAHkAXQA6ADoAUgBlAHYAZQByAHMAZQAoACQAaABjACkACgAkAHAAYgAgAD0AIABOAGUAdwAtAE8AYgBqAGUAYwB0ACAAJwBiAHkAdABlAFsAXQAnACAAKAAkAGgAYwAuAEwAZQBuAGcAdABoACAAKwAgADEAKQAKAFsAQQByAHIAYQB5AF0AOgA6AEMAbwBwAHkAKAAkAGgAYwAsACAAJABwAGIALAAgACQAaABjAC4ATABlAG4AZwB0AGgAKQAKACQAYgBpACAAPQAgAFsAUwB5AHMAdABlAG0ALgBOAHUAbQBlAHIAaQBjAHMALgBCAGkAZwBJAG4AdABlAGcAZQByAF0AOgA6AG4AZQB3ACgAJABwAGIAKQAKACQAYwBzACAAPQAgACcAMAAxADIAMwA0ADUANgA3ADgAOQBhAGIAYwBkAGUAZgBnAGgAaQBqAGsAbABtAG4AbwBwAHEAcgBzAHQAdQB2AHcAeAB5AHoAJwAuAFQAbwBDAGgAYQByAEEAcgByAGEAeQAoACkACgAkAHIAIAA9ACAAJwAnAAoAJAB6ACAAPQAgAFsAUwB5AHMAdABlAG0ALgBOAHUAbQBlAHIAaQBjAHMALgBCAGkAZwBJAG4AdABlAGcAZQByAF0AOgA6AFoAZQByAG8ACgAkAGIAIAA9ACAAWwBTAHkAcwB0AGUAbQAuAE4AdQBtAGUAcgBpAGMAcwAuAEIAaQBnAEkAbgB0AGUAZwBlAHIAXQA6ADoAbgBlAHcAKAAzADYAKQAKAHcAaABpAGwAZQAgACgAJABiAGkAIAAtAGcAdAAgACQAegApACAAewAKACAAIAAgACAAJAByAGUAbQAgAD0AIAAkAGIAaQAgACUAIAAkAGIACgAgACAAIAAgACQAYgBpACAAPQAgAFsAUwB5AHMAdABlAG0ALgBOAHUAbQBlAHIAaQBjAHMALgBCAGkAZwBJAG4AdABlAGcAZQByAF0AOgA6AEQAaQB2AGkAZABlACgAJABiAGkALAAgACQAYgApAAoAIAAgACAAIAAkAHIAIAA9ACAAJABjAHMAWwBbAGkAbgB0AF0AJAByAGUAbQBdACAAKwAgACQAcgAKAH0ACgBpAGYAIAAoAFsAcwB0AHIAaQBuAGcAXQA6ADoASQBzAE4AdQBsAGwATwByAFcAaABpAHQAZQBTAHAAYQBjAGUAKAAkAHIAKQApACAAewAgAFcAcgBpAHQAZQAtAE8AdQB0AHAAdQB0ACAAIgBFAFIAUgBPAFIAXwBFAE0AUABUAFkAXwBIAEEAUwBIACIAOwAgAGUAeABpAHQAIAAxACAAfQAKAFcAcgBpAHQAZQAtAE8AdQB0AHAAdQB0ACAAJAByAAoA') do set "URL_HASH=%%H"

if "!URL_HASH!"=="" (
    echo [错误] 哈希计算失败！
    goto :end
)

if "!URL_HASH:~0,5!"=="ERROR" (
    echo [错误] 哈希计算失败: !URL_HASH!
    goto :end
)

REM ===== 构建目录结构 =====
set "DIST_DIR=%TARGET_DIR%\gradle-%VERSION%"
set "HASH_DIR=%DIST_DIR%\!URL_HASH!"
set "TARGET_FILE=%HASH_DIR%\%FILE_NAME%"
set "TEMP_FILE=%TEMP%\%FILE_NAME%"

echo.
echo  ============================================
echo  下载地址: %DOWNLOAD_URL%
echo  哈希源:   %HASH_SOURCE_URL%
echo  哈希值:   !URL_HASH!
echo.
echo  目录结构:
echo    dists\gradle-%VERSION%\!URL_HASH!\
echo      ├─ %FILE_NAME%
echo      ├─ .ok
echo      └─ gradle-*\ (解压目录)
echo  ============================================
echo.

REM ===== 检查是否已安装 =====
if exist "%HASH_DIR%\.ok" (
    echo [提示] 该版本已安装: %HASH_DIR%
    set "REINSTALL="
    set /p "REINSTALL=重新下载安装？(Y/N, 回车跳过): "
    if /i not "!REINSTALL!"=="Y" (
        echo [完成] 无需操作, Gradle wrapper 可直接使用。
        goto :end
    )
)

REM ===== 创建目录 =====
if not exist "%HASH_DIR%" (
    mkdir "%HASH_DIR%"
    if errorlevel 1 (
        echo [错误] 无法创建目录: %HASH_DIR%
        goto :end
    )
)

REM ===== 覆盖检查 =====
if exist "%TARGET_FILE%" (
    echo [警告] 已存在同名文件: %FILE_NAME%
    set "OVERWRITE="
    set /p "OVERWRITE=是否覆盖？(Y/N): "
    if /i not "!OVERWRITE!"=="Y" (
        echo [提示] 用户取消，退出脚本。
        goto :end
    )
)

if exist "%TEMP_FILE%" del "%TEMP_FILE%" >nul 2>&1

REM ===== 下载文件 =====
echo 正在从镜像源下载，请耐心等待...
echo.

powershell -NoProfile -Command "$ProgressPreference='SilentlyContinue'; try { Invoke-WebRequest -Uri '%DOWNLOAD_URL%' -OutFile '%TEMP_FILE%' -UseBasicParsing; exit 0 } catch { Write-Host $_.Exception.Message; exit 1 }"

if errorlevel 1 (
    echo.
    echo [提示] PowerShell 下载失败，尝试使用 certutil 备用方案...
    echo.
    certutil -urlcache -split -f "%DOWNLOAD_URL%" "%TEMP_FILE%" >nul 2>&1
    if errorlevel 1 (
        echo [错误] 下载失败！请检查:
        echo   1. 版本号是否正确: %VERSION%
        echo   2. 网络连接是否正常
        echo   3. 下载地址: %DOWNLOAD_URL%
        goto :end
    )
)

if not exist "%TEMP_FILE%" (
    echo [错误] 下载失败，文件未生成。
    goto :end
)

for %%A in ("%TEMP_FILE%") do set "FILE_SIZE=%%~zA"
if "!FILE_SIZE!"=="0" (
    echo [错误] 下载的文件大小为 0，下载可能不完整。
    del "%TEMP_FILE%" >nul 2>&1
    goto :end
)

REM ===== 移动文件到哈希目录 =====
echo.
echo 下载完成，正在移动文件...
echo   源: %TEMP_FILE%
echo   目标: %TARGET_FILE%
echo.

move /Y "%TEMP_FILE%" "%TARGET_FILE%" >nul

if errorlevel 1 (
    echo [错误] 文件移动失败！
    echo [提示] 临时文件仍在: %TEMP_FILE%
    echo        请手动移动到: %HASH_DIR%
    goto :end
)


REM ===== 长路径支持检测 (解压含深层目录需要) =====
echo 正在检测系统长路径支持(MAX_PATH=260)...
set "LP_VALUE=0"
for /f "tokens=3" %%R in ('REG QUERY "HKLM\SYSTEM\CurrentControlSet\Control\FileSystem" /v "LongPathsEnabled" 2^>nul') do set "LP_VALUE=%%R"
if not "%LP_VALUE%"=="0x1" (
    echo [提示] 系统未开启长路径支持, 解压含深层目录的 Gradle 版本可能失败。
    echo        正在尝试开启长路径支持...
    REG ADD "HKLM\SYSTEM\CurrentControlSet\Control\FileSystem" /v "LongPathsEnabled" /t REG_DWORD /d 1 /f >nul 2>&1
    if errorlevel 1 (
        echo [提示] 普通权限无法修改注册表, 尝试以管理员身份开启...
        powershell -NoProfile -Command "Start-Process cmd -ArgumentList '/c REG ADD HKLM\SYSTEM\CurrentControlSet\Control\FileSystem /v LongPathsEnabled /t REG_DWORD /d 1 /f' -Verb RunAs -Wait"
        set "LP_VALUE=0"
        for /f "tokens=3" %%R in ('REG QUERY "HKLM\SYSTEM\CurrentControlSet\Control\FileSystem" /v "LongPathsEnabled" 2^>nul') do set "LP_VALUE=%%R"
    )
    if "%LP_VALUE%"=="0x1" (
        echo [成功] 已开启长路径支持, 继续解压。
    ) else (
        echo [警告] 长路径仍未开启, 解压可能失败。
        echo         如需确保成功, 请右键本脚本以管理员身份运行。
        set "CONTINUE_LP="
        set /p "CONTINUE_LP=仍要继续解压？ (Y/N): "
        if /i not "!CONTINUE_LP!"=="Y" goto :end
    )
)
echo.

REM ===== 解压文件 (带进度条 + 创建 .ok) =====
echo.
echo 正在解压文件...
echo.

set "GRADLE_ZIP_PATH=%TARGET_FILE%"
set "GRADLE_HASH_DIR=%HASH_DIR%"
set "GRADLE_PROGRESS=解压进度:"
powershell -NoProfile -EncodedCommand CgAkAEUAcgByAG8AcgBBAGMAdABpAG8AbgBQAHIAZQBmAGUAcgBlAG4AYwBlACAAPQAgACcAUwB0AG8AcAAnAAoAdAByAHkAIAB7AAoAIAAgACAAIABBAGQAZAAtAFQAeQBwAGUAIAAtAEEAcwBzAGUAbQBiAGwAeQBOAGEAbQBlACAAUwB5AHMAdABlAG0ALgBJAE8ALgBDAG8AbQBwAHIAZQBzAHMAaQBvAG4ALgBGAGkAbABlAFMAeQBzAHQAZQBtAAoAIAAgACAAIAAkAHoAaQBwAFAAYQB0AGgAIAA9ACAAJABlAG4AdgA6AEcAUgBBAEQATABFAF8AWgBJAFAAXwBQAEEAVABIAAoAIAAgACAAIAAkAGQAZQBzAHQARABpAHIAIAA9ACAAJABlAG4AdgA6AEcAUgBBAEQATABFAF8ASABBAFMASABfAEQASQBSAAoAIAAgACAAIAAkAHAAcgBvAGcAcgBlAHMAcwBMAGEAYgBlAGwAIAA9ACAAJABlAG4AdgA6AEcAUgBBAEQATABFAF8AUABSAE8ARwBSAEUAUwBTAAoAIAAgACAAIAAkAHoAaQBwACAAPQAgAFsAUwB5AHMAdABlAG0ALgBJAE8ALgBDAG8AbQBwAHIAZQBzAHMAaQBvAG4ALgBaAGkAcABGAGkAbABlAF0AOgA6AE8AcABlAG4AUgBlAGEAZAAoACQAegBpAHAAUABhAHQAaAApAAoAIAAgACAAIAAkAHQAbwB0AGEAbAAgAD0AIAAkAHoAaQBwAC4ARQBuAHQAcgBpAGUAcwAuAEMAbwB1AG4AdAAKACAAIAAgACAAJABpACAAPQAgADAACgAgACAAIAAgAGYAbwByAGUAYQBjAGgAIAAoACQAZQBuAHQAcgB5ACAAaQBuACAAJAB6AGkAcAAuAEUAbgB0AHIAaQBlAHMAKQAgAHsACgAgACAAIAAgACAAIAAgACAAJABpACsAKwAKACAAIAAgACAAIAAgACAAIAAkAG4AYQBtAGUAIAA9ACAAJABlAG4AdAByAHkALgBGAHUAbABsAE4AYQBtAGUALgBSAGUAcABsAGEAYwBlACgAJwAvACcALAAgACcAXAAnACkACgAgACAAIAAgACAAIAAgACAAJABkAGUAcwB0AFAAYQB0AGgAIAA9ACAASgBvAGkAbgAtAFAAYQB0AGgAIAAkAGQAZQBzAHQARABpAHIAIAAkAG4AYQBtAGUACgAgACAAIAAgACAAIAAgACAAJABkAGkAcgAgAD0AIABTAHAAbABpAHQALQBQAGEAdABoACAALQBQAGEAcgBlAG4AdAAgACQAZABlAHMAdABQAGEAdABoAAoAIAAgACAAIAAgACAAIAAgAGkAZgAgACgAJABkAGkAcgAgAC0AYQBuAGQAIAAhACgAVABlAHMAdAAtAFAAYQB0AGgAIAAkAGQAaQByACkAKQAgAHsAIABOAGUAdwAtAEkAdABlAG0AIAAtAEkAdABlAG0AVAB5AHAAZQAgAEQAaQByAGUAYwB0AG8AcgB5ACAALQBQAGEAdABoACAAJABkAGkAcgAgAC0ARgBvAHIAYwBlACAAfAAgAE8AdQB0AC0ATgB1AGwAbAAgAH0ACgAgACAAIAAgACAAIAAgACAAaQBmACAAKAAtAG4AbwB0ACAAJABuAGEAbQBlAC4ARQBuAGQAcwBXAGkAdABoACgAJwBcACcAKQApACAAewAKACAAIAAgACAAIAAgACAAIAAgACAAIAAgAFsAUwB5AHMAdABlAG0ALgBJAE8ALgBDAG8AbQBwAHIAZQBzAHMAaQBvAG4ALgBaAGkAcABGAGkAbABlAEUAeAB0AGUAbgBzAGkAbwBuAHMAXQA6ADoARQB4AHQAcgBhAGMAdABUAG8ARgBpAGwAZQAoACQAZQBuAHQAcgB5ACwAIAAkAGQAZQBzAHQAUABhAHQAaAAsACAAJAB0AHIAdQBlACkACgAgACAAIAAgACAAIAAgACAAfQAKACAAIAAgACAAIAAgACAAIAAkAHAAYwB0ACAAPQAgAFsAbQBhAHQAaABdADoAOgBGAGwAbwBvAHIAKAAkAGkAIAAqACAAMQAwADAAIAAvACAAJAB0AG8AdABhAGwAKQAKACAAIAAgACAAIAAgACAAIAAkAGYAaQBsAGwAZQBkACAAPQAgAFsAbQBhAHQAaABdADoAOgBGAGwAbwBvAHIAKAAkAHAAYwB0ACAALwAgADIAKQAKACAAIAAgACAAIAAgACAAIAAkAGIAYQByACAAPQAgACgAJwA9ACcAIAAqACAAJABmAGkAbABsAGUAZAApACAAKwAgACgAJwAgACcAIAAqACAAKAA1ADAAIAAtACAAJABmAGkAbABsAGUAZAApACkACgAgACAAIAAgACAAIAAgACAAVwByAGkAdABlAC0ASABvAHMAdAAgAC0ATgBvAE4AZQB3AGwAaQBuAGUAIAAoACIAYAByACAAIAB7ADAAfQAgAHsAMQB9ACUAIAAgAFsAewAyAH0AXQAgACAAewAzAH0ALwB7ADQAfQAgACAAIAAiACAALQBmACAAJABwAHIAbwBnAHIAZQBzAHMATABhAGIAZQBsACwAIAAkAHAAYwB0ACwAIAAkAGIAYQByACwAIAAkAGkALAAgACQAdABvAHQAYQBsACkACgAgACAAIAAgAH0ACgAgACAAIAAgACQAegBpAHAALgBEAGkAcwBwAG8AcwBlACgAKQAKACAAIAAgACAAVwByAGkAdABlAC0ASABvAHMAdAAgACIAIgAKACAAIAAgACAAJABvAGsAUABhAHQAaAAgAD0AIABKAG8AaQBuAC0AUABhAHQAaAAgACQAZABlAHMAdABEAGkAcgAgACIALgBvAGsAIgAKACAAIAAgACAATgBlAHcALQBJAHQAZQBtACAALQBJAHQAZQBtAFQAeQBwAGUAIABGAGkAbABlACAALQBQAGEAdABoACAAJABvAGsAUABhAHQAaAAgAC0ARgBvAHIAYwBlACAAfAAgAE8AdQB0AC0ATgB1AGwAbAAKACAAIAAgACAAZQB4AGkAdAAgADAACgB9ACAAYwBhAHQAYwBoACAAewAKACAAIAAgACAAVwByAGkAdABlAC0ASABvAHMAdAAgACIAIgAKACAAIAAgACAAVwByAGkAdABlAC0ASABvAHMAdAAgACQAXwAuAEUAeABjAGUAcAB0AGkAbwBuAC4ATQBlAHMAcwBhAGcAZQAKACAAIAAgACAAZQB4AGkAdAAgADEACgB9AAoA

if errorlevel 1 (
    echo.
    echo [错误] 解压失败！
    echo [提示] 请手动解压: %TARGET_FILE%
    echo        解压到: %HASH_DIR%
    echo        解压后在此目录创建空文件: .ok
    goto :show_result
)

echo.
echo [成功] 解压完成

:show_result
set /a "FILE_SIZE_MB=FILE_SIZE/1024/1024"

echo.
echo ============================================
echo           全部完成！
echo ============================================
echo  ZIP 文件:  %TARGET_FILE%
echo  文件大小:  !FILE_SIZE_MB! MB
echo  哈希目录:  %HASH_DIR%
echo  .ok 标记:  %HASH_DIR%\.ok
echo.
echo  Gradle wrapper 会自动识别此目录, 无需额外配置。
echo ============================================
echo.

:end
pause
endlocal
