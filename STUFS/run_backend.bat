@echo off
REM SafeTrip Backend Startup Script for Windows
REM Usage: .\run_backend.bat

echo Starting SafeTrip Backend...
echo.

REM Check if Python is available
where python >nul 2>nul
if %ERRORLEVEL% neq 0 (
    echo Error: Python not found. Please:
    echo 1. Install Python from https://www.python.org/
    echo 2. OR use: py -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
    exit /b 1
)

cd backend
set "PYTHONPATH=%CD%;%PYTHONPATH%"

REM Activate virtual environment if it exists
if exist .venv\Scripts\activate.bat (
    call .venv\Scripts\activate.bat
)

REM Install requirements
echo Installing/updating requirements...
pip install -r requirements.txt --quiet

REM Start server
echo.
echo ========================================
echo SafeTrip Backend Starting...
echo API: http://localhost:8000
echo Docs: http://localhost:8000/docs
echo ========================================
echo.

python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000

pause
