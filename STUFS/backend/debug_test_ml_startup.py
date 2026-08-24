import logging
from fastapi.testclient import TestClient
from app.main import app

logging.basicConfig(level=logging.DEBUG)
print('module app', app)
print('ml_engine loaded before client', app.__dict__.get('ml_engine_loaded', 'n/a'))
with TestClient(app) as client:
    print('during client')
    resp = client.get('/health')
    print('health', resp.status_code, resp.json())
    resp2 = client.get('/api/v1/safety/diseases')
    print('diseases', resp2.status_code, resp2.text)
