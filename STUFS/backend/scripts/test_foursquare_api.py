#!/usr/bin/env python3
"""Simple Foursquare API validation script.

Runs three checks:
 1) Search using Authorization: <KEY>
 2) Search using Authorization: Bearer <KEY>
 3) If search returns a place, fetch details for that fsq_id

Place this in backend/scripts and run with the project's Python environment.
"""
import sys
from pathlib import Path

# Ensure backend root is on sys.path so `app` package imports work when
# running this script from scripts/ or other working directories.
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from app.core.config import settings
import requests
import json

def print_chunk(label, text):
    print(f"--- {label} ---")
    print(text)
    print()

def main():
    key = settings.FOURSQUARE_API_KEY.strip()
    if not key:
        print('No FOURSQUARE_API_KEY loaded')
        return

    params = {"query": "restaurants", "near": "Karachi, Pakistan", "limit": 3}
    url_search = "https://places-api.foursquare.com/places/search"
    headers_raw = {
        "Authorization": key,
        "Accept": "application/json",
        "X-Places-Api-Version": "2025-06-17",
    }
    headers_bearer = {
        "Authorization": f"Bearer {key}",
        "Accept": "application/json",
        "X-Places-Api-Version": "2025-06-17",
    }

    for name, headers in [("raw", headers_raw), ("bearer", headers_bearer)]:
        try:
            r = requests.get(url_search, headers=headers, params=params, timeout=15)
            print_chunk(f"search-{name} status", str(r.status_code))
            try:
                j = r.json()
                print_chunk(f"search-{name} json", json.dumps(j, indent=2)[:2000])
            except Exception:
                print_chunk(f"search-{name} text", r.text[:2000])
        except Exception as e:
            print_chunk(f"search-{name} error", repr(e))

    # Try details for first fsq_id from a successful search
    try:
        r_ok = requests.get(url_search, headers=headers_raw, params=params, timeout=10)
        if r_ok.status_code == 200:
            data = r_ok.json()
            results = data.get('results') or []
            if results:
                fsq = results[0].get('fsq_id')
                if fsq:
                    url_details = f"https://places-api.foursquare.com/places/{fsq}"
                    rdet = requests.get(
                        url_details,
                        headers=headers_raw,
                        timeout=10,
                        params={"fields":"fsq_id,name,location,geocodes,categories,website,tel,rating,stats,price,hours"},
                    )
                    print_chunk('details status', str(rdet.status_code))
                    try:
                        print_chunk('details json', json.dumps(rdet.json(), indent=2)[:4000])
                    except Exception:
                        print_chunk('details text', rdet.text[:4000])
                    return
    except Exception as e:
        print_chunk('details error', repr(e))

if __name__ == '__main__':
    main()
