import 'dart:io';
import 'package:flutter/services.dart';

/// Amazon DRM Service for license verification
/// 
/// This service handles Amazon's Digital Rights Management (DRM) to ensure
/// that only users who have legitimately purchased the app can use it.
/// 
/// Note: Amazon DRM is only available for Android apps distributed through
/// the Amazon Appstore. iOS apps cannot use Amazon DRM.
class AmazonDRMService {
  static AmazonDRMService? _instance;
  static AmazonDRMService get instance => _instance ??= AmazonDRMService._();
  
  AmazonDRMService._();
  
  bool _isInitialized = false;
  bool _isLicensed = false;
  String? _licenseStatus;
  String? _licenseMessage;
  String? _requestId;
  DateTime? _lastVerificationTime;
  Map<String, dynamic>? _drmStatus;
  
  /// Initialize the Amazon DRM service
  Future<bool> initialize() async {
    if (_isInitialized) return true;
    
    try {
      // Only initialize on Android platform
      if (!Platform.isAndroid) {
        print('Amazon DRM is only available on Android platform');
        _isLicensed = true; // Allow on non-Android platforms
        _isInitialized = true;
        _licenseStatus = 'not_applicable';
        _licenseMessage = 'Amazon DRM not applicable on this platform';
        return true;
      }
      
      // Initialize Amazon DRM through platform channel
      final initResult = await _initializeNativeDRM();
      
      if (initResult['initialized'] == true) {
        _isInitialized = true;
        // Verify license after successful initialization
        await _verifyLicense();
        return true;
      } else {
        // DRM initialization failed, but allow app to continue
        _isLicensed = true;
        _isInitialized = true;
        _licenseStatus = initResult['status'] ?? 'init_failed';
        _licenseMessage = initResult['message'] ?? 'DRM initialization failed';
        return false;
      }
    } catch (e) {
      print('Failed to initialize Amazon DRM: $e');
      // In case of initialization failure, allow app to continue
      // This prevents the app from being completely blocked
      _isLicensed = true;
      _isInitialized = true;
      _licenseStatus = 'error';
      _licenseMessage = 'DRM initialization error: $e';
      return false;
    }
  }
  
  /// Initialize native Amazon DRM
  Future<Map<dynamic, dynamic>> _initializeNativeDRM() async {
    try {
      const platform = MethodChannel('com.cs.tzl.expense_tracker/amazon_drm');
      final result = await platform.invokeMethod('initialize');
      return Map<dynamic, dynamic>.from(result);
    } catch (e) {
      print('Native DRM initialization failed: $e');
      return {
        'status': 'error',
        'message': 'Native DRM initialization failed: $e',
        'initialized': false
      };
    }
  }
  
