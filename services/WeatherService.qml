pragma Singleton

import QtQuick
import Quickshell
import "WeatherApi.js" as Api

// Open-Meteo weather + 5-day forecast. Never runs IP lookup unless weatherAutoLocation is true.
// Fetches only on demand (when CalendarMenu opens and cache is > 30 min old, or on manual refresh).
Singleton {
    id: root

    readonly property var o: ConfigService.options
    readonly property string manualLocation: String(o.weatherLocation ?? "").trim()
    readonly property bool autoLocation: !!o.weatherAutoLocation
    readonly property string unit: String(o.weatherUnit ?? "C").toUpperCase() === "F" ? "F" : "C"
    readonly property bool configured: manualLocation !== "" || autoLocation
    readonly property string cfgKey: (manualLocation !== "" ? "m:" + manualLocation : autoLocation ? "auto" : "off") + "|" + unit

    readonly property bool ready: _ready
    readonly property bool loading: _loading
    readonly property string error: _error
    readonly property int temp: _temp
    readonly property string icon: _icon
    readonly property string label: _label
    readonly property string locationName: _locationName
    readonly property var days: _days

    property bool _ready: false
    property bool _loading: false
    property string _error: ""
    property int _temp: 0
    property string _icon: "weather-cloud"
    property string _label: ""
    property string _locationName: ""
    property var _days: []

    property int _reqId: 0
    property real _fetchedAt: 0
    property string _fetchedKey: ""
    property string _coordKey: ""
    property real _lat: 0
    property real _lon: 0
    property string _place: ""

    onCfgKeyChanged: {
        root._reqId += 1;
        root._loading = false;
        root._error = "";
        root._fetchedAt = 0;
        root._fetchedKey = "";
        root._coordKey = "";
        if (!root.configured) {
            root._ready = false;
            root._days = [];
            root._locationName = "";
        }
    }

    function ensureFresh() {
        if (!root.configured || root._loading)
            return;
        const stale = !root._ready || root._fetchedKey !== root.cfgKey || (Date.now() - root._fetchedAt) > 1800000;
        if (stale)
            root.refresh();
    }

    function refresh() {
        if (!root.configured)
            return;
        const reqId = ++root._reqId;
        root._loading = true;
        root._error = "";
        const locKey = root.manualLocation !== "" ? "m:" + root.manualLocation : "auto";
        if (root._coordKey === locKey && root._place !== "") {
            root._fetchForecast(reqId, root._lat, root._lon, root._place);
        } else if (root.manualLocation !== "") {
            root._geocodeManual(reqId, locKey, root.manualLocation);
        } else {
            root._locateByIp(reqId, locKey, 0);
        }
    }

    function _getJson(url, reqId, onOk, onErr) {
        const xhr = new XMLHttpRequest();
        xhr.timeout = 10000;
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE || reqId !== root._reqId)
                return;
            if (xhr.status >= 200 && xhr.status < 300) {
                try {
                    onOk(JSON.parse(xhr.responseText));
                } catch (e) {
                    onErr("Invalid weather response");
                }
            } else {
                onErr(xhr.status > 0 ? "HTTP " + xhr.status : "Network unavailable");
            }
        };
        xhr.ontimeout = function() {
            if (reqId === root._reqId)
                onErr("Request timed out");
        };
        xhr.open("GET", url);
        xhr.send();
    }

    function _fail(reqId, msg) {
        if (reqId !== root._reqId)
            return;
        root._loading = false;
        root._error = msg;
    }

    function _geocodeManual(reqId, locKey, raw) {
        const parsed = Api.parseLocation(raw);
        if (parsed.city === "") {
            root._fail(reqId, "Enter a city name");
            return;
        }
        const url = "https://geocoding-api.open-meteo.com/v1/search?name="
            + encodeURIComponent(parsed.city) + "&count=10&language=en&format=json";
        root._getJson(url, reqId, data => {
            const match = Api.pickGeocodeMatch(data?.results, parsed);
            if (!match) {
                root._fail(reqId, "Location not found: " + parsed.city);
                return;
            }
            root._coordKey = locKey;
            root._lat = match.lat;
            root._lon = match.lon;
            root._place = match.name;
            root._fetchForecast(reqId, match.lat, match.lon, match.name);
        }, msg => root._fail(reqId, msg));
    }

    function _locateByIp(reqId, locKey, attempt) {
        const urls = ["https://get.geojs.io/v1/ip/geo.json", "https://ipwho.is/"];
        root._getJson(urls[attempt], reqId, data => {
            const lat = parseFloat(data?.latitude);
            const lon = parseFloat(data?.longitude);
            if (!isFinite(lat) || !isFinite(lon) || data?.success === false) {
                if (attempt + 1 < urls.length)
                    root._locateByIp(reqId, locKey, attempt + 1);
                else
                    root._fail(reqId, "Could not detect location");
                return;
            }
            const place = String(data?.city || data?.region || data?.country || "Local");
            root._coordKey = locKey;
            root._lat = lat;
            root._lon = lon;
            root._place = place;
            root._fetchForecast(reqId, lat, lon, place);
        }, msg => {
            if (attempt + 1 < urls.length)
                root._locateByIp(reqId, locKey, attempt + 1);
            else
                root._fail(reqId, msg);
        });
    }

    function _fetchForecast(reqId, lat, lon, place) {
        const tUnit = root.unit === "F" ? "fahrenheit" : "celsius";
        const url = "https://api.open-meteo.com/v1/forecast?latitude=" + lat.toFixed(4)
            + "&longitude=" + lon.toFixed(4)
            + "&current=temperature_2m,weather_code,is_day"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min"
            + "&timezone=auto&forecast_days=5&temperature_unit=" + tUnit;
        root._getJson(url, reqId, data => {
            const f = Api.parseForecast(data, place);
            if (!f) {
                root._fail(reqId, "Incomplete weather data");
                return;
            }
            root._temp = f.temp;
            root._icon = f.icon;
            root._label = f.label;
            root._locationName = f.location;
            root._days = f.days;
            root._ready = true;
            root._loading = false;
            root._error = "";
            root._fetchedAt = Date.now();
            root._fetchedKey = root.cfgKey;
        }, msg => root._fail(reqId, msg));
    }
}
