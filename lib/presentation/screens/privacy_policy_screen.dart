import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';

/// Shows the bundled privacy policy (`assets/legal/privacy_policy.md`) — the
/// same file that is hosted for the Play Console listing, so the in-app copy
/// and the public one can't drift apart.
class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  static const String _asset = 'assets/legal/privacy_policy.md';

  // Started once: creating this inside build() re-read the file and restarted
  // the spinner on every rebuild.
  late final Future<String> _policy = rootBundle.loadString(_asset);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundDark,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          AppStrings.drawerPrivacy,
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: FutureBuilder<String>(
        future: _policy,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                AppStrings.privacyLoadFailed,
                style: TextStyle(color: Colors.white70),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.white),
            );
          }
          return SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.xxl,
              ),
              children: _render(snapshot.data!),
            ),
          );
        },
      ),
    );
  }

  /// Renders the small Markdown subset the policy uses: `##`/`###` headings,
  /// `- ` bullets and plain paragraphs. The `#` title is dropped (the app bar
  /// already shows it).
  static List<Widget> _render(String markdown) {
    const body = TextStyle(color: Colors.white70, fontSize: 14.5, height: 1.5);
    final widgets = <Widget>[];
    final paragraph = <String>[];

    void flushParagraph() {
      if (paragraph.isEmpty) return;
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: SelectableText(paragraph.join(' '), style: body),
        ),
      );
      paragraph.clear();
    }

    for (final raw in markdown.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) {
        flushParagraph();
      } else if (line.startsWith('### ')) {
        flushParagraph();
        widgets.add(_heading(line.substring(4), 15.5, AppSpacing.sm));
      } else if (line.startsWith('## ')) {
        flushParagraph();
        widgets.add(_heading(line.substring(3), 18, AppSpacing.lg));
      } else if (line.startsWith('# ')) {
        flushParagraph();
      } else if (line.startsWith('- ')) {
        flushParagraph();
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('•  ', style: body),
                Expanded(child: SelectableText(line.substring(2), style: body)),
              ],
            ),
          ),
        );
      } else {
        paragraph.add(line);
      }
    }
    flushParagraph();
    return widgets;
  }

  static Widget _heading(String text, double size, double topGap) {
    return Padding(
      padding: EdgeInsets.only(top: topGap, bottom: AppSpacing.sm),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white,
          fontSize: size,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
