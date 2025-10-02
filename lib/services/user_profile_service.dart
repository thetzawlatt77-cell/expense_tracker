import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:expense_tracker/models/currency.dart';

class UserProfile {
  final String userId;
  final String? displayName;
  final String? email;
  final Currency defaultCurrency;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile({
    required this.userId,
    this.displayName,
    this.email,
    Currency? defaultCurrency,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : defaultCurrency = defaultCurrency ?? CurrencyData.defaultCurrency,
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'displayName': displayName,
      'email': email,
      'defaultCurrency': defaultCurrency.code,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory UserProfile.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return UserProfile(
      userId: data['userId'] ?? '',
      displayName: data['displayName'],
      email: data['email'],
      defaultCurrency: CurrencyData.getCurrencyByCode(data['defaultCurrency']) ?? CurrencyData.defaultCurrency,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
}

class UserProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _currentUserId => _auth.currentUser?.uid;
  CollectionReference get _profilesCollection => _firestore.collection('user_profiles');

  // Get user profile
  Future<UserProfile?> getUserProfile() async {
    if (_currentUserId == null) return null;

    try {
      final doc = await _profilesCollection.doc(_currentUserId).get();
      if (doc.exists) {
        return UserProfile.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting user profile: $e');
      return null;
    }
  }

  // Create or update user profile
  Future<void> saveUserProfile(UserProfile profile) async {
    try {
      await _profilesCollection.doc(profile.userId).set(profile.toMap());
    } catch (e) {
      print('Error saving user profile: $e');
      rethrow;
    }
  }

  // Update default currency
  Future<void> updateDefaultCurrency(Currency currency) async {
    if (_currentUserId == null) return;

    try {
      await _profilesCollection.doc(_currentUserId).update({
        'defaultCurrency': currency.code,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      print('Error updating default currency: $e');
      rethrow;
    }
  }

  // Get user's default currency
  Future<Currency> getDefaultCurrency() async {
    final profile = await getUserProfile();
    return profile?.defaultCurrency ?? CurrencyData.defaultCurrency;
  }

  // Update display name
  Future<void> updateDisplayName(String displayName) async {
    if (_currentUserId == null) return;

    try {
      await _profilesCollection.doc(_currentUserId).update({
        'displayName': displayName,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      print('Error updating display name: $e');
      rethrow;
    }
  }

  // Get user's display name (with fallback)
  Future<String> getDisplayName() async {
    final profile = await getUserProfile();
    
    if (profile?.displayName != null && profile!.displayName!.isNotEmpty) {
      return profile.displayName!;
    }
    
    // Fallback to email prefix
    final user = _auth.currentUser;
    if (user?.email != null) {
      return user!.email!.split('@')[0];
    }
    
    return 'User';
  }

  // Initialize user profile for new users
  Future<void> initializeUserProfile() async {
    if (_currentUserId == null) return;

    final user = _auth.currentUser;
    if (user == null) return;

    try {
      // Check if profile already exists
      final existingProfile = await getUserProfile();
      
      if (existingProfile != null) {
        // Profile exists, but check if display name needs updating
        if (existingProfile.displayName == null || existingProfile.displayName!.isEmpty) {
          String? displayName = user.displayName;
          
          // If displayName is null or empty, use email prefix as fallback
          if (displayName == null || displayName.isEmpty) {
            displayName = user.email?.split('@')[0];
          }
          
          if (displayName != null && displayName.isNotEmpty) {
            await updateDisplayName(displayName);
          }
        }
        return;
      }

      // Create new profile with proper display name
      String? displayName = user.displayName;
      
      // If displayName is null or empty, use email prefix as fallback
      if (displayName == null || displayName.isEmpty) {
        displayName = user.email?.split('@')[0];
      }
      
      final profile = UserProfile(
        userId: _currentUserId!,
        displayName: displayName,
        email: user.email,
        defaultCurrency: CurrencyData.defaultCurrency,
      );

      await saveUserProfile(profile);
    } catch (e) {
      print('Error initializing user profile: $e');
    }
  }
}
