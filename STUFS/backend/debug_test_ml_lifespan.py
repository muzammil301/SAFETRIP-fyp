import logging
from app.main import app
from app.ml.engine import ml_engine
from fastapi.testclient import TestClient

logging.basicConfig(level=logging.DEBUG)
print('app has lifespan attr?', hasattr(app, 'lifespan'))
print('app.lifespan', app.lifespan)
print('ml_engine loaded before', ml_engine._loaded)
with TestClient(app) as client:
    print('inside TestClient')
    print('ml_engine loaded inside', ml_engine._loaded)
    resp = client.get('/health')
    print('health', resp.status_code, resp.json())
    resp2 = client.get('/api/v1/safety/diseases')
    print('diseases', resp2.status_code, resp2.text)
print('ml_engine loaded after', ml_engine._loaded)
