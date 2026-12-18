import json
import math
import os
from collections import OrderedDict
from datetime import UTC, date, datetime, timedelta, timezone
from http.client import HTTPException as ProtocolError
from threading import Lock
from urllib.parse import urlencode
from urllib.request import urlopen

from fastapi import APIRouter, HTTPException, Query

router = APIRouter(prefix="/advisory", tags=["advisory"])
IST = timezone(timedelta(hours=5, minutes=30))
AGMARKNET = "https://api.data.gov.in/resource/9ef84268-d588-465a-a308-a864a43d0070"
_cache = OrderedDict()
_lock = Lock()
_errors = (
    OSError,
    ProtocolError,
    ValueError,
    KeyError,
    IndexError,
    TypeError,
    OverflowError,
)


def _fetch(url, **params):
    with urlopen(f"{url}?{urlencode(params)}", timeout=4) as response:
        payload = json.loads(response.read(512_000))
    if not isinstance(payload, dict) or payload.get("error"):
        raise ValueError
    return payload


def _number(value, low, high):
    n = float(value)
    if not math.isfinite(n) or not low <= n <= high:
        raise ValueError
    return n


def _text(value):
    if not isinstance(value, str) or not value.strip():
        raise ValueError
    return value.strip()


def _forecast(place):
    search = _fetch(
        "https://geocoding-api.open-meteo.com/v1/search",
        name=place,
        countryCode="IN",
        count=1,
    )
    if not search.get("results"):
        raise HTTPException(404, "Try a nearby Indian town")
    match = search["results"][0]
    if not isinstance(match, dict) or match["country_code"] != "IN":
        raise ValueError
    label = ", ".join(
        dict.fromkeys(
            _text(match[k])
            for k in ("name", "admin2", "admin1")
            if k == "name" or match.get(k)
        )
    )
    daily = _fetch(
        "https://api.open-meteo.com/v1/forecast",
        latitude=_number(match["latitude"], -90, 90),
        longitude=_number(match["longitude"], -180, 180),
        timezone="Asia/Kolkata",
        forecast_days=5,
        daily="temperature_2m_min,temperature_2m_max,precipitation_sum,precipitation_probability_max",
    )["daily"]
    days = []
    for i in range(5):
        low = _number(daily["temperature_2m_min"][i], -100, 80)
        chance = daily["precipitation_probability_max"][i]
        days.append(
            {
                "date": date.fromisoformat(daily["time"][i]).isoformat(),
                "low": low,
                "high": _number(daily["temperature_2m_max"][i], low, 80),
                "mm": _number(daily["precipitation_sum"][i], 0, 5000),
                "chance": None if chance is None else _number(chance, 0, 100),
            }
        )
    return {"place": label, "days": days, "fetched": datetime.now(UTC).isoformat()}


@router.get("/weather")
def weather(place: str = Query(min_length=2, max_length=80)):
    place = place.strip()
    if len(place) < 2:
        raise HTTPException(422, "Enter a town")
    key = place.casefold()
    with _lock:
        saved = _cache.get(key)
    if saved:
        age = datetime.now(UTC) - datetime.fromisoformat(saved["fetched"])
        if (
            age < timedelta(minutes=30)
            and saved["days"][0]["date"] == datetime.now(IST).date().isoformat()
        ):
            return dict(saved, stale=False)
    try:
        result = _forecast(place)
    except _errors:
        if saved and age < timedelta(hours=24):
            return dict(saved, stale=True)
        raise HTTPException(503, "Forecast unavailable") from None
    with _lock:
        _cache[key] = result
        _cache.move_to_end(key)
        if len(_cache) > 256:
            _cache.popitem(last=False)
    return dict(result, stale=False)


@router.get("/markets")
def markets(
    state: str = Query(min_length=2, max_length=60),
    commodity: str = Query(min_length=2, max_length=80),
):
    key = os.getenv("DATA_GOV_IN_API_KEY", "").strip()
    if not key:
        return {"configured": False, "quotes": []}
    try:
        data = _fetch(
            AGMARKNET,
            **{
                "api-key": key,
                "format": "json",
                "limit": 100,
                "filters[state]": _text(state),
                "filters[commodity]": _text(commodity),
            },
        )
        if not isinstance(data["records"], list):
            raise TypeError
    except _errors:
        raise HTTPException(503, "Market feed unavailable") from None
    quotes = []
    for row in data["records"]:
        try:
            if (
                _text(row["state"]).casefold() != state.strip().casefold()
                or _text(row["commodity"]).casefold() != commodity.strip().casefold()
            ):
                continue
            quotes.append(
                {
                    "market": _text(row["market"]),
                    "district": _text(row["district"]),
                    "variety": _text(row["variety"]),
                    "date": datetime.strptime(row["arrival_date"], "%d/%m/%Y")
                    .date()
                    .isoformat(),
                    "price": _number(row["modal_price"], 0.01, 1e9),
                }
            )
        except (KeyError, ValueError, TypeError, OverflowError):
            continue
    quotes.sort(key=lambda q: q["date"], reverse=True)
    return {"configured": True, "quotes": quotes}
