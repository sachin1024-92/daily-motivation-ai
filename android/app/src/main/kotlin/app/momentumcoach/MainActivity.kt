package app.momentumcoach

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var onDeviceAi: OnDeviceAiChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        onDeviceAi = OnDeviceAiChannel(messenger)
        FocusTimerChannel(applicationContext, messenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        onDeviceAi?.close()
        onDeviceAi = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
