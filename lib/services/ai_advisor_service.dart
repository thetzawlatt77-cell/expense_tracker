import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:expense_tracker/services/currency_formatter_service.dart';

class AIAdvisorService {
  // AI services disabled for Amazon Appstore compliance
  static const String _geminiApiKey = 'DISABLED_FOR_AMAZON_APPSTORE'; // Disabled for compliance
  static const String _openAIApiKey = 'DISABLED_FOR_AMAZON_APPSTORE'; // Disabled for compliance
  
  // AI provider disabled for Amazon Appstore compliance
  static const String _aiProvider = 'disabled';
  
  // Rate limiting settings
  static const int _maxRequestsPerMonth = 1; // Limit to 1 AI request per month
  static const String _lastRequestKey = 'last_ai_request_date';
  
  static const String _openAIBaseUrl = 'https://api.openai.com/v1/chat/completions';
  static const String _geminiBaseUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent';

  Future<String> generateFinancialAdvice({
    required Map<String, double> currentMonthCategories,
    required Map<String, double> previousMonthCategories,
    required double totalCurrentMonth,
    required double totalPreviousMonth,
    required String userName,
  }) async {
    try {
      final prompt = _buildPrompt(
        currentMonthCategories,
        previousMonthCategories,
        totalCurrentMonth,
        totalPreviousMonth,
        userName,
      );

      // AI services disabled for Amazon Appstore compliance
      // Always return fallback advice (rule-based analysis)
      return _getFallbackAdvice(currentMonthCategories, previousMonthCategories, totalCurrentMonth, totalPreviousMonth);
    } catch (e) {
      print('AI Advisor Error: $e');
      return _getFallbackAdvice(currentMonthCategories, previousMonthCategories, totalCurrentMonth, totalPreviousMonth);
    }
  }

  String _buildPrompt(
    Map<String, double> currentMonth,
    Map<String, double> previousMonth,
    double currentTotal,
    double previousTotal,
    String userName,
  ) {
    final percentageChange = previousTotal > 0 
        ? ((currentTotal - previousTotal) / previousTotal * 100)
        : 0.0;

    final categoryChanges = <String>[];
    final allCategories = {...currentMonth.keys, ...previousMonth.keys};
    
    for (final category in allCategories) {
      final current = currentMonth[category] ?? 0.0;
      final previous = previousMonth[category] ?? 0.0;
      
      if (current > 0 || previous > 0) {
        final change = previous > 0 ? ((current - previous) / previous * 100) : 0.0;
        categoryChanges.add('$category: ${CurrencyFormatterService.formatAmount(current)} (${change > 0 ? '+' : ''}${change.toStringAsFixed(1)}% vs last month)');
      }
    }

    return '''
You are a professional financial advisor AI. Analyze the following expense data and provide personalized, actionable financial advice.

USER: $userName
CURRENT MONTH TOTAL: ${CurrencyFormatterService.formatAmount(currentTotal)}
PREVIOUS MONTH TOTAL: ${CurrencyFormatterService.formatAmount(previousTotal)}
OVERALL CHANGE: ${percentageChange > 0 ? '+' : ''}${percentageChange.toStringAsFixed(1)}%

CATEGORY BREAKDOWN:
${categoryChanges.join('\n')}

Please provide:
1. A brief analysis of spending patterns (2-3 sentences)
2. 3-4 specific, actionable recommendations to improve financial health
3. One positive reinforcement about good spending habits (if any)

Keep the response concise, friendly, and focused on practical advice. Use a conversational tone as if speaking directly to $userName.
''';
  }

  Future<String> _getOpenAIAdvice(String prompt) async {
    if (_openAIApiKey == 'your_openai_api_key_here') {
      throw Exception('OpenAI API key not configured');
    }

    final response = await http.post(
      Uri.parse(_openAIBaseUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_openAIApiKey',
      },
      body: jsonEncode({
        'model': 'gpt-3.5-turbo',
        'messages': [
          {
            'role': 'system',
            'content': 'You are a helpful financial advisor AI that provides clear, actionable advice.'
          },
          {
            'role': 'user',
            'content': prompt,
          }
        ],
        'max_tokens': 500,
        'temperature': 0.7,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['choices'][0]['message']['content'].toString().trim();
    } else {
      throw Exception('OpenAI API error: ${response.statusCode} - ${response.body}');
    }
  }

  Future<String> _getGeminiFreeAdvice(String prompt, Map<String, double> currentMonthCategories, Map<String, double> previousMonthCategories, double totalCurrentMonth, double totalPreviousMonth, String userName) async {
    // Check rate limiting
    if (!await _canMakeAIRequest()) {
      final daysLeft = await _getDaysUntilNextRequest();
      return '''🕒 **Smart Analysis Rate Limited**

You've already used your free smart analysis for this month. Your next intelligent financial advice will be available in $daysLeft days.

**Current Analysis (Rule-based):**
${_getFallbackAdvice(currentMonthCategories, previousMonthCategories, totalCurrentMonth, totalPreviousMonth)}

*💡 Tip: Smart analysis is limited to once per month to keep the service free. Upgrade to premium for unlimited intelligent insights!*''';
    }

    try {
      final response = await http.post(
        Uri.parse('$_geminiBaseUrl?key=$_geminiApiKey'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'maxOutputTokens': 500,
            'temperature': 0.7,
            'topP': 0.8,
          },
          'safetySettings': [
            {
              'category': 'HARM_CATEGORY_HARASSMENT',
              'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
            }
          ]
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final aiAdvice = data['candidates'][0]['content']['parts'][0]['text'].trim();
        
        // Mark request as used
        await _markAIRequestUsed();
        
        return '''📊 **Smart Financial Analysis**

$aiAdvice

*This analysis was generated using advanced algorithms. Next smart analysis available in 30 days.*''';
      } else {
        print('Gemini API Error: ${response.statusCode} - ${response.body}');
        return _getFallbackAdvice(currentMonthCategories, previousMonthCategories, totalCurrentMonth, totalPreviousMonth);
      }
    } catch (e) {
      print('Gemini API Error: $e');
      return _getFallbackAdvice(currentMonthCategories, previousMonthCategories, totalCurrentMonth, totalPreviousMonth);
    }
  }

  Future<bool> _canMakeAIRequest() async {
    final prefs = await SharedPreferences.getInstance();
    final lastRequestDate = prefs.getString(_lastRequestKey);
    
    if (lastRequestDate == null) {
      return true; // First time using AI
    }
    
    final lastRequest = DateTime.parse(lastRequestDate);
    final now = DateTime.now();
    final daysSinceLastRequest = now.difference(lastRequest).inDays;
    
    return daysSinceLastRequest >= 30; // 30 days = 1 month
  }

  Future<int> _getDaysUntilNextRequest() async {
    final prefs = await SharedPreferences.getInstance();
    final lastRequestDate = prefs.getString(_lastRequestKey);
    
    if (lastRequestDate == null) {
      return 0;
    }
    
    final lastRequest = DateTime.parse(lastRequestDate);
    final now = DateTime.now();
    final daysSinceLastRequest = now.difference(lastRequest).inDays;
    
    return 30 - daysSinceLastRequest;
  }

  Future<void> _markAIRequestUsed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastRequestKey, DateTime.now().toIso8601String());
  }

