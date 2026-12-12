@echo off
chcp 65001 >nul
echo 正在启动 FUJIHENG 产品与 SEO 管理后台 (http://localhost:8851/)...
start "" powershell -NoExit -ExecutionPolicy Bypass -File "D:\反重力\fujiheng-prod\admin-server.ps1"
timeout /t 2 >nul
start "" "http://localhost:8851/"
