package app.iskra.data

import android.content.Context
import androidx.compose.runtime.mutableStateOf
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.serialization.json.Json
import java.io.File
import java.util.UUID

/** Keeps the app state in memory, saves it to a JSON file and hands UI events to the screen. */
object Store {
    private val json = Json { ignoreUnknownKeys = true; encodeDefaults = true }
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private lateinit var file: File
    private lateinit var appContext: Context
    private var saveJob: Job? = null
    @Volatile private var loaded = false

    /** The interface language as Compose state, so screens recompose when it changes. */
    private val langState = mutableStateOf(Lang.UK)

    private val _state = MutableStateFlow(AppState())
    val state: StateFlow<AppState> = _state.asStateFlow()

    private val _events = MutableStateFlow<List<UiEvent>>(emptyList())
    val events: StateFlow<List<UiEvent>> = _events.asStateFlow()

    /** A habit whose focus screen should open, set when the app is launched from the widget. */
    val focusRequest = MutableStateFlow<String?>(null)

    /** Called (off the main thread) after each save, to reschedule reminders. */
    var onSaved: ((Context, AppState) -> Unit)? = null

    @Synchronized
    fun init(context: Context) {
        if (loaded) return
        appContext = context.applicationContext
        file = File(appContext.filesDir, "iskra_state.json")
        val restored = runCatching {
            if (file.exists()) json.decodeFromString(AppState.serializer(), file.readText()) else null
        }.getOrNull()
        _state.value = restored ?: AppState()
        I18n.source = { langState.value }
        syncLang(_state.value)
        loaded = true
    }

    fun newId(): String = UUID.randomUUID().toString().replace("-", "").take(10)

    /** Runs a game action on the current state, keeps the result and queues its events. */
    fun act(block: (Tx) -> Unit = {}): Tx {
        val tx = synchronized(this) {
            val t = Engine.act(_state.value, Now.current(), block = block)
            _state.value = t.s
            syncLang(t.s)
            t
        }
        if (tx.events.isNotEmpty()) _events.update { it + tx.events }
        scheduleSave()
        return tx
    }

    private fun syncLang(s: AppState) {
        if (langState.value != s.settings.language) langState.value = s.settings.language
    }

    fun push(event: UiEvent) = _events.update { it + event }

    fun consume(event: UiEvent) = _events.update { list -> list.filter { it.id != event.id } }

    fun reset() {
        synchronized(this) {
            // keep the chosen language: a reset should not switch the app back to Ukrainian
            _state.value = AppState(settings = Settings(language = _state.value.settings.language))
            syncLang(_state.value)
        }
        _events.value = emptyList()
        scheduleSave()
    }

    private fun scheduleSave() {
        saveJob?.cancel()
        saveJob = scope.launch {
            delay(250)
            val snapshot = _state.value
            write(snapshot)
            runCatching { onSaved?.invoke(appContext, snapshot) }
        }
    }

    /** Writes immediately; used when the app goes to the background. */
    fun flush() {
        if (!loaded) return
        write(_state.value)
    }

    private val writeLock = Any()

    private fun write(s: AppState) = synchronized(writeLock) {
        runCatching {
            val tmp = File(file.parentFile, file.name + ".tmp")
            tmp.writeText(json.encodeToString(AppState.serializer(), s))
            if (!tmp.renameTo(file)) {
                file.writeText(tmp.readText())
                tmp.delete()
            }
        }
    }
}
