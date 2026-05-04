import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';
import 'avatar.dart';

class ProfileForm extends StatefulWidget {
  const ProfileForm({super.key});
  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  final _usernameController = TextEditingController();
  final _websiteController = TextEditingController();
  String? _avatarUrl;
  var _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  // Lecture du profil depuis Supabase
  Future<void> _loadProfile() async {
    try {
      final userId = supabase.auth.currentUser!.id;
      final data = await supabase.from('profiles').select().match({
        'id': userId,
      }).maybeSingle();

      if (data != null) {
        setState(() {
          _usernameController.text = data['username'] ?? '';
          _websiteController.text = data['website'] ?? '';
          _avatarUrl = data['avatar_url'];
        });
      }
    } catch (e) {
      if (mounted) context.showSnackBar('Error loading profile', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Sauvegarde via upsert
  Future<void> _saveProfile() async {
    setState(() => _loading = true);
    try {
      final userId = supabase.auth.currentUser!.id;
      await supabase.from('profiles').upsert({
        'id': userId,
        'username': _usernameController.text.trim(),
        'website': _websiteController.text.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      });
      if (mounted) context.showSnackBar('Profile saved!');
    } catch (e) {
      if (mounted) context.showSnackBar('Error saving profile', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mon Profil')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Avatar(
                  imageUrl: _avatarUrl,
                  onUpload: (imageUrl) async {
                    setState(() => _avatarUrl = imageUrl);
                    // Mise à jour immédiate de l'URL d'avatar en base
                    await supabase.from('profiles').upsert({
                      'id': supabase.auth.currentUser!.id,
                      'avatar_url': imageUrl,
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _usernameController,
                  decoration: const InputDecoration(labelText: 'Username'),
                ),
                TextField(
                  controller: _websiteController,
                  decoration: const InputDecoration(labelText: 'Website'),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _saveProfile,
                  child: const Text('Save Profile'),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => supabase.auth.signOut().then(
                    (_) => Navigator.pop(context),
                  ),
                  child: const Text('Sign Out'),
                ),
              ],
            ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _websiteController.dispose();
    super.dispose();
  }
}
