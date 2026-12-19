import 'dart:convert';
import 'dart:ui' show BoxHeightStyle;

import 'package:app_ui/app_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/l10n/preview_localizations.dart';

/// The screens every state is measured on: a phone, the same phone on its
/// side and a wide window (AC-R8).
const screens = [
  ('a phone', Size(390, 844)),
  ('a phone on its side', Size(844, 390)),
  ('a wide screen', Size(1280, 800)),
];

/// Loads the fonts of the design for the tests of a file.
///
/// The other tests draw with the font of the tests, whose square letters are
/// much wider than the condensed faces of the design: a text that shrinks to
/// its width shrinks there far more than a person ever sees. Fonts load for
/// a whole file of tests, so the checks of the screens live apart.
Future<void> loadAppFonts() async {
  final manifest = jsonDecode(
    await rootBundle.loadString('FontManifest.json'),
  ) as List<dynamic>;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final family = entry['family'] as String;
    if (!family.startsWith('packages/app_ui/')) continue;
    final loader = FontLoader(family);
    for (final font in (entry['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

/// Draws [screen], which is [size], in the light theme and in the dark one,
/// with the text at [textScale], and checks each time that nothing
/// overflows, that every control is 48 by 48 or more, both where it answers
/// and what it draws, and labelled, that no text is drawn under its least
/// size, that no word is broken across two lines, and that no text and no
/// control touches the artwork of a poster (AC-R8, G-U10).
Future<void> checkScreen(
  WidgetTester tester,
  Widget Function() screen,
  Size size, {
  double textScale = 1,
}) async {
  final localizations = previewLocalizations();
  final handle = tester.ensureSemantics();
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  for (final theme in [AppTheme.light, AppTheme.dark]) {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        locale: localizations.locale,
        localizationsDelegates: localizations.localizationsDelegates,
        supportedLocales: localizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child ?? const SizedBox.shrink(),
        ),
        home: Align(alignment: Alignment.topLeft, child: screen()),
      ),
    );
    await tester.pump(AppMotion.hold);
    await tester.pump(AppMotion.longest);

    expect(tester.takeException(), isNull, reason: theme.brightness.name);
    expect(undersizedControls(tester), isEmpty, reason: theme.brightness.name);
    expect(smallDrawnText(tester), isEmpty, reason: theme.brightness.name);
    expect(
      overlappingTexts(tester, find.byType(StatRadar)),
      isEmpty,
      reason: theme.brightness.name,
    );
    expect(
      textsAndControlsOnArtwork(tester),
      isEmpty,
      reason: theme.brightness.name,
    );
    expect(brokenWords(tester), isEmpty, reason: theme.brightness.name);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  }
  handle.dispose();
}

/// One line per control on screen whose touch area, or the surface that it
/// draws, is smaller than 48 on either side, after every scale above it
/// (AC-R8, G-U10).
///
/// It measures as `app_ui` measures its components: the surface is the
/// largest fill or outline that the control paints, or its share of the
/// outline around it. The icon buttons are measured like any other control.
List<String> undersizedControls(WidgetTester tester) => [
  for (final element in find.byType(Pressable).evaluate())
    for (final (part, size) in [
      ('touch area', _rectOf(element).size),
      ('surface', _surface(element).size),
    ])
      if (size.width < AppSizes.touchTarget - _rounding ||
          size.height < AppSizes.touchTarget - _rounding)
        '${(element.widget as Pressable).semanticLabel} $part: $size',
];

/// One line per text on screen that is drawn smaller than the least size of
/// its pane: 12 px, or 11 px in a compact one, after the text scaler and
/// every scale above it (AC-R8).
List<String> smallDrawnText(WidgetTester tester) => [
  for (final element in find.byType(RichText).evaluate())
    if (element.renderObject case final RenderParagraph paragraph)
      for (final (text, size) in _runsOf(paragraph.text))
        if (_drawnSize(paragraph, size) case final drawn
            when drawn < _leastSizeAt(element) - _rounding)
          '"$text" is drawn at ${drawn.toStringAsFixed(1)} px',
];

/// One line per word on screen that is drawn on two lines, like a label
/// of a switch squeezed into less room than it needs (AC-R8).
List<String> brokenWords(WidgetTester tester) => [
  for (final element in find.byType(RichText).evaluate())
    if (element.renderObject case final RenderParagraph paragraph)
      for (final word in RegExp(
        r'\S+',
      ).allMatches(paragraph.text.toPlainText()))
        if (_linesOf(paragraph, word.start, word.end) > 1)
          '"${word[0]}" is broken in "${paragraph.text.toPlainText()}"',
];

/// On how many lines [paragraph] draws its text from [start] to [end].
///
/// Each box takes the height of its whole line, so the parts of a word in
/// two sizes, like a value and its unit, share their top.
int _linesOf(RenderParagraph paragraph, int start, int end) => {
  for (final box in paragraph.getBoxesForSelection(
    TextSelection(baseOffset: start, extentOffset: end),
    boxHeightStyle: BoxHeightStyle.max,
  ))
    box.top.round(),
}.length;

/// One line per pair of texts under [within] that overlap on the screen,
/// like the figure of an axis of the radar and the name over it (AC-R8).
List<String> overlappingTexts(WidgetTester tester, Finder within) {
  final texts = [
    for (final element
        in find
            .descendant(of: within, matching: find.byType(RichText))
            .evaluate())
      if (element.renderObject case final RenderParagraph paragraph)
        (paragraph.text.toPlainText(), _rectOf(element).deflate(_rounding)),
  ];
  return [
    for (final (index, (text, rect)) in texts.indexed)
      for (final (other, otherRect) in texts.skip(index + 1))
        if (rect.overlaps(otherRect)) '"$text" overlaps "$other"',
  ];
}

/// One line per text or control on screen that touches the artwork of a
/// poster, whichever of the two is painted on top (AC-R8).
///
/// The artwork is the box it is drawn in, where the poster lays it out. A
/// text counts by the glyphs it draws and a control by its whole box, so a
/// control touched away from its label counts too. What the poster itself
/// draws, like its number and its name, is part of the design and does not
/// count.
List<String> textsAndControlsOnArtwork(WidgetTester tester) {
  final artworks = [
    for (final art in find.byType(PosterArt).evaluate()) _rectOf(art),
  ];
  final drawn = [
    for (final element in find.byType(RichText).evaluate())
      if (element.renderObject case final RenderParagraph paragraph)
        (element, '"${paragraph.text.toPlainText()}"', _glyphsOf(paragraph)),
    for (final element in find.byType(Pressable).evaluate())
      (
        element,
        'the control "${(element.widget as Pressable).semanticLabel}"',
        _rectOf(element),
      ),
  ];
  return [
    for (final (element, name, rect) in drawn)
      if (element.findAncestorWidgetOfExactType<Poster>() == null)
        for (final artwork in artworks)
          if (rect.deflate(_rounding).overlaps(artwork))
            '$name touches the artwork',
  ];
}

/// The box of the glyphs that [paragraph] draws, which can be much smaller
/// than its own box.
Rect _glyphsOf(RenderParagraph paragraph) {
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(
      baseOffset: 0,
      extentOffset: paragraph.text.toPlainText().length,
    ),
  );
  if (boxes.isEmpty) return Rect.zero;
  return MatrixUtils.transformRect(
    paragraph.getTransformTo(null),
    boxes
        .map((box) => box.toRect())
        .reduce((all, box) => all.expandToInclude(box)),
  );
}

