import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/auth_service.dart';
import '../../services/storage_service.dart';
import '../attendance/attendance_screen.dart';
import '../beats/nearby_retailers_screen.dart';
import '../expenses/expenses_screen.dart';
import '../leaves/leaves_screen.dart';
import '../targets/targets_screen.dart';
import '../travel/travel_hub_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _biometricEnabled = false;
  bool _uploadingAvatar = false;
  bool _avatarLoadFailed = false;
  String? _avatarBaseOrigin;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final storage = context.read<StorageService>();
    final bio = await storage.isBiometricEnabled();
    final baseUrl = await storage.getBaseUrl();
    final origin = baseUrl.replaceFirst(RegExp(r'/api(/mobile|/v1/employee)?/?$'), '');
    if (mounted) {
      setState(() {
        _biometricEnabled = bio;
        _avatarBaseOrigin = origin;
      });
    }
  }

  String? _resolveAvatarUrl(String? rawPath) {
    if (rawPath == null || rawPath.trim().isEmpty) return null;
    if (rawPath.startsWith('http://') || rawPath.startsWith('https://')) {
      return rawPath;
    }
    if (_avatarBaseOrigin == null) return null;
    final clean = rawPath.startsWith('/') ? rawPath : '/$rawPath';
    return '$_avatarBaseOrigin$clean';
  }

  Future<void> _pickAndUploadAvatar() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take Photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 900,
        maxHeight: 900,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      setState(() => _uploadingAvatar = true);
      final auth = context.read<AuthProvider>();
      final ok = await auth.uploadAvatar(picked.path);
      if (mounted) {
        if (ok) _avatarLoadFailed = false;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? 'Profile photo updated'
                  : (auth.error ?? 'Failed to upload profile photo'),
            ),
            backgroundColor: ok ? NexColors.success : NexColors.danger,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not select image: $e'),
            backgroundColor: NexColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    final storage = context.read<StorageService>();
    if (value) {
      try {
        final localAuth = LocalAuthentication();
        final canCheck = await localAuth.canCheckBiometrics ||
            await localAuth.isDeviceSupported();
        if (!canCheck) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Biometric lock is not configured on this device'),
              ),
            );
          }
          return;
        }
        final ok = await localAuth.authenticate(
          localizedReason: 'Enable biometric unlock for NexSales',
        );
        if (!ok) return;
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unable to verify device biometrics'),
            ),
          );
        }
        return;
      }
    }
    await storage.setBiometricEnabled(value);
    if (mounted) setState(() => _biometricEnabled = value);
  }

  Future<void> _showEditProfileDialog(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final emp = auth.employee;
    final phoneCtrl = TextEditingController(text: emp?.phone ?? '');
    final addressCtrl = TextEditingController(text: emp?.address ?? '');
    final cityCtrl = TextEditingController(text: emp?.city ?? '');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: addressCtrl,
                decoration: const InputDecoration(labelText: 'Address'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: cityCtrl,
                decoration: const InputDecoration(labelText: 'City'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final ok = await auth.updateProfile({
                'phone': phoneCtrl.text.trim(),
                'address': addressCtrl.text.trim(),
                'city': cityCtrl.text.trim(),
              });
              if (ctx.mounted) {
                Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? 'Profile updated'
                            : (auth.error ?? 'Failed to update profile'),
                      ),
                      backgroundColor: ok ? NexColors.success : NexColors.danger,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(minimumSize: const Size(90, 40)),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showChangePasswordDialog(BuildContext context) async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current Password'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newCtrl,
              obscureText: true,
              decoration:
                  const InputDecoration(labelText: 'New Password (min 6 chars)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await context.read<AuthService>().changePassword(
                      currentPassword: currentCtrl.text,
                      newPassword: newCtrl.text,
                    );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Password changed successfully'),
                        backgroundColor: NexColors.success,
                      ),
                    );
                  }
                }
              } on ApiException catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                      content: Text(e.message),
                      backgroundColor: NexColors.danger,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(minimumSize: const Size(90, 40)),
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final emp = auth.employee;
    final user = auth.user;

    final displayName = emp?.fullName.isNotEmpty == true
        ? emp!.fullName
        : (user?.name ?? 'Field Executive');
    final initials = displayName
        .split(' ')
        .where((e) => e.isNotEmpty)
        .take(2)
        .map((e) => e[0].toUpperCase())
        .join();
    final rawAvatarUrl = _resolveAvatarUrl(emp?.profileImage);
    final avatarUrl = _avatarLoadFailed ? null : rawAvatarUrl;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            tooltip: 'Edit Profile',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _showEditProfileDialog(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            _loadPrefs(),
            context.read<AuthProvider>().refreshProfile(),
          ]);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Hero Profile Card with Avatar Upload
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary.withValues(alpha: 0.22),
                    NexColors.info.withValues(alpha: 0.08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      GestureDetector(
                        onTap: _uploadingAvatar ? null : _pickAndUploadAvatar,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.colorScheme.primary,
                              width: 2,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 42,
                            backgroundColor:
                                theme.colorScheme.primary.withValues(alpha: 0.16),
                            backgroundImage: avatarUrl != null
                                ? NetworkImage(avatarUrl)
                                : null,
                            onBackgroundImageError: avatarUrl != null
                                ? (_, __) {
                                    if (mounted) {
                                      setState(() => _avatarLoadFailed = true);
                                    }
                                  }
                                : null,
                            child: _uploadingAvatar
                                ? const CircularProgressIndicator(strokeWidth: 2.5)
                                : avatarUrl == null
                                    ? Text(
                                        initials.isEmpty ? 'E' : initials,
                                        style: TextStyle(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 24,
                                        ),
                                      )
                                    : null,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: InkWell(
                          onTap: _uploadingAvatar ? null : _pickAndUploadAvatar,
                          child: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: theme.scaffoldBackgroundColor,
                                width: 2,
                              ),
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    displayName,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${emp?.designation?.isNotEmpty == true ? emp!.designation : (user?.role ?? 'Sales Officer')} • ${emp?.employeeCode ?? user?.username ?? ''}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      if (emp?.branch != null && emp!.branch!.isNotEmpty)
                        _ProfileChip(
                          icon: Icons.apartment_rounded,
                          label: emp.branch!,
                        ),
                      if (emp?.phone != null && emp!.phone.isNotEmpty)
                        _ProfileChip(
                          icon: Icons.phone_outlined,
                          label: emp.phone,
                        ),
                      if ((emp?.email ?? user?.email ?? '').isNotEmpty)
                        _ProfileChip(
                          icon: Icons.email_outlined,
                          label: emp?.email ?? user?.email ?? '',
                        ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                'FIELD WORKSPACE',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ),
            Card(
              child: Column(
                children: [
                  _NavTile(
                    icon: Icons.track_changes_rounded,
                    color: NexColors.info,
                    title: 'Targets & Performance',
                    subtitle: 'Monthly sales quotas and achievement progress',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const TargetsScreen()),
                    ),
                  ),
                  const Divider(),
                  _NavTile(
                    icon: Icons.flight_takeoff_outlined,
                    color: NexColors.primary,
                    title: 'Travel & Allowance',
                    subtitle: 'Local KM allowance & business travel claims',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const TravelHubScreen()),
                    ),
                  ),
                  const Divider(),
                  _NavTile(
                    icon: Icons.account_balance_wallet_outlined,
                    color: NexColors.success,
                    title: 'Expense Claims',
                    subtitle: 'Submit receipts and track reimbursements',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ExpensesScreen()),
                    ),
                  ),
                  const Divider(),
                  _NavTile(
                    icon: Icons.near_me_outlined,
                    color: NexColors.warning,
                    title: 'Nearby Retailers',
                    subtitle: 'Location-sorted stores in your beat',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NearbyRetailersScreen(),
                      ),
                    ),
                  ),
                  const Divider(),
                  _NavTile(
                    icon: Icons.access_time_rounded,
                    color: NexColors.info,
                    title: 'Attendance & Corrections',
                    subtitle: 'Daily check-in logs & regularization',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AttendanceScreen()),
                    ),
                  ),
                  const Divider(),
                  _NavTile(
                    icon: Icons.event_note_rounded,
                    color: NexColors.primary,
                    title: 'Leave Requests',
                    subtitle: 'Apply for leave and track approval status',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LeavesScreen()),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                'SECURITY & ACCOUNT',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.fingerprint_rounded),
                    title: const Text('Biometric Unlock'),
                    subtitle: const Text('Protect app access with fingerprint or face ID'),
                    value: _biometricEnabled,
                    onChanged: _toggleBiometric,
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.lock_reset_rounded),
                    title: const Text('Change Password'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _showChangePasswordDialog(context),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),
            OutlinedButton.icon(
              onPressed: () async {
                context.read<DashboardProvider>().reset();
                await context.read<AuthProvider>().logout();
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: NexColors.danger,
                side: const BorderSide(color: NexColors.danger),
                minimumSize: const Size(double.infinity, 48),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sign Out'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _ProfileChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ProfileChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: theme.colorScheme.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _NavTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11.5)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
