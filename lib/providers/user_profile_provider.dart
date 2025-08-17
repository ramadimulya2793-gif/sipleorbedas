import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserProfileProvider extends ChangeNotifier {
  String? _name;
  String? _email;
  String? _phone;
  String? _address;
  String? _avatarUrl;

  String? get name => _name;
  String? get email => _email;
  String? get phone => _phone;
  String? get address => _address;
  String? get avatarUrl => _avatarUrl;

  final SupabaseClient _client = Supabase.instance.client;

  Future<void> loadUserProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    try {
      final profileData = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (profileData != null) {
        _name = profileData['name'] as String?;
        _email = profileData['email'] as String?;
        _phone = profileData['phone'] as String?;
        _address = profileData['address'] as String?;
        _avatarUrl = profileData['avatar_url'] as String?;
      } else {
        _name = user.email?.split('@')[0];
        _email = user.email;
        _phone = null;
        _address = null;
        _avatarUrl = null;
      }
      notifyListeners();
    } catch (e) {
      print('Error loading user profile: $e');
    }
  }

  Future<void> updateUserProfile(Map<String, dynamic> updatedData) async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    try {
      final response =
          await _client.from('profiles').update(updatedData).eq('id', user.id);

      if (response != null) {
        await loadUserProfile();
      }
    } catch (e) {
      print('Error updating user profile: $e');
    }
  }

  void setAvatarUrl(String? url) {
    _avatarUrl = url;
    notifyListeners();
  }
}