/// What a size may lose to rounding, after the scales of a layout.
const _rounding = 0.01;

Rect _surface(Element control) {
  final painted = <Rect>[];
  void visit(Element element) {
    if (element.widget is Pressable && element != control) return;
    if (_paints(element.widget)) painted.add(_rectOf(element));
    element.visitChildren(visit);
  }

  visit(control);
  if (painted.isNotEmpty) {
    return painted.reduce(
      (largest, rect) => _area(rect) > _area(largest) ? rect : largest,
    );
  }
  Rect? outline;
  control.visitAncestorElements((ancestor) {
    if (_outlines(ancestor.widget)) outline = _rectOf(ancestor);
    return outline == null;
  });
  return outline?.intersect(_rectOf(control)) ?? Rect.zero;
}

bool _paints(Widget widget) => switch (widget) {
  ColoredBox(:final color) => color.a > 0,
  DecoratedBox(decoration: BoxDecoration(:final color, :final gradient)) =>
    (color?.a ?? 0) > 0 || gradient != null || _outlines(widget),
  DecoratedBox(decoration: ShapeDecoration(:final color, :final shape)) =>
    (color?.a ?? 0) > 0 ||
        (shape is OutlinedBorder && shape.side.style != BorderStyle.none),
  _ => false,
};

bool _outlines(Widget widget) =>
    widget is DecoratedBox &&
    widget.decoration is BoxDecoration &&
    (widget.decoration as BoxDecoration).border != null;

double _area(Rect rect) => rect.width * rect.height;

Rect _rectOf(Element element) {
  final box = element.findRenderObject()! as RenderBox;
  return MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
}

double _leastSizeAt(Element element) =>
    element.getInheritedWidgetOfExactType<AppDensity>()?.compact ?? false
    ? AppTextStyles.compactMinimumSize
    : AppTextStyles.minimumSize;

double _drawnSize(RenderParagraph paragraph, double size) =>
    paragraph.textScaler.scale(size) *
    MatrixUtils.transformRect(
      paragraph.getTransformTo(null),
      const Rect.fromLTWH(0, 0, 1, 1),
    ).height;

List<(String, double)> _runsOf(InlineSpan span, [double inherited = 14]) {
  final size = span.style?.fontSize ?? inherited;
  return [
    if (span case TextSpan(:final text?) when text.trim().isNotEmpty)
      (text, size),
    if (span case TextSpan(:final children?))
      for (final child in children) ..._runsOf(child, size),
  ];
}
