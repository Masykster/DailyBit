import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../domain/habit_analytics.dart';
import '../../providers/diary_provider.dart';
import '../../providers/habit_provider.dart';
import '../../services/backup_service.dart';
import '../../services/notification_service.dart';
import '../../services/profile_store.dart';
import '../../utils/app_toast.dart';

class MeView extends StatefulWidget {
  const MeView({super.key});

  @override
  State<MeView> createState() => _MeViewState();
}

class _MeViewState extends State<MeView> {
  bool _isBusyBackup = false;

  Future<void> _showEditProfileDialog() async {
    final profileStore = context.read<ProfileStore>();
    await showDialog<void>(
      context: context,
      builder: (_) => _EditProfileDialog(profileStore: profileStore),
    );
  }

  void _showClearDataDialog() {
    bool deleteTasks = false;
    bool deleteNotes = false;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(
                'Clear Data',
                style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Select the data you want to permanently delete from your device.',
                    style: GoogleFonts.nunito(color: Colors.grey.shade600, fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Delete Tasks', style: GoogleFonts.nunito()),
                    value: deleteTasks,
                    activeColor: const Color(0xFF6B9B85),
                    onChanged: (val) => setDialogState(() => deleteTasks = val ?? false),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Delete Notes', style: GoogleFonts.nunito()),
                    value: deleteNotes,
                    activeColor: const Color(0xFF6B9B85),
                    onChanged: (val) => setDialogState(() => deleteNotes = val ?? false),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('Cancel', style: GoogleFonts.nunito(color: Colors.grey.shade600)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () async {
                    final diaryProvider = context.read<DiaryProvider>();
                    final habitProvider = context.read<HabitProvider>();
                    Navigator.pop(ctx);

                    if (deleteNotes) {
                      await diaryProvider.deleteAllDiaryEntries();
                    }
                    if (deleteTasks) {
                      await habitProvider.deleteAllHabits();
                    }

                    if (!mounted) return;
                    if (deleteTasks || deleteNotes) {
                      AppToast.warning(
                        context,
                        deleteTasks && deleteNotes
                            ? 'Tasks dan Notes dihapus.'
                            : deleteTasks
                                ? 'Tasks dihapus.'
                                : 'Notes dihapus.',
                      );
                    } else {
                      AppToast.info(context, 'Tidak ada data yang dipilih.');
                    }
                  },
                  child: Text(
                    'Delete',
                    style: GoogleFonts.nunito(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showBackupDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Backup & Restore (JSON)',
            style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Export all your habits, logs, and diary entries to a local JSON file, or restore from an existing backup file.',
            style: GoogleFonts.nunito(color: Colors.grey.shade600, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: GoogleFonts.nunito(color: Colors.grey.shade600)),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.file_open, color: Colors.white, size: 18),
              label: Text(
                'Import',
                style: GoogleFonts.nunito(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                _confirmAndImportBackup();
              },
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.save_alt, color: Colors.white, size: 18),
              label: Text(
                'Export',
                style: GoogleFonts.nunito(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                _exportBackup();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _exportBackup() async {
    if (_isBusyBackup) return;
    final backupService = context.read<BackupService>();
    setState(() => _isBusyBackup = true);

    try {
      final jsonStr = await backupService.exportToJsonString();
      final bytes = Uint8List.fromList(utf8.encode(jsonStr));
      final stamp = DateFormat('yyyyMMdd').format(DateTime.now());
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Export DailyBit Backup',
        fileName: 'dailybit_backup_$stamp.json',
        bytes: bytes,
        mimeType: 'application/json',
      );
      if (!mounted) return;
      if (savedUri != null) {
        AppToast.success(context, 'Backup JSON berhasil disimpan!');
      }
    } catch (e) {
      if (!mounted) return;
      AppToast.error(context, 'Export gagal: $e');
    } finally {
      if (mounted) setState(() => _isBusyBackup = false);
    }
  }

  Future<void> _confirmAndImportBackup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Replace Local Data?',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Importing a JSON backup will replace all current habits, logs, and diary entries on this device.',
          style: GoogleFonts.nunito(color: Colors.grey.shade600, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: GoogleFonts.nunito(color: Colors.grey.shade600)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Continue',
              style: GoogleFonts.nunito(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _importBackup();
  }

  Future<void> _importBackup() async {
    if (_isBusyBackup) return;
    final backupService = context.read<BackupService>();
    final habitProvider = context.read<HabitProvider>();
    final diaryProvider = context.read<DiaryProvider>();
    setState(() => _isBusyBackup = true);

    try {
      final files = await FilePicker.pickFiles(
        dialogTitle: 'Select DailyBit Backup JSON',
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (files.isEmpty) return;

      final file = files.first;
      final size = await file.length();
      if (size != null && size > BackupService.maxBackupBytes) {
        throw const FormatException('Backup file exceeds 10 MB limit.');
      }

      final bytes = await file.readAsBytes();
      final rawJson = utf8.decode(bytes);
      final summary = await backupService.importFromJsonString(rawJson);

      await habitProvider.refreshAll();
      await diaryProvider.refreshAll();

      if (!mounted) return;
      AppToast.success(
        context,
        'Restored ${summary.habitsCount} habits, ${summary.logsCount} logs, ${summary.diaryEntriesCount} notes!',
      );
    } on FormatException catch (e) {
      if (!mounted) return;
      AppToast.error(context, 'File backup tidak valid: ${e.message}');
    } catch (e) {
      if (!mounted) return;
      AppToast.error(context, 'Import gagal: $e');
    } finally {
      if (mounted) setState(() => _isBusyBackup = false);
    }
  }

  Future<void> _toggleReminders(bool val) async {
    final profileStore = context.read<ProfileStore>();
    if (val) {
      final granted = await NotificationService.instance.requestPermission();
      if (granted) {
        await profileStore.setReminderSettings(enabled: true);
        await NotificationService.instance.scheduleDailyReminder(
          hour: profileStore.reminderHour,
          minute: profileStore.reminderMinute,
        );
        if (mounted) AppToast.success(context, 'Reminders enabled');
      } else {
        await profileStore.setReminderSettings(enabled: false);
        if (mounted) AppToast.warning(context, 'Permission denied');
      }
    } else {
      await profileStore.setReminderSettings(enabled: false);
      await NotificationService.instance.cancelAll();
      if (mounted) AppToast.info(context, 'Reminders disabled');
    }
  }

  Future<void> _pickReminderTime() async {
    final profileStore = context.read<ProfileStore>();
    final picked = await showTimePicker(
      context: context,
      initialTime: profileStore.reminderTime,
    );
    if (picked == null) return;

    await profileStore.setReminderSettings(
      hour: picked.hour,
      minute: picked.minute,
    );
    if (profileStore.notificationsEnabled) {
      await NotificationService.instance.scheduleDailyReminder(
        hour: picked.hour,
        minute: picked.minute,
      );
    }
    if (!mounted) return;
    final label = _formatTime(picked.hour, picked.minute);
    AppToast.success(context, 'Reminder set to $label');
  }

  String _formatTime(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final profileStore = context.watch<ProfileStore>();
    final hp = context.watch<HabitProvider>();
    final dp = context.watch<DiaryProvider>();
    final cs = Theme.of(context).colorScheme;
    final avatarImage = profileStore.avatarImage;

    final xp = HabitAnalytics.computeXp(
      completedLogsCount: hp.totalHabitsFinished,
      diaryEntriesCount: dp.diaryEntries.length,
      longestStreakDays: hp.longestStreak,
    );

    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'My Profile',
                style: GoogleFonts.fredoka(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Avatar Profile
            GestureDetector(
              onTap: _showEditProfileDialog,
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: const Color(0xFFD4EBE1),
                  shape: BoxShape.circle,
                  border: Border.all(color: cs.surface, width: 4),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  image: avatarImage != null
                      ? DecorationImage(image: avatarImage, fit: BoxFit.cover)
                      : null,
                ),
                child: avatarImage == null
                    ? const Icon(
                        Icons.person_outline,
                        size: 48,
                        color: Color(0xFF6B9B85),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  profileStore.displayName,
                  style: GoogleFonts.fredoka(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: _showEditProfileDialog,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Icon(Icons.edit, size: 18, color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ─── XP & LEVEL CARD ───
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF58CC02).withValues(alpha: 0.16),
                    const Color(0xFF1CB0F6).withValues(alpha: 0.12),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF58CC02).withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF58CC02),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'LVL ${xp.level}',
                              style: GoogleFonts.fredoka(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            xp.title,
                            style: GoogleFonts.fredoka(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: cs.onSurface,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${xp.totalXp} XP',
                        style: GoogleFonts.fredoka(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF58A700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: xp.progress,
                      minHeight: 8,
                      backgroundColor: cs.outlineVariant.withValues(alpha: 0.5),
                      valueColor: const AlwaysStoppedAnimation(Color(0xFF58CC02)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${xp.currentLevelXp} / ${xp.nextLevelXp} XP to Level ${xp.level + 1}',
                    style: GoogleFonts.nunito(fontSize: 11, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Stats Card
            Container(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem('assets/icons/streak_fire.svg', '${hp.currentStreak}', 'Day Streak'),
                  Container(width: 1, height: 36, color: Theme.of(context).dividerColor),
                  _buildStatItem('assets/icons/check_done.svg', '${hp.totalHabitsFinished}', 'Completed'),
                  Container(width: 1, height: 36, color: Theme.of(context).dividerColor),
                  _buildStatItem('assets/icons/total_habits.svg', '${hp.activeHabits.length}', 'Active'),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ─── THEME SWITCHER ───
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Appearance',
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _themeOptionChip(
                        context,
                        label: 'Light',
                        icon: Icons.light_mode_rounded,
                        mode: ThemeMode.light,
                        current: profileStore.themeMode,
                        onSelect: profileStore.setThemeMode,
                      ),
                      const SizedBox(width: 8),
                      _themeOptionChip(
                        context,
                        label: 'Dark',
                        icon: Icons.dark_mode_rounded,
                        mode: ThemeMode.dark,
                        current: profileStore.themeMode,
                        onSelect: profileStore.setThemeMode,
                      ),
                      const SizedBox(width: 8),
                      _themeOptionChip(
                        context,
                        label: 'System',
                        icon: Icons.brightness_auto_rounded,
                        mode: ThemeMode.system,
                        current: profileStore.themeMode,
                        onSelect: profileStore.setThemeMode,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Menu Options
            Container(
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
              ),
              child: Column(
                children: [
                  _buildMenuTile(
                    icon: Icons.import_export_rounded,
                    title: 'Backup & Restore (JSON)',
                    subtitle: _isBusyBackup ? 'Processing backup...' : 'Export or import local data',
                    iconColor: Colors.blueAccent,
                    onTap: _showBackupDialog,
                  ),
                  Divider(height: 1, color: Theme.of(context).dividerColor),
                  _buildSwitchTile(
                    icon: Icons.notifications_active_outlined,
                    title: 'Daily Reminders',
                    subtitle:
                        'Scheduled at ${_formatTime(profileStore.reminderHour, profileStore.reminderMinute)}',
                    iconColor: Colors.orange,
                    value: profileStore.notificationsEnabled,
                    onChanged: _toggleReminders,
                  ),
                  Divider(height: 1, color: Theme.of(context).dividerColor),
                  _buildMenuTile(
                    icon: Icons.schedule_rounded,
                    title: 'Reminder Time',
                    subtitle:
                        'Tap to change (${_formatTime(profileStore.reminderHour, profileStore.reminderMinute)})',
                    iconColor: const Color(0xFF58CC02),
                    onTap: _pickReminderTime,
                  ),
                  Divider(height: 1, color: Theme.of(context).dividerColor),
                  _buildMenuTile(
                    icon: Icons.delete_outline,
                    title: 'Clear Data',
                    subtitle: 'Delete tasks and notes',
                    iconColor: Colors.redAccent,
                    onTap: _showClearDataDialog,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            Text(
              'DailyBit v1.3.0 (Offline-First)',
              style: GoogleFonts.nunito(fontSize: 12, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 4),
            Text(
              'Build better habits, one day at a time.',
              style: GoogleFonts.nunito(
                fontSize: 11,
                color: cs.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 24),
          ].animate(interval: 40.ms).fade(duration: 300.ms).slideY(begin: 0.06, curve: Curves.easeOutQuad),
        ),
      ),
    );
  }

  Widget _themeOptionChip(
    BuildContext context, {
    required String label,
    required IconData icon,
    required ThemeMode mode,
    required ThemeMode current,
    required Future<void> Function(ThemeMode) onSelect,
  }) {
    final cs = Theme.of(context).colorScheme;
    final selected = mode == current;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onSelect(mode);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF58CC02) : cs.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? const Color(0xFF58CC02) : cs.outlineVariant,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: selected ? Colors.white : cs.onSurfaceVariant),
              const SizedBox(width: 5),
              Text(
                label,
                style: GoogleFonts.fredoka(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String svgAsset, String value, String label) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(svgAsset, width: 22, height: 22),
            const SizedBox(width: 6),
            Text(
              value,
              style: GoogleFonts.fredoka(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: cs.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.nunito(
            fontSize: 11,
            color: cs.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(
        title,
        style: GoogleFonts.nunito(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: cs.onSurface,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.nunito(fontSize: 12, color: cs.onSurfaceVariant),
      ),
      trailing: Icon(Icons.arrow_forward_ios, size: 15, color: cs.onSurfaceVariant),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final cs = Theme.of(context).colorScheme;
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      activeThumbColor: const Color(0xFF58CC02),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      secondary: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(
        title,
        style: GoogleFonts.nunito(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: cs.onSurface,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.nunito(fontSize: 12, color: cs.onSurfaceVariant),
      ),
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({required this.profileStore});

  final ProfileStore profileStore;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final TextEditingController _nameController;
  Uint8List? _pendingBytes;
  ImageProvider? _previewImage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profileStore.displayName);
    _previewImage = widget.profileStore.avatarImage;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 75,
    );
    if (pickedFile == null) return;
    final bytes = await pickedFile.readAsBytes();
    if (!mounted) return;
    setState(() {
      _pendingBytes = bytes;
      _previewImage = MemoryImage(bytes);
    });
  }

  Future<void> _save() async {
    await widget.profileStore.saveProfile(
      displayName: _nameController.text,
      avatarBytes: _pendingBytes,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('Edit Profile', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: _pickAvatar,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                shape: BoxShape.circle,
                image: _previewImage != null
                    ? DecorationImage(image: _previewImage!, fit: BoxFit.cover)
                    : null,
              ),
              child: _previewImage == null
                  ? const Icon(Icons.camera_alt, color: Colors.grey)
                  : null,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Display Name',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
