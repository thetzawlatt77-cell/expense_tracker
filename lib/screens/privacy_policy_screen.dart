import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Privacy Policy',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF8B5CF6),
                    Color(0xFFA855F7),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.privacy_tip,
                    color: Colors.white,
                    size: 32,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Privacy Policy',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Last updated: ${_getCurrentDate()}',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Quick Links
            _buildQuickLinks(),
            
            const SizedBox(height: 24),
            
            // Privacy Policy Content
            _buildPrivacyContent(),
            
            const SizedBox(height: 32),
            
            // Contact Information
            _buildContactInfo(),
            
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickLinks() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Links',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _buildQuickLinkItem(
            'Data Collection',
            'What information we collect',
            Icons.data_usage,
          ),
          _buildQuickLinkItem(
            'Data Usage',
            'How we use your information',
            Icons.how_to_reg,
          ),
          _buildQuickLinkItem(
            'Data Security',
            'How we protect your data',
            Icons.security,
          ),
          _buildQuickLinkItem(
            'Your Rights',
            'Control your data',
            Icons.verified_user,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickLinkItem(String title, String subtitle, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: const Color(0xFF8B5CF6),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyContent() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSection(
            'Introduction',
            'Expense Tracker is committed to protecting your privacy. This Privacy Policy explains how we collect, use, disclose, and safeguard your information when you use our mobile application.',
          ),
          _buildSection(
            'Information We Collect',
            '• Account Information: Email address and password (for authentication)\n'
            '• Financial Data: Income, expenses, transaction amounts, categories, dates, and descriptions\n'
            '• Currency Preferences: Selected currencies and exchange rate data\n'
            '• Device Information: Device type, operating system version, and unique device identifiers',
          ),
          _buildSection(
            'How We Use Your Information',
            '• Financial Management: Process and store your income and expense data\n'
            '• Multi-Currency Support: Convert and display amounts in different currencies\n'
            '• Report Generation: Create monthly, yearly, and custom financial reports\n'
            '• Data Synchronization: Sync your data across devices using your email account\n'
            '• App Improvement: Understand app usage patterns to improve user experience',
          ),
          _buildSection(
            'Data Storage and Security',
            '• Firebase: Your financial data is securely stored using Google Firebase services\n'
            '• Encryption: All data is encrypted in transit and at rest\n'
            '• Authentication: Access to your data requires secure email/password authentication\n'
            '• Security Measures: Only authorized personnel have access to your data',
          ),
          _buildSection(
            'Third-Party Services',
            '• Google Services: Firebase (for data storage) and Google Mobile Ads\n'
            '• Advertising: We display advertisements through Google\'s AdMob platform\n'
            '• Ad Personalization: Ads may be personalized based on your interests (with your consent)',
          ),
          _buildSection(
            'Your Rights and Choices',
            '• View Your Data: You can view all your financial data within the app\n'
            '• Export Data: You can export your data as PDF reports\n'
            '• Delete Data: You can delete your account and associated data\n'
            '• Privacy Controls: Control ad personalization and notifications in settings',
          ),
          _buildSection(
            'Data Retention',
            '• Active Accounts: Financial data is retained as long as your account is active\n'
            '• Deleted Accounts: Most data is deleted immediately upon account deletion\n'
            '• Backup Retention: Some data may be retained in backups for up to 30 days',
          ),
          _buildSection(
            'Updates to This Policy',
            'We may update this Privacy Policy from time to time. We will notify you of any changes through in-app notifications or email.',
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF8B5CF6),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactInfo() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey[200]!,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Contact Information',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'If you have any questions about this Privacy Policy or our data practices, please contact us:',
            style: TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 12),
          _buildContactItem(
            Icons.email,
            'Email',
            'thetzawlatt77@gmail.com',
            'mailto:thetzawlatt77@gmail.com',
          ),
          _buildContactItem(
            Icons.play_circle,
            'Youtube',
            'Visit our Youtube Channel',
            'https://youtube.com/@sharing697?si=-ZyPAUx3qrBKfXs_',
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.blue,
                  size: 20,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'By using our app, you consent to the collection and use of your information as described in this Privacy Policy.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blue,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactItem(IconData icon, String label, String value, String url) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        onTap: () => _launchURL(url),
        child: Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: Colors.grey[600],
            ),
            const SizedBox(width: 8),
            Text(
              '$label: ',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  color: const Color(0xFF8B5CF6),
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getCurrentDate() {
    final now = DateTime.now();
    return '${now.day}/${now.month}/${now.year}';
  }

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }
}