  /// Verify the user's license for the app
  Future<void> _verifyLicense() async {
    try {
      if (!Platform.isAndroid) {
        _isLicensed = true;
        _licenseStatus = 'not_applicable';
        _licenseMessage = 'Not applicable (non-Android platform)';
        return;
      }
      
      // Verify license through native platform channel
      const platform = MethodChannel('com.cs.tzl.expense_tracker/amazon_drm');
      final Map<dynamic, dynamic> result = await platform.invokeMethod('verifyLicense');
      
      final String status = result['status'] ?? 'unknown';
      final String message = result['message'] ?? '';
      final String requestId = result['requestId'] ?? '';
      final int timestamp = result['timestamp'] ?? 0;
      
      _licenseStatus = status;
      _licenseMessage = message;
      _requestId = requestId;
      _lastVerificationTime = timestamp > 0 ? DateTime.fromMillisecondsSinceEpoch(timestamp) : DateTime.now();
      
      switch (status) {
        case 'licensed':
          _isLicensed = true;
          print('Amazon DRM: App is properly licensed');
          break;
        case 'not_licensed':
          _isLicensed = false;
          print('Amazon DRM: App is not licensed');
          break;
        case 'expired':
          _isLicensed = false;
          print('Amazon DRM: License has expired');
          break;
        case 'not_market_managed':
          _isLicensed = false;
          print('Amazon DRM: App not managed by Amazon Appstore');
          break;
        case 'server_error':
        case 'server_contact_error':
        case 'over_quota':
          _isLicensed = false;
          print('Amazon DRM: Server error - $message');
          break;
        case 'invalid_package':
        case 'non_matching_uid':
          _isLicensed = false;
          print('Amazon DRM: Package/UID error - $message');
          break;
        case 'error':
          _isLicensed = false;
          print('Amazon DRM: License verification failed');
          break;
        case 'not_amazon_appstore':
          _isLicensed = true;
          print('Amazon DRM: Not running on Amazon Appstore');
          break;
        case 'not_initialized':
          _isLicensed = false;
          print('Amazon DRM: DRM not initialized');
          break;
        default:
          _isLicensed = false;
          print('Amazon DRM: Unknown license status - $status');
      }
    } catch (e) {
      print('Error verifying Amazon DRM license: $e');
      // In case of error, allow app to continue to prevent blocking
      _isLicensed = true;
      _licenseStatus = 'error';
      _licenseMessage = 'Error during verification: $e';
    }
  }
  
  /// Check if the app is properly licensed
  bool get isLicensed => _isLicensed;
  
  /// Get the current license status
  String? get licenseStatus => _licenseStatus;
  
  /// Get the license message
  String? get licenseMessage => _licenseMessage;
  
  /// Get the request ID from last verification
  String? get requestId => _requestId;
  
  /// Get the last verification time
  DateTime? get lastVerificationTime => _lastVerificationTime;
  
  /// Check if DRM is initialized
  bool get isInitialized => _isInitialized;
  
  /// Force re-verification of license (useful for retry scenarios)
  Future<void> reVerifyLicense() async {
    try {
      if (!Platform.isAndroid) {
        _isLicensed = true;
        _licenseStatus = 'not_applicable';
        _licenseMessage = 'Not applicable (non-Android platform)';
        return;
      }
      
      const platform = MethodChannel('com.cs.tzl.expense_tracker/amazon_drm');
      await platform.invokeMethod('reVerifyLicense');
      
      // Re-verify after re-initialization
      await _verifyLicense();
    } catch (e) {
      print('Error re-verifying license: $e');
      _isLicensed = true; // Allow app to continue
      _licenseStatus = 'error';
      _licenseMessage = 'Re-verification error: $e';
    }
  }
  
  /// Get comprehensive DRM status information
  Future<Map<String, dynamic>> getDRMStatus() async {
    try {
      if (!Platform.isAndroid) {
        return {
          'isInitialized': _isInitialized,
          'isLicensed': _isLicensed,
          'licenseStatus': _licenseStatus,
          'licenseMessage': _licenseMessage,
          'platform': 'iOS',
          'isAmazonAppstore': 'N/A',
          'requestId': _requestId,
          'lastVerificationTime': _lastVerificationTime?.toIso8601String(),
          'timestamp': DateTime.now().toIso8601String(),
        };
      }
      
      // Get native DRM status
      const platform = MethodChannel('com.cs.tzl.expense_tracker/amazon_drm');
      final nativeStatus = await platform.invokeMethod('getDRMStatus');
      
      return {
        'isInitialized': _isInitialized,
        'isLicensed': _isLicensed,
        'licenseStatus': _licenseStatus,
        'licenseMessage': _licenseMessage,
        'platform': 'Android',
        'requestId': _requestId,
        'lastVerificationTime': _lastVerificationTime?.toIso8601String(),
        'timestamp': DateTime.now().toIso8601String(),
        'nativeStatus': nativeStatus,
      };
    } catch (e) {
      print('Error getting DRM status: $e');
      return {
        'isInitialized': _isInitialized,
        'isLicensed': _isLicensed,
        'licenseStatus': _licenseStatus,
        'licenseMessage': _licenseMessage,
        'platform': Platform.isAndroid ? 'Android' : 'iOS',
        'error': 'Failed to get DRM status: $e',
        'timestamp': DateTime.now().toIso8601String(),
      };
    }
  }
  
