import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/app_models.dart';
import '../../../core/providers/preferences_provider.dart';
import '../../../core/services/gemini_live_service.dart';
import '../../../core/services/llm_router_service.dart';
import '../../../core/theme/app_theme.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _geminiController;
  late final TextEditingController _openAiController;

  @override
  void initState() {
    super.initState();
    _geminiController = TextEditingController();
    _openAiController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(userPreferencesProvider.notifier);
      _geminiController.text = notifier.geminiApiKey;
      _openAiController.text = notifier.openAiApiKey;
    });
  }

  @override
  void dispose() {
    _geminiController.dispose();
    _openAiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(userPreferencesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('설정'),
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(CupertinoIcons.chevron_back, size: 22),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        children: [
          _Section(title: '음성'),
          _VoiceGenderToggle(
            gender: p.gender,
            onChanged: (g) =>
                ref.read(userPreferencesProvider.notifier).setVoiceGender(g),
          ),

          const SizedBox(height: 32),
          _Section(title: '브리핑 내용'),
          _Toggle(
            title: '캘린더 일정',
            on: p.sourceCalendar,
            onChanged: (v) =>
                ref.read(userPreferencesProvider.notifier).setSourceCalendar(v),
          ),
          _Toggle(
            title: '날씨',
            on: p.sourceWeather,
            onChanged: (v) =>
                ref.read(userPreferencesProvider.notifier).setSourceWeather(v),
          ),
          _Toggle(
            title: '뉴스',
            on: p.sourceNews,
            onChanged: (v) =>
                ref.read(userPreferencesProvider.notifier).setSourceNews(v),
          ),
          _Toggle(
            title: '리마인더',
            on: p.sourceReminder,
            onChanged: (v) =>
                ref.read(userPreferencesProvider.notifier).setSourceReminder(v),
          ),

          const SizedBox(height: 32),
          _Section(title: 'API 키'),

          // Gemini (음성 + LLM 겸용)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'Gemini API 키 (음성 + AI 브리핑)',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: 14,
                  ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Google AI Studio에서 무료 API 키를 발급받으세요.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 12,
                    height: 1.4,
                  ),
            ),
          ),
          _ApiKeyField(
            controller: _geminiController,
            hint: 'Gemini API Key',
            onSave: _saveGeminiKey,
          ),

          const SizedBox(height: 20),

          // OpenAI (폴백)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'OpenAI API 키 (폴백)',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14),
            ),
          ),
          _ApiKeyField(
            controller: _openAiController,
            hint: 'sk-...',
            onSave: _saveOpenAiKey,
          ),

          const SizedBox(height: 20),
          _LlmStatusWidget(),

          const SizedBox(height: 32),
          _Section(title: '현재 설정'),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Goodmorning · ${p.gender == VoiceGender.female ? "여성" : "남성"} 목소리',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),

          const SizedBox(height: 48),
        ],
      ),
    );
  }

  void _saveGeminiKey() {
    final key = _geminiController.text.trim();
    ref.read(userPreferencesProvider.notifier).setGeminiApiKey(key);
    GeminiLiveService().setApiKey(key);
    LlmRouterService().setApiKey(LlmProvider.gemini, key);
    FocusScope.of(context).unfocus();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          key.isEmpty ? 'Gemini API 키가 제거되었습니다' : 'Gemini API 키가 저장되었습니다',
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: AppTheme.black4,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _saveOpenAiKey() {
    final key = _openAiController.text.trim();
    ref.read(userPreferencesProvider.notifier).setOpenAiApiKey(key);
    LlmRouterService().setApiKey(LlmProvider.openai, key);
    FocusScope.of(context).unfocus();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          key.isEmpty ? 'OpenAI API 키가 제거되었습니다' : 'OpenAI API 키가 저장되었습니다',
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: AppTheme.black4,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

class _ApiKeyField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final VoidCallback onSave;

  const _ApiKeyField({
    required this.controller,
    required this.hint,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppTheme.white15, width: 1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: controller,
        obscureText: true,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontSize: 14,
              fontFamily: 'monospace',
            ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: AppTheme.white15),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: InputBorder.none,
          suffixIcon: IconButton(
            icon: const Icon(CupertinoIcons.checkmark_circle,
                size: 20, color: AppTheme.accept),
            onPressed: onSave,
          ),
        ),
        onSubmitted: (_) => onSave(),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  const _Section({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 4),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 2,
            ),
      ),
    );
  }
}

class _VoiceGenderToggle extends StatelessWidget {
  final VoiceGender gender;
  final ValueChanged<VoiceGender> onChanged;

  const _VoiceGenderToggle({
    required this.gender,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: _GenderOption(
              label: '여성',
              icon: CupertinoIcons.person_crop_circle,
              selected: gender == VoiceGender.female,
              onTap: () => onChanged(VoiceGender.female),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _GenderOption(
              label: '남성',
              icon: CupertinoIcons.person_crop_circle_fill,
              selected: gender == VoiceGender.male,
              onTap: () => onChanged(VoiceGender.male),
            ),
          ),
        ],
      ),
    );
  }
}

class _GenderOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _GenderOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppTheme.white : AppTheme.white15,
            width: selected ? 1.5 : 0.5,
          ),
          color: selected ? AppTheme.white08 : Colors.transparent,
        ),
        child: Column(
          children: [
            Icon(icon, size: 28, color: selected ? AppTheme.white : AppTheme.white40),
            const SizedBox(height: 8),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? AppTheme.white : AppTheme.white70,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  final String title;
  final bool on;
  final ValueChanged<bool> onChanged;

  const _Toggle({
    required this.title,
    required this.on,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.white08, width: 0.5)),
      ),
      child: Row(
        children: [
          Text(title, style: Theme.of(context).textTheme.bodyLarge),
          const Spacer(),
          SizedBox(
            height: 28,
            child: Switch(value: on, onChanged: onChanged),
          ),
        ],
      ),
    );
  }
}

class _LlmStatusWidget extends StatelessWidget {
  static const _providerNames = {
    LlmProvider.gemini: 'Gemini Flash',
    LlmProvider.openai: 'GPT-4o-mini',
  };

  @override
  Widget build(BuildContext context) {
    final router = LlmRouterService();
    final active = router.activeProvider;
    final available = router.availableProviders;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: AppTheme.white08, width: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active != null ? AppTheme.accept : AppTheme.white15,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                active != null
                    ? '활성: ${_providerNames[active] ?? active.name}'
                    : '로컬 템플릿 사용 중',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontSize: 14,
                    ),
              ),
            ],
          ),
          if (available.length > 1) ...[
            const SizedBox(height: 6),
            Text(
              '폴백: ${available.skip(1).map((p) => _providerNames[p] ?? p.name).join(' → ')}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 12,
                  ),
            ),
          ],
          if (available.isEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'API 키를 입력하면 AI가 브리핑 스크립트를 생성합니다.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 12,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}
