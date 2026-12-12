package app.momentumcoach

import android.util.Log
import com.google.mlkit.genai.common.DownloadStatus
import com.google.mlkit.genai.common.FeatureStatus
import com.google.mlkit.genai.prompt.GenerateContentRequest
import com.google.mlkit.genai.prompt.Generation
import com.google.mlkit.genai.prompt.GenerativeModel
import com.google.mlkit.genai.prompt.SystemInstruction
import com.google.mlkit.genai.prompt.TextPart
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/**
 * The phone's built-in language model (Gemini Nano, through ML Kit's Prompt
 * API) for lib/services/on_device_ai.dart. Text sent here is processed on the
 * device and never leaves it.
 *
 * Most phones have no such model: every call then answers "unavailable" or
 * null, and the app falls back to its other ways of replying.
 */
class OnDeviceAiChannel(messenger: BinaryMessenger) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "momentum/on_device_ai")
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

    // Created on first use; null where the client cannot be created at all.
    private val model: GenerativeModel? by lazy {
        try {
            Generation.getClient()
        } catch (e: Throwable) {
            Log.w(TAG, "No on-device model client", e)
            null
        }
    }

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status" -> scope.launch { result.success(status()) }
            "download" -> scope.launch { result.success(download()) }
            "generate" -> {
                val system = call.argument<String>("system").orEmpty()
                val prompt = call.argument<String>("prompt").orEmpty()
                scope.launch { result.success(generate(system, prompt)) }
            }
            else -> result.notImplemented()
        }
    }

    /** One of the names of the Dart enum OnDeviceAiStatus. */
    private suspend fun status(): String {
        val client = model ?: return "unavailable"
        return try {
            when (client.checkStatus()) {
                FeatureStatus.AVAILABLE -> "available"
                FeatureStatus.DOWNLOADABLE -> "downloadable"
                FeatureStatus.DOWNLOADING -> "downloading"
                else -> "unavailable"
            }
        } catch (e: Throwable) {
            Log.w(TAG, "Status check failed", e)
            "unavailable"
        }
    }

    /** Downloads the model; true once it is ready. */
    private suspend fun download(): Boolean {
        val client = model ?: return false
        return try {
            var completed = false
            client.download().collect { update ->
                when (update) {
                    is DownloadStatus.DownloadCompleted -> completed = true
                    is DownloadStatus.DownloadFailed ->
                        Log.w(TAG, "Model download failed", update.e)
                    else -> Unit
                }
            }
            completed || client.checkStatus() == FeatureStatus.AVAILABLE
        } catch (e: Throwable) {
            Log.w(TAG, "Model download failed", e)
            false
        }
    }

    /** The model's reply, or null if it gave none. */
    private suspend fun generate(system: String, prompt: String): String? {
        val client = model ?: return null
        if (prompt.isBlank()) return null
        return try {
            // Older model versions take no separate instructions; there the
            // instructions lead the prompt instead.
            val separate = system.isNotBlank() && client.isSystemPromptAvailable()
            val builder =
                if (separate) {
                    GenerateContentRequest.Builder(SystemInstruction(system), TextPart(prompt))
                } else if (system.isNotBlank()) {
                    GenerateContentRequest.Builder(TextPart("$system\n\n$prompt"))
                } else {
                    GenerateContentRequest.Builder(TextPart(prompt))
                }
            builder.temperature = 0.6f
            builder.maxOutputTokens = MAX_OUTPUT_TOKENS
            builder.candidateCount = 1
            val response = client.generateContent(builder.build())
            response.candidates.firstOrNull()?.text?.trim()?.takeIf { it.isNotEmpty() }
        } catch (e: Throwable) {
            Log.w(TAG, "On-device reply failed", e)
            null
        }
    }

    fun close() {
        channel.setMethodCallHandler(null)
        scope.cancel()
    }

    private companion object {
        const val TAG = "MomentumOnDeviceAi"

        // Room for the 120 words the coach is asked to stay under.
        const val MAX_OUTPUT_TOKENS = 256
    }
}
