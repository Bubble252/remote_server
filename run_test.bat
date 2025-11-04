@echo off
REM run_test.bat - Windows 快速测试启动脚本

echo ==========================================
echo   双线程架构快速测试
echo ==========================================
echo.

REM 检查 Python
where python >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo ❌ Python 未安装
    pause
    exit /b 1
)

echo 选择测试方式：
echo 1) 自动化测试（所有组件一起运行）
echo 2) 手动测试（需要在3个cmd窗口分别运行）
echo 3) 安装依赖
echo.
set /p choice=请选择 (1/2/3): 

if "%choice%"=="1" (
    echo.
    echo 🚀 启动自动化测试...
    python test_system.py
) else if "%choice%"=="2" (
    echo.
    echo 📋 手动测试步骤：
    echo.
    echo 请打开 3 个 cmd 窗口，分别运行以下命令：
    echo.
    echo 窗口 1:
    echo   cd %CD%
    echo   python C_new.py
    echo.
    echo 窗口 2:
    echo   cd %CD%
    echo   python B.py
    echo.
    echo 窗口 3:
    echo   cd %CD%
    echo   python A_new.py
    echo.
    echo ⚠️  注意：必须按顺序启动（C → B → A）
    echo.
) else if "%choice%"=="3" (
    echo.
    echo 📦 安装依赖...
    pip install pyzmq numpy
    echo.
    echo ✅ 依赖安装完成
    echo.
) else (
    echo ❌ 无效选择
)

pause
