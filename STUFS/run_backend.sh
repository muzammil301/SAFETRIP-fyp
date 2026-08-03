#!/bin/bash
# SafeTrip Backend Startup Script for macOS/Linux
# Usage: ./run_backend.sh

echo "Starting SafeTrip Backend..."
echo ""

# Navigate to backend directory
cd backend
export PYTHONPATH="$PWD:${PYTHONPATH}"

# Activate virtual environment if it exists
if [ -f ".venv/bin/activate" ]; then
    source .venv/bin/activate
    echo "✓ Virtual environment activated"
fi

# Install/update requirements
echo "Installing/updating requirements..."
pip install -r requirements.txt --quiet

# Start server
echo ""
echo "========================================"
echo "SafeTrip Backend Starting..."
echo "API: http://localhost:8000"
echo "Docs: http://localhost:8000/docs"
echo "Health: http://localhost:8000/health"
echo "========================================"
echo ""

python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
