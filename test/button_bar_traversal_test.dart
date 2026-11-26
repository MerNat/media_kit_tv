import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit_tv/media_kit_tv.dart';

/// Same geometry as the controls' bottom area with the margins the Nimo
/// player passes: a full-width seek bar translated 16 px down so it overlaps
/// the button row by a few pixels, then the 56 px button row.
Widget _chrome({
  required bool wrapped,
  required FocusNode seek,
  required List<Widget> buttons,
  VoidCallback? onNavigate,
}) {
  final Widget row = Row(children: buttons);
  return MaterialApp(
    home: Scaffold(
      body: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Transform.translate(
            offset: const Offset(0, 16),
            child: Focus(
              focusNode: seek,
              child: Container(
                margin: const EdgeInsets.only(left: 16, right: 16, bottom: 4),
                child: const SizedBox(width: double.infinity, height: 36),
              ),
            ),
          ),
          Container(
            height: 56,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: wrapped
                ? MaterialTvButtonBarTraversal(
                    onNavigate: onNavigate,
                    child: row,
                  )
                : row,
          ),
        ],
      ),
    ),
  );
}

Widget _button(FocusNode node, {bool autofocus = false}) => IconButton(
      focusNode: node,
      autofocus: autofocus,
      onPressed: () {},
      // The theme's default `buttonBarButtonSize`.
      iconSize: 28,
      icon: const Icon(Icons.circle, size: 28),
    );

void main() {
  late FocusNode seek, prev, play, next, speed, sleep;

  setUp(() {
    seek = FocusNode(debugLabel: 'seek');
    prev = FocusNode(debugLabel: 'prev');
    play = FocusNode(debugLabel: 'play');
    next = FocusNode(debugLabel: 'next');
    speed = FocusNode(debugLabel: 'speed');
    sleep = FocusNode(debugLabel: 'sleep');
  });

  List<Widget> movie() => [
        _button(play, autofocus: true),
        const Spacer(),
        _button(speed),
        _button(sleep),
      ];

  List<Widget> series() => [
        _button(prev),
        _button(play, autofocus: true),
        _button(next),
        const Spacer(),
        _button(speed),
        _button(sleep),
      ];

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pump();
  }

  testWidgets('default traversal: Right from Play lands on the seek bar',
      (tester) async {
    await tester.pumpWidget(
        _chrome(wrapped: false, seek: seek, buttons: movie()));
    await tester.pump();
    expect(play.hasPrimaryFocus, isTrue);

    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(seek.hasPrimaryFocus, isTrue,
        reason: 'documents the bug the wrapper exists for');
  });

  testWidgets('movie: Left / Right stay in the row and stop at the ends',
      (tester) async {
    var navigations = 0;
    await tester.pumpWidget(_chrome(
      wrapped: true,
      seek: seek,
      buttons: movie(),
      onNavigate: () => navigations++,
    ));
    await tester.pump();
    expect(play.hasPrimaryFocus, isTrue);

    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(speed.hasPrimaryFocus, isTrue);
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(sleep.hasPrimaryFocus, isTrue);
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(sleep.hasPrimaryFocus, isTrue);

    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(speed.hasPrimaryFocus, isTrue);
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(play.hasPrimaryFocus, isTrue);
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(play.hasPrimaryFocus, isTrue);

    expect(navigations, 6);
  });

  testWidgets('series: Right from Skip Next reaches the right-hand buttons',
      (tester) async {
    await tester.pumpWidget(
        _chrome(wrapped: true, seek: seek, buttons: series()));
    await tester.pump();

    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(next.hasPrimaryFocus, isTrue);
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(speed.hasPrimaryFocus, isTrue);
    await press(tester, LogicalKeyboardKey.arrowLeft);
    await press(tester, LogicalKeyboardKey.arrowLeft);
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(prev.hasPrimaryFocus, isTrue);
  });

  testWidgets('Up still reaches the seek bar, and its arrows are untouched',
      (tester) async {
    var navigations = 0;
    await tester.pumpWidget(_chrome(
      wrapped: true,
      seek: seek,
      buttons: movie(),
      onNavigate: () => navigations++,
    ));
    await tester.pump();

    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(seek.hasPrimaryFocus, isTrue);
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(seek.hasPrimaryFocus, isFalse);
    expect(navigations, 0);
  });
}
