import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../data/offline_corpus.dart';
import '../theme/sakinah_tokens.dart';

class ShareAyahSheet extends StatelessWidget {
  final OfflineSurah surah;
  final OfflineAyah ayah;
  final String languageCode;

  const ShareAyahSheet({
    super.key,
    required this.surah,
    required this.ayah,
    required this.languageCode,
  });

  static Future<void> show(
    BuildContext context, {
    required OfflineSurah surah,
    required OfflineAyah ayah,
    required String languageCode,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => ShareAyahSheet(
        surah: surah,
        ayah: ayah,
        languageCode: languageCode,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    final isAr = languageCode == 'ar';
    final shareText =
        '﴿${ayah.uthmaniText}﴾\n[${surah.nameAr} : ${ayah.ayahNumber}]\n\n${ayah.tafsirAr}\n\n— سَكِينَة';

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewPaddingOf(context).bottom + 12,
        left: 16,
        right: 16,
      ),
      child: SakinahSurface(
        radius: 24,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  isAr ? 'بطاقة مشاركة الآية' : 'Share Ayah Card',
                  style: SakinahType.ui(
                    size: 16,
                    weight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                const Spacer(),
                SakinahPressScale(
                  onTap: () => Navigator.of(context).pop(),
                  child: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    size: 22,
                    color: palette.textTertiary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: palette.background,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: palette.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '﴿ ${ayah.uthmaniText} ﴾',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: SakinahType.quran(
                      size: 24,
                      color: palette.textPrimary,
                      height: 2.05,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ayah.tafsirAr,
                    textAlign: TextAlign.center,
                    style: SakinahType.ui(
                      size: 13,
                      color: palette.textSecondary,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${surah.nameAr} · ${ayah.ayahNumber}',
                        style: SakinahType.numeric(
                          size: 12,
                          weight: FontWeight.w600,
                          color: palette.accent,
                        ),
                      ),
                      Text(
                        'سَكِينَة',
                        style: SakinahType.ui(
                          size: 12,
                          weight: FontWeight.w700,
                          color: palette.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SakinahPressScale(
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: shareText));
                      if (context.mounted) {
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isAr ? 'تم نسخ الآية' : 'Ayah copied',
                            ),
                          ),
                        );
                      }
                    },
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: palette.surfaceSecondary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            CupertinoIcons.doc_on_doc,
                            size: 16,
                            color: palette.textPrimary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isAr ? 'نسخ' : 'Copy',
                            style: SakinahType.ui(
                              size: 14,
                              weight: FontWeight.w600,
                              color: palette.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SakinahPressScale(
                    onTap: () async {
                      await AndroidNativeBridge.shareLocalNoteOrFile(
                        title: '${surah.nameAr} : ${ayah.ayahNumber}',
                        content: shareText,
                      );
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: palette.accent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            CupertinoIcons.share,
                            size: 16,
                            color: palette.isDark
                                ? const Color(0xFF0C0D10)
                                : Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isAr ? 'مشاركة' : 'Share',
                            style: SakinahType.ui(
                              size: 14,
                              weight: FontWeight.w700,
                              color: palette.isDark
                                  ? const Color(0xFF0C0D10)
                                  : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
