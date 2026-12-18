import '../../theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/session_provider.dart';
import '../../widgets/demerit_status_card.dart';
import '../../widgets/order_ratings.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _uploading = false;

  Future<void> _changePhoto() async {
    final session = context.read<SessionProvider>();
    final uid = session.profile?.uid;
    if (uid == null || _uploading) return;
    setState(() => _uploading = true);
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (image == null || !mounted) return;
      await session.updateProfilePhoto(uid, image);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile photo updated.')),
        );
      }
    } on FormatException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update your profile photo.')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionProvider>().profile;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const StockLinkScreenTitle('My profile',
            icon: Icons.person_rounded),
        leading:
            widget.onBack == null ? null : BackButton(onPressed: widget.onBack),
      ),
      body: user == null
          ? const Center(child: Text('Sign in to view your profile.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DecoratedBox(
                  decoration: AppTheme.headerGradientDecoration(),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 42,
                          backgroundColor: AppTheme.surfaceElevated,
                          foregroundColor: AppTheme.blue,
                          foregroundImage: user.profilePhotoUrl.isEmpty
                              ? null
                              : NetworkImage(user.profilePhotoUrl),
                          onForegroundImageError:
                              user.profilePhotoUrl.isEmpty ? null : (_, __) {},
                          child: const Icon(Icons.person_outline, size: 42),
                        ),
                        const SizedBox(height: 12),
                        Text(user.displayName,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge
                                ?.copyWith(color: Colors.white)),
                        if (user.businessName.isNotEmpty)
                          Text(user.businessName,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Color(0xFFDBF3EF))),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppTheme.navy,
                          ),
                          onPressed: _uploading ? null : _changePhoto,
                          icon: const Icon(Icons.add_a_photo_outlined),
                          label: Text(_uploading
                              ? 'Uploading photo…'
                              : user.profilePhotoUrl.isEmpty
                                  ? 'Upload profile photo'
                                  : 'Change profile photo'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text('Account details',
                    style: Theme.of(context).textTheme.titleLarge),
                const Text('Contact an admin to update these details.',
                    style: TextStyle(color: AppTheme.textMuted)),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      _detail('Name', user.displayName),
                      _detail('Email', user.email),
                      _detail('Business', user.businessName),
                      _detail('Phone', user.phone),
                      _detail('Role', user.role),
                      _detail('Approval status', user.approvalStatus),
                      _detail('City', user.city),
                      _detail('Address', user.address),
                      if (user.role == 'transporter')
                        _detail('Vehicle number', user.vehicleNumber),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (user.role != 'admin') ...[
                  ReceivedRatings(key: ValueKey(user.uid), uid: user.uid),
                  DemeritStatusCard(user: user),
                ],
                if (widget.onBack == null) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => context.push('/orders'),
                    child: const Text('My orders and tracking'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => context.push('/notifications'),
                    child: const Text('Notifications'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () async {
                      await context.read<SessionProvider>().signOut();
                      if (context.mounted) context.go('/login');
                    },
                    child: const Text('Sign out'),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _detail(String label, String value) => ListTile(
        dense: true,
        title: Text(label,
            style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
        subtitle: Text(value.isEmpty ? 'Not provided' : value,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.navy)),
      );
}