  Future<String> _getGeminiAdvice(String prompt) async {
    if (_geminiApiKey == 'your_gemini_api_key_here') {
      throw Exception('Gemini API key not configured');
    }

    final response = await http.post(
      Uri.parse('$_geminiBaseUrl?key=$_geminiApiKey'),
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {
                'text': prompt,
              }
            ]
          }
        ],
        'generationConfig': {
          'temperature': 0.7,
          'topK': 40,
          'topP': 0.95,
          'maxOutputTokens': 500,
        }
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['candidates'][0]['content']['parts'][0]['text'].toString().trim();
    } else {
      throw Exception('Gemini API error: ${response.statusCode} - ${response.body}');
    }
  }

  String _getFallbackAdvice(
    Map<String, double> currentMonth,
    Map<String, double> previousMonth,
    double currentTotal,
    double previousTotal,
  ) {
    final percentageChange = previousTotal > 0 
        ? ((currentTotal - previousTotal) / previousTotal * 100)
        : 0.0;

    final advice = StringBuffer();

    // Analysis
    if (percentageChange > 15) {
      advice.writeln('📈 Your spending increased by ${percentageChange.toStringAsFixed(1)}% this month, which is significant. Let\'s identify areas where you can optimize your budget.');
    } else if (percentageChange < -10) {
      advice.writeln('🎉 Great news! Your spending decreased by ${percentageChange.abs().toStringAsFixed(1)}% this month. You\'re making excellent progress with your financial discipline.');
    } else {
      advice.writeln('📊 Your spending is relatively stable with a ${percentageChange.toStringAsFixed(1)}% change from last month. Consistency is key to good financial management.');
    }

    advice.writeln();

    // Recommendations
    advice.writeln('💡 Recommendations:');
    
    // Find biggest increases
    final increases = <MapEntry<String, double>>[];
    for (final category in currentMonth.keys) {
      final current = currentMonth[category]!;
      final previous = previousMonth[category] ?? 0.0;
      if (previous > 0) {
        final change = ((current - previous) / previous) * 100;
        if (change > 20) {
          increases.add(MapEntry(category, change));
        }
      }
    }

    increases.sort((a, b) => b.value.compareTo(a.value));

    if (increases.isNotEmpty) {
      final topCategory = increases.first;
      advice.writeln('• Focus on reducing ${topCategory.key} expenses, which increased by ${topCategory.value.toStringAsFixed(1)}%');
    }

    advice.writeln('• Set up automated savings to pay yourself first');
    advice.writeln('• Review subscriptions and cancel unused services');
    advice.writeln('• Track daily expenses to maintain awareness');

    // Find decreases for positive reinforcement
    final decreases = <String>[];
    for (final category in previousMonth.keys) {
      final current = currentMonth[category] ?? 0.0;
      final previous = previousMonth[category]!;
      if (previous > 0) {
        final change = ((current - previous) / previous) * 100;
        if (change < -15) {
          decreases.add(category);
        }
      }
    }

    if (decreases.isNotEmpty) {
      advice.writeln();
      advice.writeln('👍 Keep up the great work reducing spending in: ${decreases.join(', ')}');
    }

    return advice.toString();
  }

  // Method to check if AI service is properly configured
  static bool isConfigured() {
    // AI services disabled for Amazon Appstore compliance
    return false;
  }

  // Method to get configuration instructions
  static String getConfigurationInstructions() {
    return '''📊 **Smart Financial Analysis Ready**

The app provides intelligent financial insights using advanced rule-based analysis algorithms.

**Current Status:** ✅ Ready to use
**Analysis Type:** Smart rule-based financial analysis
**Features:** 
• Spending pattern analysis
• Budget optimization recommendations  
• Personalized financial tips
• Category-based insights

*💡 The app uses sophisticated algorithms to provide personalized financial advice without requiring external AI services.*''';
  }
}
