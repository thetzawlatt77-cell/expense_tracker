import 'package:flutter/material.dart';
import 'package:expense_tracker/services/amazon_drm_service.dart';

/// DRM Verification Screen
/// 
/// This screen handles Amazon DRM license verification before allowing
/// access to the main application. It shows appropriate messages based
/// on the license status and provides retry options.
class DRMVerificationScreen extends StatefulWidget {
  const DRMVerificationScreen({super.key});

  @override
  State<DRMVerificationScreen> createState() => _DRMVerificationScreenState();
}

class _DRMVerificationScreenState extends State<DRMVerificationScreen> {
  final AmazonDRMService _drmService = AmazonDRMService.instance;
  bool _isVerifying = true;
  bool _isRetrying = false;
  String? _errorMessage;
  Map<String, dynamic>? _drmStatus;
  LicenseSeverity _licenseSeverity = LicenseSeverity.info;

  @override
  void initState() {
    super.initState();
    _verifyLicense();
  }

  Future<void> _verifyLicense() async {
    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      final bool initialized = await _drmService.initialize();
      
      if (mounted) {
        setState(() {
          _isVerifying = false;
        });
        
        // Get comprehensive DRM status
        _drmStatus = await _drmService.getDRMStatus();
        _licenseSeverity = _drmService.getLicenseSeverity();
        
        if (_drmService.isLicensed) {
          // License is valid, proceed to main app
          _navigateToMainApp();
        } else {
          // License is invalid, show error
          _errorMessage = _drmService.getDRMErrorMessage();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isVerifying = false;
          _errorMessage = 'Failed to verify license: ${e.toString()}';
          _licenseSeverity = LicenseSeverity.warning;
        });
      }
    }
  }

  Future<void> _retryVerification() async {
    setState(() {
      _isRetrying = true;
      _errorMessage = null;
    });

    try {
      await _drmService.reVerifyLicense();
      
      if (mounted) {
        setState(() {
          _isRetrying = false;
        });
        
        // Get updated DRM status
        _drmStatus = await _drmService.getDRMStatus();
        _licenseSeverity = _drmService.getLicenseSeverity();
        
        if (_drmService.isLicensed) {
          _navigateToMainApp();
        } else {
          _errorMessage = _drmService.getDRMErrorMessage();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isRetrying = false;
          _errorMessage = 'Retry failed: ${e.toString()}';
          _licenseSeverity = LicenseSeverity.warning;
        });
      }
    }
  }

  void _navigateToMainApp() {
    // Navigate to the main app (AuthWrapper or MainNavigation)
    // This will be handled by the parent widget
    Navigator.of(context).pushReplacementNamed('/auth-wrapper');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // App Logo
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: const Color(0xFF8B5CF6).withOpacity(0.1),
                ),
                child: const Icon(
                  Icons.security,
                  size: 60,
                  color: Color(0xFF8B5CF6),
                ),
              ),
              
              const SizedBox(height: 32),
              
              // Title
              Text(
                'License Verification',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: 16),
              
              // Subtitle
              Text(
                'Verifying your app license...',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Colors.black54,
                ),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: 48),
              
              // Loading or Error State
              if (_isVerifying || _isRetrying) ...[
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF8B5CF6)),
                ),
                const SizedBox(height: 24),
                Text(
                  _isRetrying ? 'Retrying verification...' : 'Please wait...',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.black54,
                  ),
                ),
              ] else if (_errorMessage != null) ...[
                // Error State
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.red.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 48,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'License Verification Failed',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _errorMessage!,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.red.shade700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 32),
                
                // Retry Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _retryVerification,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8B5CF6),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Retry Verification',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Contact Support Button
                TextButton(
                  onPressed: () {
                    // You can implement contact support functionality here
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please contact support for assistance'),
                        backgroundColor: Color(0xFF8B5CF6),
                      ),
                    );
                  },
                  child: const Text(
                    'Contact Support',
                    style: TextStyle(
                      color: Color(0xFF8B5CF6),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              
              const SizedBox(height: 48),
              
              // Debug Info (only in debug mode)
              if (const bool.fromEnvironment('dart.vm.product') == false) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Debug Info:',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (_drmStatus != null) ...[
                        ..._drmStatus!.entries.map(
                          (entry) => Text(
                            '${entry.key}: ${entry.value}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ] else ...[
                        Text(
                          'Status: ${_drmService.licenseStatus}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          'Message: ${_drmService.licenseMessage}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          'Severity: ${_licenseSeverity.name}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
