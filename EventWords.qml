pragma Singleton
import QtQuick
import Quickshell

// How the parts of an event are told: its days, its repetitions and its reminders. The days are "2026-12-30".
Singleton {
    id: root
    readonly property var texts: Translations.t.googleCalendar.form
    readonly property var week: ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]

    function capital(text) {
        return text[0].toUpperCase() + text.slice(1);
    }
    // "Wed 30 Dec", with the year if it is another one.
    function day(key) {
        return capital(dayInside(key));
    }
    // The same in the middle of a sentence.
    function dayInside(key) {
        const date = GoogleCalendar.date(key);
        const isThisYear = date.getFullYear() === new Date().getFullYear();
        return Qt.locale().toString(date, isThisYear ? "ddd d MMM" : "ddd d MMM yyyy").replace(/\./g, "");
    }
    function weekday(key) {
        return week[(GoogleCalendar.date(key).getDay() + 6) % 7];
    }
    // "Monday", in the middle of a sentence.
    function weekdayName(code, format) {
        return Qt.locale().standaloneDayName((week.indexOf(code) + 1) % 7, format);
    }
    // Which one of the month: 2 for the second Tuesday. There is not always a fifth: then it is only the last one.
    function ordinal(key) {
        const number = Math.floor((Number(key.slice(8)) - 1) / 7) + 1;
        return number === 5 ? -1 : number;
    }
    function isLast(key) {
        const date = GoogleCalendar.date(key);
        return new Date(date.getFullYear(), date.getMonth(), date.getDate() + 7).getMonth() !== date.getMonth();
    }
    // Of what repeats every month: "day 30", "the second Tuesday".
    function monthly(kind, key) {
        const name = weekdayName(weekday(key), Locale.LongFormat);
        return kind === "day" ? texts.onDay.arg(Number(key.slice(8)))
            : kind === "last" || ordinal(key) === -1 ? texts.onLast.arg(name) : texts.onNth[ordinal(key) - 1].arg(name);
    }
    function joined(parts) {
        return parts.length < 2 ? parts.join("") : `${parts.slice(0, -1).join(", ")} ${texts.and} ${parts[parts.length - 1]}`;
    }
    // "Monday to Friday", "every day", "Tue and Thu".
    function days(codes) {
        const known = { "MO,TU,WE,TH,FR,SA,SU": texts.everyDay, "MO,TU,WE,TH,FR": texts.workdays, "SA,SU": texts.weekend };
        return known[codes.join()] ?? (codes.length === 1 ? texts.weekdays[week.indexOf(codes[0])] : joined(codes.map(d => weekdayName(d, Locale.ShortFormat).replace(".", ""))));
    }
    function every(rule) {
        const words = texts.every[rule.every];
        return rule.interval === 1 ? words[0] : words[1].arg(rule.interval);
    }
    function rule(rule, start, isShort) {
        if (!rule) {
            return texts.never;
        }
        if (rule.other) {
            return texts.otherRule;
        }
        const parts = [every(rule)];
        if (rule.every === "WEEKLY" && (rule.days.length > 1 || !isShort)) {
            parts.push(isShort ? joined(rule.days.map(d => weekdayName(d, Locale.ShortFormat).replace(".", ""))) : texts.onDays.arg(joined(rule.days.map(d => texts.weekdays[week.indexOf(d)]))));
        } else if (rule.every === "MONTHLY" && !isShort) {
            parts.push(monthly(rule.monthly, start));
        }
        if (!isShort) {
            parts.push(rule.until ? texts.untilDay.arg(dayInside(rule.until)) : rule.count ? texts.times.arg(rule.count) : "");
        }
        return parts.filter(part => part).join(", ");
    }
    function amount(minutes) {
        const units = [[10080, "weeks"], [1440, "days"], [60, "hours"], [1, "minutes"]];
        const [size, name] = units.find(u => minutes % u[0] === 0);
        const number = minutes / size;
        return `${number} ${texts.units[name][number === 1 ? 0 : 1]}`;
    }
    // Those of a whole day are counted from the midnight in which it starts.
    function reminder(minutes, isWhole) {
        if (isWhole && minutes > 0) {
            const days = Math.ceil(minutes / 1440);
            const at = days * 1440 - minutes;
            return `${texts.before.arg(amount(days * 1440))}, ${String(Math.floor(at / 60)).padStart(2, "0")}:${String(at % 60).padStart(2, "0")}`;
        }
        return minutes === 0 ? texts.atStart : texts.before.arg(amount(minutes));
    }
    // Several, short: "10 min and 1 h before".
    function reminders(list, isWhole) {
        const minutes = list.map(r => r.minutes).sort((a, b) => a - b).filter((m, i, all) => m !== all[i - 1]);
        return isWhole || minutes[0] === 0 ? joined(minutes.map(m => reminder(m, isWhole))) : texts.before.arg(joined(minutes.map(amount)));
    }
}
