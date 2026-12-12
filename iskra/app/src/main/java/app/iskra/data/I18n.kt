package app.iskra.data

import kotlinx.serialization.Serializable
import kotlin.math.abs
import kotlin.math.roundToLong

/** Languages of the interface. Ukrainian is the default. */
@Serializable
enum class Lang(val code: String, val native: String, val flag: String) {
    UK("uk", "Українська", "🇺🇦"),
    RU("ru", "Русский", "🇷🇺"),
    EN("en", "English", "🇬🇧"),
}

object I18n {
    /**
     * Where the current language is read from. The app points it at Compose state, so every
     * screen that printed a text recomposes when the language changes.
     */
    @Volatile var source: () -> Lang = { Lang.UK }
    val lang: Lang get() = source()
}

/** The same text in Ukrainian, Russian and English; [s] is the one for the current language. */
class L(val uk: String, val ru: String, val en: String) {
    val s: String get() = when (I18n.lang) {
        Lang.UK -> uk
        Lang.RU -> ru
        Lang.EN -> en
    }

    override fun toString(): String = s
}

/** Picks the text for the current language. */
fun tr(uk: String, ru: String, en: String): String = when (I18n.lang) {
    Lang.UK -> uk
    Lang.RU -> ru
    Lang.EN -> en
}

/**
 * Plural form of a word for [n]. Ukrainian and Russian forms are "one|few|many"
 * (1 день, 2 дні, 5 днів), English forms are "one|other".
 */
fun pf(n: Int, forms: String): String {
    val f = forms.split('|')
    if (f.size < 3) return if (abs(n) == 1) f[0] else f.getOrElse(1) { f[0] }
    val a = abs(n) % 100
    val b = a % 10
    return when {
        a in 11..19 -> f[2]
        b == 1 -> f[0]
        b in 2..4 -> f[1]
        else -> f[2]
    }
}

/** Plural form in the current language. */
fun pl(n: Int, uk: String, ru: String, en: String): String = tr(pf(n, uk), pf(n, ru), pf(n, en))

fun daysWord(n: Int): String = pl(n, "день|дні|днів", "день|дня|дней", "day|days")

/** "3 дні" / "3 дня" / "3 days". */
fun daysText(n: Int): String = "$n ${daysWord(n)}"

fun formatNum(n: Int): String {
    val s = abs(n).toString()
    val sb = StringBuilder()
    s.forEachIndexed { i, c ->
        if (i > 0 && (s.length - i) % 3 == 0) sb.append('\u00A0')
        sb.append(c)
    }
    return (if (n < 0) "-" else "") + sb.toString()
}

/** A quantity such as 3, 2.5 or 0.25: no trailing zeros, decimal comma in Ukrainian and Russian. */
fun formatQty(v: Double): String {
    val r = (v * 100).roundToLong()
    val whole = r / 100
    val frac = abs(r % 100)
    val sign = if (r < 0 && whole == 0L) "-" else ""
    if (frac == 0L) return "$sign$whole"
    val sep = if (I18n.lang == Lang.EN) "." else ","
    val digits = if (frac % 10 == 0L) "${frac / 10}" else "%02d".format(frac)
    return "$sign$whole$sep$digits"
}

fun formatMinutes(min: Int): String {
    val m = tr("хв", "мин", "min")
    val h = tr("год", "ч", "h")
    return when {
        min < 60 -> "$min $m"
        min % 60 == 0 -> "${min / 60} $h"
        else -> "${min / 60} $h ${min % 60} $m"
    }
}

object Dates {
    val weekdaysShort: List<String> get() = when (I18n.lang) {
        Lang.UK -> listOf("Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Нд")
        Lang.RU -> listOf("Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс")
        Lang.EN -> listOf("Mo", "Tu", "We", "Th", "Fr", "Sa", "Su")
    }

    private val weekdays: List<String> get() = when (I18n.lang) {
        Lang.UK -> listOf("понеділок", "вівторок", "середа", "четвер", "п’ятниця", "субота", "неділя")
        Lang.RU -> listOf("понедельник", "вторник", "среда", "четверг", "пятница", "суббота", "воскресенье")
        Lang.EN -> listOf("Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday")
    }

    /** Month names as used after a day number: "12 грудня", "12 декабря", "December 12". */
    private val months: List<String> get() = when (I18n.lang) {
        Lang.UK -> listOf("січня", "лютого", "березня", "квітня", "травня", "червня", "липня", "серпня", "вересня", "жовтня", "листопада", "грудня")
        Lang.RU -> listOf("января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября", "ноября", "декабря")
        Lang.EN -> listOf("January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December")
    }

    val monthsShort: List<String> get() = when (I18n.lang) {
        Lang.UK -> listOf("січ", "лют", "бер", "кві", "тра", "чер", "лип", "сер", "вер", "жов", "лис", "гру")
        Lang.RU -> listOf("янв", "фев", "мар", "апр", "май", "июн", "июл", "авг", "сен", "окт", "ноя", "дек")
        Lang.EN -> listOf("Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")
    }

    /** "п’ятниця, 12 грудня" / "Friday, December 12". */
    fun long(day: Long): String {
        val d = java.time.LocalDate.ofEpochDay(day)
        val wd = weekdays[d.dayOfWeek.value - 1]
        return "$wd, ${short(day)}"
    }

    /** "12 грудня" / "December 12". */
    fun short(day: Long): String {
        val d = java.time.LocalDate.ofEpochDay(day)
        val m = months[d.monthValue - 1]
        return if (I18n.lang == Lang.EN) "$m ${d.dayOfMonth}" else "${d.dayOfMonth} $m"
    }

    fun time(minute: Int): String = "%02d:%02d".format(minute / 60, minute % 60)
}
