from datetime import datetime, timedelta

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app import advisory

app = FastAPI()
app.include_router(advisory.router)
client = TestClient(app)


@pytest.fixture(autouse=True)
def isolate(monkeypatch):
    monkeypatch.setattr(advisory, "_cache", advisory.OrderedDict())
    monkeypatch.delenv("DATA_GOV_IN_API_KEY", raising=False)


def test_forecast_cache_and_expiry(monkeypatch):
    calls = []
    now = datetime.now(advisory.IST)

    def fetch(url, **params):
        calls.append(url)
        if len(calls) > 2:
            raise TimeoutError
        if "geocoding" in url:
            assert params["countryCode"] == "IN"
            return {
                "results": [
                    {
                        "country_code": "IN",
                        "name": "Salem",
                        "admin1": "Tamil Nadu",
                        "latitude": 11.65,
                        "longitude": 78.16,
                    }
                ]
            }
        assert params["timezone"] == "Asia/Kolkata"
        assert params["latitude"] == 11.65
        return {
            "daily": {
                "time": [
                    (now.date() + timedelta(days=i)).isoformat() for i in range(5)
                ],
                "temperature_2m_min": [23] * 5,
                "temperature_2m_max": [31] * 5,
                "precipitation_sum": [0] * 5,
                "precipitation_probability_max": [None] * 5,
            }
        }

    monkeypatch.setattr(advisory, "_fetch", fetch)
    url = "/advisory/weather?place=Salem"
    data = client.get(url).json()
    assert data["place"] == "Salem, Tamil Nadu"
    assert len(data["days"]) == 5 and data["days"][0]["chance"] is None
    assert not client.get(url.lower()).json()["stale"]
    assert len(calls) == 2
    saved = advisory._cache["salem"]
    saved["fetched"] = (now - timedelta(hours=1)).isoformat()
    assert client.get(url).json()["stale"]
    assert client.get("/advisory/weather?place=Chennai").status_code == 503
    saved["fetched"] = (now - timedelta(hours=25)).isoformat()
    assert client.get(url).status_code == 503


def test_unknown_and_invalid_location(monkeypatch):
    monkeypatch.setattr(advisory, "_fetch", lambda *a, **kw: {})
    assert client.get("/advisory/weather?place=Unknown").status_code == 404
    assert client.get("/advisory/weather?place=%20%20").status_code == 422


def test_market_filter_and_opt_in(monkeypatch):
    url = "/advisory/markets?state=Tamil%20Nadu&commodity=Tomato"
    assert client.get(url).json() == {"configured": False, "quotes": []}
    monkeypatch.setenv("DATA_GOV_IN_API_KEY", "private")
    row = {
        "state": "Tamil Nadu",
        "district": "Salem",
        "market": "Salem",
        "commodity": "Tomato",
        "variety": "Local",
        "arrival_date": "01/03/2025",
        "modal_price": "1200",
    }

    def fetch(url, **params):
        assert params["filters[commodity]"] == "Tomato"
        assert params["api-key"] == "private"
        return {
            "records": [
                row,
                dict(row, modal_price="NaN"),
                dict(row, commodity="Rice"),
                {},
            ]
        }

    monkeypatch.setattr(advisory, "_fetch", fetch)
    result = client.get(url)
    assert "private" not in result.text
    (quote,) = result.json()["quotes"]
    assert quote["price"] == 1200 and quote["date"] == "2025-03-01"


def test_market_error_does_not_leak_key(monkeypatch):
    monkeypatch.setenv("DATA_GOV_IN_API_KEY", "private")

    def fail(url, **params):
        raise OSError(params["api-key"])

    monkeypatch.setattr(advisory, "_fetch", fail)
    result = client.get("/advisory/markets?state=Kerala&commodity=Rice")
    assert result.status_code == 503 and "private" not in result.text
