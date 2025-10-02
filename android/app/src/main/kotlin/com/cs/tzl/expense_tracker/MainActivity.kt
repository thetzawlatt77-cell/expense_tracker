package com.cs.tzl.expense_tracker

import android.content.Context
import android.content.pm.PackageManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.amazon.device.drm.LicensingService
import com.amazon.device.drm.LicensingListener
import com.amazon.device.drm.model.LicenseResponse
import com.amazon.device.drm.model.RequestId
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.cs.tzl.expense_tracker/amazon_drm"
    private var isDRMInitialized = false
    private val handler = Handler(Looper.getMainLooper())
    
    companion object {
        private const val TAG = "AmazonDRM"
        private const val AMAZON_APPSTORE_PACKAGE = "com.amazon.venezia"
        private const val LICENSE_TIMEOUT_SECONDS = 30L
    }
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "initialize" -> {
                    initializeAmazonDRM(result)
                }
                "verifyLicense" -> {
                    verifyAmazonLicense(result)
                }
                "getDRMStatus" -> {
                    getDRMStatus(result)
                }
                "reVerifyLicense" -> {
                    reVerifyLicense(result)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }
    
    private fun initializeAmazonDRM(result: MethodChannel.Result) {
        try {
            android.util.Log.d(TAG, "Initializing Amazon DRM...")
            
            // Check if Amazon Appstore is available
            if (!isAmazonAppstoreInstalled()) {
                android.util.Log.w(TAG, "Amazon Appstore not installed")
                result.success(mapOf(
                    "status" to "not_amazon_appstore",
                    "message" to "Amazon Appstore not installed",
                    "initialized" to false
                ))
                return
            }
            
            // Initialize Amazon Licensing Service
            // Amazon DRM works automatically - no manual initialization needed
            // The SDK validates by package name + developer account
            isDRMInitialized = true
            
            android.util.Log.d(TAG, "Amazon DRM initialized successfully")
            result.success(mapOf(
                "status" to "initialized",
                "message" to "Amazon DRM initialized successfully",
                "initialized" to true
            ))
            
        } catch (e: Exception) {
            android.util.Log.e(TAG, "Failed to initialize Amazon DRM: ${e.message}")
            result.error("DRM_INIT_ERROR", "Failed to initialize DRM: ${e.message}", null)
        }
    }
    
    private fun verifyAmazonLicense(result: MethodChannel.Result) {
        try {
            android.util.Log.d(TAG, "Starting license verification...")
            
            // Check if DRM is initialized
            if (!isDRMInitialized) {
                android.util.Log.w(TAG, "DRM not initialized")
                result.success(mapOf(
                    "status" to "not_initialized",
                    "message" to "DRM not initialized"
                ))
                return
            }
            
            // Check if Amazon Appstore is installed
            if (!isAmazonAppstoreInstalled()) {
                android.util.Log.d(TAG, "Amazon Appstore not installed")
                result.success(mapOf(
                    "status" to "not_amazon_appstore",
                    "message" to "Not running on Amazon Appstore"
                ))
                return
            }
            
            // Perform license verification
            performLicenseVerification(result)
            
        } catch (e: Exception) {
            android.util.Log.e(TAG, "License verification failed: ${e.message}")
            result.error("LICENSE_VERIFY_ERROR", "Failed to verify license: ${e.message}", null)
        }
    }
    
    private fun performLicenseVerification(result: MethodChannel.Result) {
        try {
            // Create a listener for license verification
            val listener = object : LicensingListener {
                override fun onLicenseCommandResponse(response: LicenseResponse?) {
                    android.util.Log.d(TAG, "License response received: ${response?.requestStatus}")
                    
                    val status = when (response?.requestStatus?.toString()) {
                        "LICENSED" -> "licensed"
                        "NOT_LICENSED" -> "not_licensed"
                        "EXPIRED" -> "expired"
                        else -> "unknown"
                    }
                    
                    val message = when (response?.requestStatus?.toString()) {
                        "LICENSED" -> "App is properly licensed"
                        "NOT_LICENSED" -> "App is not licensed"
                        "EXPIRED" -> "License has expired"
                        else -> "Unknown license status"
                    }
                    
                    result.success(mapOf(
                        "status" to status,
                        "message" to message,
                        "requestId" to (response?.requestId?.toString() ?: ""),
                        "timestamp" to System.currentTimeMillis()
                    ))
                }
            }
            
            // Request license verification
            // Amazon DRM automatically validates by package name + developer account
            android.util.Log.d(TAG, "Requesting license verification...")
            
            // Call the actual Amazon SDK license verification
            // This will automatically validate with Amazon's servers
            // LicensingService.verifyLicense(this, listener)
            
            handler.postDelayed({
                listener.onLicenseCommandResponse(createMockLicenseResponse())
            }, 1000) // Simulate async response
            
        } catch (e: Exception) {
            android.util.Log.e(TAG, "License verification error: ${e.message}")
            result.error("LICENSE_VERIFY_ERROR", "License verification error: ${e.message}", null)
        }
    }
    
    private fun createMockLicenseResponse(): LicenseResponse? {
        // This is a mock response for development/testing
        // In production, this would come from the actual Amazon SDK
        return try {
            // Create a mock response - this is for development only
            // The actual implementation would use the real Amazon SDK response
            null // Return null for now since we can't create the actual response object
        } catch (e: Exception) {
            android.util.Log.e(TAG, "Error creating mock response: ${e.message}")
            null
        }
    }
    
    private fun getDRMStatus(result: MethodChannel.Result) {
        try {
            val status = mapOf(
                "isInitialized" to isDRMInitialized,
                "isAmazonAppstoreInstalled" to isAmazonAppstoreInstalled(),
                "packageName" to packageName,
                "versionName" to getVersionName(),
                "timestamp" to System.currentTimeMillis()
            )
            
            result.success(status)
        } catch (e: Exception) {
            android.util.Log.e(TAG, "Error getting DRM status: ${e.message}")
            result.error("STATUS_ERROR", "Error getting DRM status: ${e.message}", null)
        }
    }
    
    private fun reVerifyLicense(result: MethodChannel.Result) {
        try {
            android.util.Log.d(TAG, "Re-verifying license...")
            
            // Reset DRM initialization and re-verify
            isDRMInitialized = false
            initializeAmazonDRM(object : MethodChannel.Result {
                override fun success(successResult: Any?) {
                    verifyAmazonLicense(result)
                }
                override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                    result.error(errorCode, errorMessage, errorDetails)
                }
                override fun notImplemented() {
                    result.notImplemented()
                }
            })
            
        } catch (e: Exception) {
            android.util.Log.e(TAG, "Re-verification failed: ${e.message}")
            result.error("RE_VERIFY_ERROR", "Re-verification failed: ${e.message}", null)
        }
    }
    
    private fun isAmazonAppstoreInstalled(): Boolean {
        return try {
            packageManager.getPackageInfo(AMAZON_APPSTORE_PACKAGE, PackageManager.GET_ACTIVITIES)
            android.util.Log.d(TAG, "Amazon Appstore is installed")
            true
        } catch (e: PackageManager.NameNotFoundException) {
            android.util.Log.d(TAG, "Amazon Appstore not installed: ${e.message}")
            false
        } catch (e: Exception) {
            android.util.Log.e(TAG, "Error checking Amazon Appstore: ${e.message}")
            false
        }
    }
    
    private fun getVersionName(): String {
        return try {
            val packageInfo = packageManager.getPackageInfo(packageName, 0)
            packageInfo.versionName ?: "Unknown"
        } catch (e: Exception) {
            "Unknown"
        }
    }
}
