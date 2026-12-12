@echo off
chcp 65001 >nul
cd /d "%~dp0"

echo ========================================================
echo   FSH FUJIHENG 官网一键编译与同步上线 (GitHub -> Cloudflare)
echo ========================================================
echo.

echo [1/3] 正在编译全站 405 页...
powershell -ExecutionPolicy Bypass -File "%~dp0build.ps1"
if errorlevel 1 (
    echo [错误] 编译失败，请检查日志。
    pause
    exit /b 1
)

echo.
echo [2/3] 正在打包变更并提交到本地 Git...
set "GIT_EXE=git"
if exist "D:\反重力\tools\git\cmd\git.exe" set "GIT_EXE=D:\反重力\tools\git\cmd\git.exe"
if exist "C:\Program Files\Git\cmd\git.exe" set "GIT_EXE=C:\Program Files\Git\cmd\git.exe"

"%GIT_EXE%" add -A
for /f "tokens=1-3 delims=/ " %%a in ('date /t') do set DT=%%a-%%b-%%c
for /f "tokens=1-2 delims=: " %%a in ('time /t') do set TM=%%a-%%b
"%GIT_EXE%" commit -m "Update site %DT% %TM%"

echo.
echo [3/3] 正在推送到 GitHub (Cloudflare Pages 将在 30 秒内自动更新全球节点)...
"%GIT_EXE%" push -u origin main
if errorlevel 1 (
    echo.
    echo [提示] 推送失败：请检查网络或确认已完成 GitHub 远程仓库绑定。
    pause
    exit /b 1
)

echo.
echo ========================================================
echo   同步成功！约 30 秒后刷新 https://fujihengpower.com 即可看到最新内容
echo ========================================================
pause
