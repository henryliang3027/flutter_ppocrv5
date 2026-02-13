package com.example.flutter_ppocrv5

import android.content.res.AssetManager
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

class FlutterPpocrv5Plugin :
    FlutterPlugin,
    MethodCallHandler {

    private lateinit var channel: MethodChannel
    private var assetManager: AssetManager? = null

    // JNI native methods
    private external fun nativeLoadModel(assetManager: AssetManager, cpugpu: Int): Boolean
    private external fun nativeDetect(imageData: ByteArray, width: Int, height: Int, rotation: Int): List<Map<String, Any>>
    private external fun nativeDetectFromFile(filePath: String): List<Map<String, Any>>
    private external fun nativeSetTargetSize(size: Int)

    companion object {
        init {
            System.loadLibrary("flutter_ppocrv5")
        }
    }

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "flutter_ppocrv5")
        channel.setMethodCallHandler(this)
        assetManager = flutterPluginBinding.applicationContext.assets
    }

    override fun onMethodCall(
        call: MethodCall,
        result: Result
    ) {
        when (call.method) {
            "loadModel" -> {
                val cpugpu = call.argument<Int>("cpugpu") ?: 0
                val mgr = assetManager
                if (mgr == null) {
                    result.error("NO_CONTEXT", "AssetManager not available", null)
                    return
                }
                val ok = nativeLoadModel(mgr, cpugpu)
                result.success(ok)
            }
            "detectFromImage" -> {
                val imageData = call.argument<ByteArray>("imageData")
                val width = call.argument<Int>("width")
                val height = call.argument<Int>("height")
                val rotation = call.argument<Int>("rotation") ?: 0

                if (imageData == null || width == null || height == null) {
                    result.error("INVALID_ARGS", "imageData, width, height are required", null)
                    return
                }
                val objects = nativeDetect(imageData, width, height, rotation)
                result.success(objects)
            }
            "detectFromFile" -> {
                val filePath = call.argument<String>("filePath")
                if (filePath == null) {
                    result.error("INVALID_ARGS", "filePath is required", null)
                    return
                }
                val objects = nativeDetectFromFile(filePath)
                result.success(objects)
            }
            "setTargetSize" -> {
                val size = call.argument<Int>("size") ?: 640
                nativeSetTargetSize(size)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        assetManager = null
    }
}
