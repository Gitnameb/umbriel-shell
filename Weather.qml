pragma Singleton
import QtQuick
import Quickshell

// The weather, from Open-Meteo: free and without an account. It only asks once there is a place, which is chosen in the settings.
Singleton {
    id: root
    // { name, region, latitude, longitude }, or null.
    readonly property var place: Settings.weatherPlace?.name ? Settings.weatherPlace : null
    readonly property bool isOn: place !== null
    // As it comes: { utc_offset_seconds, current, hourly, daily }, for one place.
    property var forecast: null
    // The quality of the air, which is another question: { hourly: { time, us_aqi } }, or null.
    property var air: null
    // In milliseconds.
    property real updated: 0
    property real tried: 0
    property bool isBusy: false
    property bool hasFailed: false
    readonly property real age: Math.max(0, clock.date.getTime() - updated)
    // What it was like some hours ago says nothing of now.
    readonly property bool isFresh: forecast !== null && age < 2 * 3600 * 1000
    readonly property string units: Settings.weatherInFahrenheit ? "fahrenheit" : "celsius"

    // To see how each weather looks, by turning the wheel over the one of the bar. Only today's icon and name change. It is
    // not saved and does not last, for nobody to take it for the real one days later.
    property bool isDemo: false
    property int demoIndex: 0
    // [code, isDay], in the order of the table of codes. Only the clear skies change at night.
    readonly property var demos: [].concat(...Object.keys(glyphs).map(code => code <= 2 ? [[code, 1], [code, 0]] : [[code, 1]]))
    // Its code and whether it is day, or null for the real one.
    readonly property var demo: isDemo ? demos[demoIndex] : null
    onIsDemoChanged: {
        demoIndex = Math.max(0, demos.findIndex(entry => Number(entry[0]) === forecast?.current.weather_code && entry[1] === forecast?.current.is_day));
        isDemo ? demoEnd.restart() : demoEnd.stop();
    }
    function moveDemo(step) {
        demoIndex = (demoIndex + step + demos.length) % demos.length;
        demoEnd.restart();
    }
    Timer { id: demoEnd; interval: 3600 * 1000; onTriggered: root.isDemo = false }

    // The hour there, which may not be the one here: "2026-12-29T15".
    readonly property string hour: forecast && clock.date.getTime() > 0 ? new Date(clock.date.getTime() + forecast.utc_offset_seconds * 1000).toISOString().slice(0, 13) : ""
    readonly property string today: hour.slice(0, 10)
    // { temperature, feels, humidity, wind, glyph, text }, or null.
    readonly property var now: {
        if (!isFresh) {
            return null;
        }
        const c = forecast.current;
        return { temperature: c.temperature_2m, feels: c.apparent_temperature, humidity: c.relative_humidity_2m, wind: c.wind_speed_10m,
            glyph: glyph(demo?.[0] ?? c.weather_code, demo?.[1] ?? c.is_day), text: text(demo?.[0] ?? c.weather_code) };
    }
    // [{ time, code, isDay, temperature, humidity, wind, glyph }], of all the days.
    readonly property var hours: {
        const h = forecast?.hourly;
        return !h ? [] : h.time.map((time, i) => ({ time: time, code: h.weather_code[i], isDay: h.is_day[i], temperature: h.temperature_2m[i], humidity: h.relative_humidity_2m[i], wind: h.wind_speed_10m[i],
            glyph: glyph(h.weather_code[i], h.is_day[i]) })).filter(entry => entry.temperature !== null);
    }
    // [{ day, low, high, rain, uv, sunrise, sunset, glyph, text }], from today on.
    readonly property var days: {
        const d = forecast?.daily;
        const code = i => demo && d.time[i] === today ? demo[0] : d.weather_code[i];
        return !d ? [] : d.time.map((day, i) => ({ day: day, low: d.temperature_2m_min[i], high: d.temperature_2m_max[i], rain: d.precipitation_probability_max[i], uv: d.uv_index_max?.[i] ?? null,
            sunrise: d.sunrise[i].slice(11), sunset: d.sunset[i].slice(11), glyph: glyph(code(i), 1), text: text(code(i)) }))
            .filter(entry => entry.day >= today && entry.high !== null && entry.low !== null);
    }
    function on(date) {
        // Not formatDate(), as in GoogleCalendar.key().
        const day = Qt.formatDateTime(date, "yyyy-MM-dd");
        return days.find(entry => entry.day === day) ?? null;
    }

    // [{ glyph, temperature, isOver }] of the morning, the afternoon and the night. As in the whole day, the icon is that of the
    // worst of its hours, for some rain not to be missed; the temperature is that of its middle.
    function parts(day) {
        return [6, 12, 18].map(start => {
            const all = hours.filter(entry => entry.time.startsWith(day) && Number(entry.time.slice(11, 13)) >= start && Number(entry.time.slice(11, 13)) < start + 6);
            const middle = all.find(entry => Number(entry.time.slice(11, 13)) === start + 3);
            return middle ? { glyph: glyph(Math.max(...all.map(entry => entry.code)), middle.isDay), temperature: middle.temperature,
                isOver: day === today && Number(hour.slice(11)) >= start + 6 } : null;
        });
    }
    // The index of the United States, from 0 to 500: now, or the worst of another day. null if it is not known.
    function airOn(day) {
        const h = air?.hourly;
        const all = !h ? [] : h.us_aqi.filter((value, i) => value !== null && (day === today ? h.time[i].slice(0, 13) === hour : h.time[i].startsWith(day)));
        return all.length > 0 ? Math.max(...all) : null;
    }

    // The codes are those of the World Meteorological Organization.
    // Each kind has drops or flakes of its own: the more, the stronger, and with a clear cloud behind the dark one if it comes and goes.
    readonly property var glyphs: ({ 0: "sun", 1: "mostly", 2: "partly", 3: "cloud", 45: "fog", 48: "fog-frost", 51: "drizzle-light", 53: "drizzle", 55: "drizzle-dense", 56: "drizzle-light-frozen", 57: "drizzle-dense-frozen",
        61: "rain-light", 63: "rain", 65: "rain-heavy", 66: "rain-light-frozen", 67: "rain-heavy-frozen", 71: "snow-light", 73: "snow", 75: "snow-heavy", 77: "snow-grains",
        80: "showers-light", 81: "showers", 82: "showers-heavy", 85: "snow-showers-light", 86: "snow-showers", 95: "storm", 96: "hail", 97: "storm-heavy", 99: "hail-heavy" })
    function glyph(code, isDay) {
        const name = glyphs[code] ?? "cloud";
        return `weather-${isDay ? name : { sun: "moon", mostly: "mostly-night", partly: "partly-night" }[name] ?? name}`;
    }
    function text(code) {
        return Translations.t.weather.codes[code] ?? "";
    }
    function degrees(value) {
        // Without "-0".
        return `${Math.round(value) || 0}°`;
    }
    function speed(value) {
        return `${Math.round(value)} ${Settings.weatherInFahrenheit ? "mph" : "km/h"}`;
    }

    // Without an answer it would wait forever. done(null) is that there was none.
    function ask(address, done) {
        const request = new XMLHttpRequest();
        const limit = limitComponent.createObject(root);
        let isDone = false;
        const finish = answer => {
            if (!isDone) {
                isDone = true;
                limit.destroy();
                done(answer);
            }
        };
        limit.triggered.connect(() => {
            finish(null);
            request.abort();
        });
        request.onreadystatechange = () => {
            if (request.readyState === XMLHttpRequest.DONE) {
                let answer = null;
                try {
                    answer = request.status === 200 ? JSON.parse(request.responseText) : null;
                } catch (error) {
                    // Not what was asked for, such as the page of a hotel to log in to its network.
                }
                finish(answer);
            }
        };
        request.open("GET", address);
        request.send();
    }
    Component { id: limitComponent; Timer { interval: 15000; running: true } }

    // To try it without the real one.
    readonly property string host: Quickshell.env("WEATHER_HOST") ?? ""
    // Each question has its number, not to take the answer of one that no longer matters.
    property int question: 0
    function update() {
        if (!isOn) {
            return;
        }
        const own = ++question;
        isBusy = true;
        tried = Date.now();
        ask(`${host || "https://api.open-meteo.com"}/v1/forecast?latitude=${place.latitude}&longitude=${place.longitude}`
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,is_day,weather_code,wind_speed_10m"
            + "&hourly=temperature_2m,relative_humidity_2m,is_day,weather_code,wind_speed_10m"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,uv_index_max,sunrise,sunset"
            + `&timezone=auto&forecast_days=7&temperature_unit=${units}&wind_speed_unit=${Settings.weatherInFahrenheit ? "mph" : "kmh"}`, answer => {
            if (own !== question) {
                return;
            }
            isBusy = false;
            hasFailed = !(answer?.current && answer.hourly && answer.daily);
            if (!hasFailed) {
                forecast = answer;
                updated = Date.now();
            }
        });
        // Without it, the rest is the same.
        ask(`${host || "https://air-quality-api.open-meteo.com"}/v1/air-quality?latitude=${place.latitude}&longitude=${place.longitude}&hourly=us_aqi&timezone=auto&forecast_days=7`, answer => {
            if (own === question && answer?.hourly?.us_aqi) {
                air = answer;
            }
        });
    }
    // done([{ name, region, latitude, longitude }]), or null if it could not be asked.
    function search(name, done) {
        ask(`${host || "https://geocoding-api.open-meteo.com"}/v1/search?name=${encodeURIComponent(name)}&count=8&language=${Qt.locale().name.slice(0, 2)}&format=json`,
            answer => done(answer ? (answer.results ?? []).map(place => ({ name: place.name, region: [place.admin1, place.country].filter(part => part && part !== place.name).join(", "),
                latitude: place.latitude, longitude: place.longitude, zone: place.timezone })) : null));
    }

    function restart() {
        question++;
        isBusy = false;
        hasFailed = false;
        forecast = null;
        air = null;
        updated = 0;
        update();
    }
    // The name alone would not do: there are many with the same.
    readonly property string subject: Settings.isLoaded && isOn ? `${place.latitude} ${place.longitude} ${units}` : ""
    onSubjectChanged: restart()

    // By the clock and not with a timer of half an hour, which would not count while the computer sleeps.
    SystemClock {
        id: clock
        enabled: root.isOn
        precision: SystemClock.Minutes
        onDateChanged: {
            // The first time is not its business. When logging in, the network may still be starting.
            const wait = !root.hasFailed ? 30 : root.forecast ? 5 : 1;
            if (root.tried > 0 && root.isOn && !root.isBusy && date.getTime() - root.tried > wait * 60 * 1000 - 5000) {
                root.update();
            }
        }
    }
}
