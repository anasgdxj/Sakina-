import 'dart:convert';
import 'dart:io';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/sakeenah_theme.dart';

class MushafPageViewerScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final int initialPage;

  const MushafPageViewerScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.initialPage,
  });

  @override
  State<MushafPageViewerScreen> createState() => _MushafPageViewerScreenState();
}

class _MushafPageViewerScreenState extends State<MushafPageViewerScreen> {
  static const int _pageCount = 604;
  static const Duration _requestTimeout = Duration(seconds: 25);

  late final PageController _pageController;
  final Map<int, Future<String>> _pageRequests = <int, Future<String>>{};
  late int _currentPage;
  late double _sliderValue;
  bool _isImmersive = false;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(1, _pageCount).toInt();
    _sliderValue = _currentPage.toDouble();
    _pageController = PageController(initialPage: _currentPage - 1);
  }

  Future<void> _toggleImmersiveMode() async {
    final enable = !_isImmersive;
    try {
      await SystemChrome.setEnabledSystemUIMode(
        enable ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      );
      if (!mounted) return;
      setState(() => _isImmersive = enable);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isArabic
              ? 'تعذّر تغيير وضع ملء الشاشة على هذا الجهاز.'
              : 'Could not change full-screen mode on this device.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    if (_isImmersive) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    _pageController.dispose();
    _pageRequests.clear();
    super.dispose();
  }

  Uri _pageUri(int page) {
    return Uri.https(
      'api.islamic.app',
      '/v1/mushaf/page/$page.svg',
      const <String, String>{
        'font': 'uthmani',
        'theme': 'light',
        'width': '1100',
      },
    );
  }

  Future<String> _fetchPageSvg(int page) async {
    final uri = _pageUri(page);
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(uri).timeout(_requestTimeout);
      request.headers.set(HttpHeaders.acceptHeader, 'image/svg+xml');
      final response = await request.close().timeout(_requestTimeout);

      if (response.statusCode != HttpStatus.ok) {
        throw HttpException(
          'Mushaf page request failed with HTTP ${response.statusCode}.',
          uri: uri,
        );
      }
      if (response.contentLength > 8 * 1024 * 1024) {
        throw const FormatException('Mushaf page response exceeded the safe size limit.');
      }

      final svg = await response
          .transform(utf8.decoder)
          .join()
          .timeout(_requestTimeout);
      if (!svg.contains('<svg')) {
        throw const FormatException('The Mushaf service returned an invalid SVG document.');
      }
      return svg;
    } finally {
      client.close(force: true);
    }
  }

  Future<String> _pageSvg(int page) {
    return _pageRequests.putIfAbsent(page, () => _fetchPageSvg(page));
  }

  void _handlePageChanged(int index) {
    final page = index + 1;
    if (!mounted) return;
    setState(() {
      _currentPage = page;
      _sliderValue = page.toDouble();
    });

    // Keep only a small in-memory window around the current page.
    if (_pageRequests.length > 9) {
      final stalePages = _pageRequests.keys
          .where((cachedPage) => (cachedPage - page).abs() > 3)
          .toList(growable: false);
      for (final stalePage in stalePages) {
        _pageRequests.remove(stalePage);
      }
    }
  }

  void _jumpToPage(int page) {
    final target = page.clamp(1, _pageCount).toInt();
    if (!_pageController.hasClients) return;
    setState(() {
      _currentPage = target;
      _sliderValue = target.toDouble();
    });
    _pageController.jumpToPage(target - 1);
  }

  void _retryPage(int page) {
    setState(() {
      _pageRequests.remove(page);
    });
  }

  Widget _buildPage(int page) {
    final palette = widget.palette;
    return FutureBuilder<String>(
      key: ValueKey<int>(page),
      future: _pageSvg(page),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: palette.terracotta),
                const SizedBox(height: 12),
                Text(
                  widget.isArabic ? 'جارٍ تحميل صفحة المصحف…' : 'Loading Mushaf page…',
                  style: TextStyle(color: palette.inkMuted, fontSize: 13),
                ),
              ],
            ),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.cloud_off_rounded, size: 38, color: palette.terracotta),
                  const SizedBox(height: 12),
                  Text(
                    widget.isArabic
                        ? 'لم نتمكن من تحميل الصفحة. تأكد من اتصال الإنترنت ثم أعد المحاولة.'
                        : 'This page could not be loaded. Check your internet connection and retry.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: palette.ink, height: 1.5),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _retryPage(page),
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(widget.isArabic ? 'إعادة المحاولة' : 'Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 14),
          child: InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            boundaryMargin: const EdgeInsets.all(24),
            child: SizedBox.expand(
              child: SvgPicture.string(
                snapshot.data!,
                fit: BoxFit.contain,
                semanticsLabel: widget.isArabic
                    ? 'صفحة المصحف رقم $page'
                    : 'Mushaf page $page',
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final isArabic = widget.isArabic;
    final previousIcon = isArabic ? Icons.chevron_right_rounded : Icons.chevron_left_rounded;
    final nextIcon = isArabic ? Icons.chevron_left_rounded : Icons.chevron_right_rounded;

    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: isArabic ? 'إغلاق المصحف' : 'Close Mushaf',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: palette.ink),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isArabic ? 'مصحف المدينة المصوّر' : 'Madinah Mushaf',
                          style: TextStyle(
                            color: palette.ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          isArabic ? '604 صفحة • عرض كامل' : '604 pages • Full-page view',
                          style: TextStyle(color: palette.inkMuted, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: _isImmersive
                        ? (isArabic ? 'إظهار أشرطة النظام' : 'Show system bars')
                        : (isArabic ? 'ملء الشاشة' : 'Full screen'),
                    onPressed: _toggleImmersiveMode,
                    icon: Icon(
                      _isImmersive ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
                      color: palette.terracotta,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: palette.hairline),
                    ),
                    child: Text(
                      '$_currentPage / $_pageCount',
                      style: TextStyle(
                        color: palette.ink,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                reverse: isArabic,
                itemCount: _pageCount,
                onPageChanged: _handlePageChanged,
                itemBuilder: (context, index) => _buildPage(index + 1),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: BoxDecoration(
                color: palette.surface,
                border: Border(top: BorderSide(color: palette.hairline)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: isArabic ? 'الصفحة السابقة' : 'Previous page',
                        onPressed: _currentPage > 1
                            ? () => _pageController.previousPage(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOut,
                                )
                            : null,
                        icon: Icon(previousIcon, color: palette.terracotta),
                      ),
                      Expanded(
                        child: Slider(
                          min: 1,
                          max: _pageCount.toDouble(),
                          divisions: _pageCount - 1,
                          value: _sliderValue,
                          activeColor: palette.terracotta,
                          inactiveColor: palette.hairline,
                          onChanged: (value) => setState(() => _sliderValue = value),
                          onChangeEnd: (value) => _jumpToPage(value.round()),
                        ),
                      ),
                      IconButton(
                        tooltip: isArabic ? 'الصفحة التالية' : 'Next page',
                        onPressed: _currentPage < _pageCount
                            ? () => _pageController.nextPage(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOut,
                                )
                            : null,
                        icon: Icon(nextIcon, color: palette.terracotta),
                      ),
                    ],
                  ),
                  Text(
                    isArabic
                        ? 'الصفحات من islamic.app • يلزم الاتصال بالإنترنت'
                        : 'Pages provided by islamic.app • Internet connection required',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: palette.inkMuted, fontSize: 10.5),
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
