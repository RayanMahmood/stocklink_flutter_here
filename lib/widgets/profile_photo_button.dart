import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/session_provider.dart';
import '../screens/shared/profile_screen.dart';

class ProfilePhotoButton extends StatelessWidget {
  const ProfilePhotoButton({super.key, this.radius = 16});

  final double radius;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionProvider>().profile;
    if (user == null) return const SizedBox.shrink();
    final url = user.profilePhotoUrl.trim();
    final name = user.displayName.trim();
    return IconButton(
      tooltip: 'View profile or change photo',
      padding: EdgeInsets.zero,
      onPressed: () => Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (page) =>
              ProfileScreen(onBack: () => Navigator.of(page).pop()),
        ),
      ),
      icon: Stack(
        children: [
          CircleAvatar(
            radius: radius,
            backgroundColor: Colors.white,
            foregroundImage: url.isEmpty ? null : NetworkImage(url),
            onForegroundImageError: url.isEmpty ? null : (_, __) {},
            child: Text(
                name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                style: TextStyle(
                    color: const Color(0xff006d69), fontSize: radius)),
          ),
          const Positioned(
            bottom: 0,
            right: 0,
            child: CircleAvatar(
              radius: 8,
              backgroundColor: Color(0xff006d69),
              child: Icon(Icons.camera_alt, size: 11, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