  /// Handle DRM-related errors and provide user-friendly messages
  String getDRMErrorMessage() {
    if (!_isLicensed) {
      switch (_licenseStatus) {
        case 'not_licensed':
          return 'This app requires a valid license. Please ensure you downloaded it from the Amazon Appstore.';
        case 'expired':
          return 'Your app license has expired. Please update the app or contact support.';
        case 'not_market_managed':
          return 'This app is not managed by Amazon Appstore. Please download it from the official Amazon Appstore.';
        case 'server_error':
        case 'server_contact_error':
          return 'Unable to verify your app license due to server issues. Please check your internet connection and try again.';
        case 'over_quota':
          return 'License verification quota exceeded. Please try again later.';
        case 'invalid_package':
          return 'Invalid app package detected. Please reinstall the app from Amazon Appstore.';
        case 'non_matching_uid':
          return 'App UID mismatch detected. Please reinstall the app from Amazon Appstore.';
        case 'error':
          return 'Unable to verify your app license. Please check your internet connection and try again.';
        case 'not_initialized':
          return 'License verification system not initialized. Please restart the app.';
        default:
          return 'There was an issue with your app license. Please contact support for assistance.';
      }
    }
    return '';
  }
  
  /// Get detailed error information for debugging
  Map<String, dynamic> getDRMErrorDetails() {
    return {
      'isLicensed': _isLicensed,
      'licenseStatus': _licenseStatus,
      'licenseMessage': _licenseMessage,
      'requestId': _requestId,
      'lastVerificationTime': _lastVerificationTime?.toIso8601String(),
      'isInitialized': _isInitialized,
      'platform': Platform.isAndroid ? 'Android' : 'iOS',
      'timestamp': DateTime.now().toIso8601String(),
    };
  }
  
  /// Check if DRM should block app access
  bool shouldBlockAccess() {
    // Only block access if we're on Android, DRM is initialized,
    // and the license is explicitly not valid
    return Platform.isAndroid && 
           _isInitialized && 
           !_isLicensed && 
           _licenseStatus != 'not_amazon_appstore' &&
           _licenseStatus != 'not_applicable';
  }
  
  /// Check if license verification is recent (within last hour)
  bool isLicenseVerificationRecent() {
    if (_lastVerificationTime == null) return false;
    final now = DateTime.now();
    final difference = now.difference(_lastVerificationTime!);
    return difference.inHours < 1;
  }
  
  /// Get license status severity for UI display
  LicenseSeverity getLicenseSeverity() {
    if (!_isLicensed) {
      switch (_licenseStatus) {
        case 'not_licensed':
        case 'expired':
        case 'not_market_managed':
        case 'invalid_package':
        case 'non_matching_uid':
          return LicenseSeverity.blocking;
        case 'server_error':
        case 'server_contact_error':
        case 'over_quota':
        case 'error':
          return LicenseSeverity.warning;
        case 'not_initialized':
          return LicenseSeverity.info;
        default:
          return LicenseSeverity.warning;
      }
    }
    return LicenseSeverity.success;
  }
  
  /// Reset DRM state (useful for testing or re-initialization)
  void reset() {
    _isInitialized = false;
    _isLicensed = false;
    _licenseStatus = null;
    _licenseMessage = null;
    _requestId = null;
    _lastVerificationTime = null;
    _drmStatus = null;
  }
}

/// License severity levels for UI display
enum LicenseSeverity {
  success,    // License is valid
  info,       // Informational message
  warning,    // Warning but app can continue
  blocking,   // Blocking error - app should not continue
}
