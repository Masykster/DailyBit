import 'package:chiclet/chiclet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/diary_entry.dart';
import '../../providers/diary_provider.dart';
import '../../utils/app_toast.dart';
import '../../widgets/diary_widgets.dart';

class DiaryEditorScreen extends StatefulWidget {
  const DiaryEditorScreen({super.key, this.editEntry});

  final DiaryEntry? editEntry;

  @override
  State<DiaryEditorScreen> createState() => _DiaryEditorScreenState();
}

class _DiaryEditorScreenState extends State<DiaryEditorScreen> {
  static const List<String> _guidedPrompts = [
    'One win today:',
    'Grateful for:',
    'What I learned:',
    'Energy drain:',
  ];

  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  late int _selectedMood;
  late DateTime _selectedDate;
  int _wordCount = 0;

  @override
  void initState() {
    super.initState();
    final edit = widget.editEntry;
    _titleController = TextEditingController(text: edit?.title ?? '');
    _bodyController = TextEditingController(text: edit?.body ?? '');
    _selectedMood = edit?.moodLevel.clamp(1, 5) ?? 4;
    _selectedDate = (edit != null ? DateTime.tryParse(edit.date) : null) ?? DateTime.now();
    _wordCount = _countWords(_bodyController.text);
    _bodyController.addListener(_onBodyChanged);
  }

  @override
  void dispose() {
    _bodyController.removeListener(_onBodyChanged);
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _onBodyChanged() {
    final next = _countWords(_bodyController.text);
    if (next != _wordCount) {
      setState(() => _wordCount = next);
    }
  }

  int _countWords(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(RegExp(r'\s+')).length;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isAfter(now) ? now : _selectedDate,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  void _insertPrompt(String prompt) {
    HapticFeedback.selectionClick();
    final current = _bodyController.text;
    final prefix = current.trim().isEmpty ? '' : '\n\n';
    final nextText = '$current$prefix$prompt ';
    _bodyController.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: nextText.length),
    );
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();
    if (title.isEmpty && body.isEmpty) {
      AppToast.warning(context, 'Tulis judul atau catatan dulu ya');
      return;
    }

    await HapticFeedback.mediumImpact();
    final mood = kMoodData[_selectedMood - 1];
    final dateIso = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final dateLabel = DateFormat('EEEE, MMM d').format(_selectedDate);

    if (!mounted) return;
    final diaryProvider = context.read<DiaryProvider>();

    if (widget.editEntry != null) {
      final updated = DiaryEntry(
        id: widget.editEntry!.id,
        date: dateIso,
        dateLabel: dateLabel,
        emoji: mood['asset'] as String,
        emojiColorHex: mood['color'] as int,
        moodLevel: _selectedMood,
        title: title,
        body: body,
      );
      await diaryProvider.updateDiaryEntry(updated);
    } else {
      final newEntry = DiaryEntry(
        id: 0,
        date: dateIso,
        dateLabel: dateLabel,
        emoji: mood['asset'] as String,
        emojiColorHex: mood['color'] as int,
        moodLevel: _selectedMood,
        title: title,
        body: body,
      );
      await diaryProvider.addDiaryEntry(newEntry);
    }

    if (!mounted) return;
    AppToast.success(context, 'Catatan disimpan!');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isEditing = widget.editEntry != null;
    final selectedMoodData = kMoodData[_selectedMood - 1];
    final selectedMoodColor = Color(selectedMoodData['color'] as int);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close, color: cs.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isEditing ? 'Edit Note' : 'New Diary Note',
          style: GoogleFonts.fredoka(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: cs.onSurface,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              avatar: const Icon(Icons.calendar_today_rounded, size: 14),
              label: Text(
                DateFormat('MMM d, yyyy').format(_selectedDate),
                style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              onPressed: _pickDate,
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Mood Picker Row
                    Text(
                      'HOW ARE YOU FEELING?',
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: cs.onSurfaceVariant,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: kMoodData.map((m) {
                              final level = m['level'] as int;
                              final isSelected = _selectedMood == level;
                              final moodColor = Color(m['color'] as int);
                              return GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _selectedMood = level);
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? moodColor.withValues(alpha: 0.16)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isSelected ? moodColor : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                  child: buildEmoji(m['asset'] as String, size: 32),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            selectedMoodData['label'] as String,
                            style: GoogleFonts.fredoka(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: selectedMoodColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Guided Prompts
                    Text(
                      'QUICK PROMPTS',
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: cs.onSurfaceVariant,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _guidedPrompts.map((prompt) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ActionChip(
                              label: Text(
                                prompt,
                                style: GoogleFonts.nunito(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: cs.onSurface,
                                ),
                              ),
                              backgroundColor: cs.surface,
                              side: BorderSide(color: cs.outlineVariant),
                              onPressed: () => _insertPrompt(prompt),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Title & Body
                    TextField(
                      controller: _titleController,
                      style: GoogleFonts.fredoka(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Note title...',
                        hintStyle: GoogleFonts.fredoka(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: cs.onSurfaceVariant.withValues(alpha: 0.45),
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                    Divider(color: cs.outlineVariant.withValues(alpha: 0.6)),
                    TextField(
                      controller: _bodyController,
                      minLines: 8,
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      style: GoogleFonts.nunito(
                        fontSize: 15,
                        color: cs.onSurface,
                        height: 1.6,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Write your thoughts, reflections, or wins...',
                        hintStyle: GoogleFonts.nunito(
                          fontSize: 15,
                          color: cs.onSurfaceVariant.withValues(alpha: 0.55),
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Save Bar
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
              decoration: BoxDecoration(
                color: cs.surface,
                border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5))),
              ),
              child: Row(
                children: [
                  Text(
                    '$_wordCount ${_wordCount == 1 ? 'word' : 'words'}',
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 150,
                    child: ChicletAnimatedButton(
                      onPressed: _save,
                      height: 46,
                      buttonHeight: 4,
                      borderRadius: 12,
                      backgroundColor: const Color(0xFF58CC02),
                      buttonColor: const Color(0xFF58A700),
                      child: Text(
                        isEditing ? 'UPDATE' : 'SAVE NOTE',
                        style: GoogleFonts.fredoka(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
