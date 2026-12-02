import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Original vector artwork of two friends, a remote, and a very good movie.
/// The fixed view box scales to any display without downloading image assets.
class MovieNightIllustration extends StatelessWidget {
  const MovieNightIllustration({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: 'Two friends watching a movie with a remote and popcorn',
        child: const RepaintBoundary(
          child: AspectRatio(
            aspectRatio: 560 / 350,
            child: CustomPaint(painter: _MovieNightPainter()),
          ),
        ),
      );
}

class _MovieNightPainter extends CustomPainter {
  const _MovieNightPainter();

  static const _skin = Color(0xFFD9A17E);
  static const _skinLight = Color(0xFFF0C5A6);
  static const _hair = Color(0xFF17171E);
  static const _red = Color(0xFFE52D3C);
  static const _cream = Color(0xFFF0EAE4);
  static const _blue = Color(0xFF606F9C);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 560, size.height / 350);
    canvas.save();
    canvas.translate(
        (size.width - 560 * scale) / 2, (size.height - 350 * scale) / 2);
    canvas.scale(scale);

    // A pool of screen light, grounded by a soft oval rug.
    canvas.drawOval(
        const Rect.fromLTWH(45, 292, 467, 42),
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFF29242C), Color(0x0029242C)],
          ).createShader(const Rect.fromLTWH(45, 292, 467, 42)));
    _rect(canvas, 78, 306, 410, 1, const Color(0xFF39333B));

    // A widescreen movie, complete with its own landscape and play control.
    final screen = RRect.fromRectAndRadius(
        const Rect.fromLTWH(78, 22, 338, 190), const Radius.circular(12));
    canvas.drawRRect(screen, Paint()..color = const Color(0xFF44414C));
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(82, 26, 330, 180), const Radius.circular(9)));
    canvas.drawRect(
        const Rect.fromLTWH(82, 26, 330, 180),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF563D68), Color(0xFFD77E70), Color(0xFFF5BD8C)],
          ).createShader(const Rect.fromLTWH(82, 26, 330, 180)));
    canvas.drawCircle(
        const Offset(320, 79), 27, Paint()..color = const Color(0xFFF4CCAA));
    _path(
        canvas,
        const Color(0xFF67516F),
        (p) => p
          ..moveTo(80, 163)
          ..lineTo(151, 91)
          ..lineTo(225, 161)
          ..lineTo(282, 112)
          ..lineTo(383, 178)
          ..lineTo(420, 132)
          ..lineTo(420, 220)
          ..lineTo(80, 220));
    _path(
        canvas,
        const Color(0xFF352B49),
        (p) => p
          ..moveTo(76, 197)
          ..lineTo(202, 137)
          ..lineTo(300, 186)
          ..lineTo(360, 155)
          ..lineTo(422, 184)
          ..lineTo(422, 219)
          ..lineTo(76, 219));
    canvas.drawCircle(
        const Offset(247, 112), 28, Paint()..color = const Color(0x30FFFFFF));
    canvas.drawCircle(
        const Offset(247, 112),
        28,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0x80FFFFFF));
    _path(
        canvas,
        _cream,
        (p) => p
          ..moveTo(241, 101)
          ..lineTo(258, 112)
          ..lineTo(241, 123));
    _roundRect(canvas, 98, 189, 297, 3, 2, const Color(0x44FFFFFF));
    _roundRect(canvas, 98, 189, 111, 3, 2, _red);
    canvas.drawCircle(const Offset(209, 190.5), 3, Paint()..color = _cream);
    canvas.restore();
    _roundRect(canvas, 226, 212, 42, 5, 2, const Color(0xFF5D5664));

    // A floor lamp and plant frame the scene.
    _stroke(
        canvas,
        const Color(0xFF8C7A79),
        3,
        (p) => p
          ..moveTo(463, 117)
          ..lineTo(463, 301));
    _roundRect(canvas, 442, 300, 42, 5, 3, const Color(0xFF5C5058));
    _path(
        canvas,
        const Color(0xFFD4B5A1),
        (p) => p
          ..moveTo(447, 66)
          ..lineTo(480, 66)
          ..lineTo(496, 120)
          ..lineTo(429, 120));
    _path(
        canvas,
        const Color(0x0CFFD7A8),
        (p) => p
          ..moveTo(435, 122)
          ..lineTo(490, 122)
          ..lineTo(532, 300)
          ..lineTo(402, 300));
    _roundRect(canvas, 58, 270, 32, 36, 5, const Color(0xFF6F4D4F));
    _stroke(
        canvas,
        const Color(0xFF748D7F),
        3,
        (p) => p
          ..moveTo(74, 275)
          ..quadraticBezierTo(72, 238, 53, 219)
          ..moveTo(74, 265)
          ..quadraticBezierTo(78, 230, 91, 213));
    for (final leaf in [
      const Rect.fromLTWH(38, 224, 28, 12),
      const Rect.fromLTWH(66, 237, 26, 12),
      const Rect.fromLTWH(77, 212, 28, 13),
      const Rect.fromLTWH(49, 246, 24, 11),
    ]) {
      canvas.drawOval(leaf, Paint()..color = const Color(0xFF7F9B8A));
    }

    // Sofa and cushions.
    _roundRect(canvas, 135, 211, 271, 67, 18, const Color(0xFF513B48));
    _roundRect(canvas, 147, 215, 117, 54, 13, const Color(0xFF654553));
    _roundRect(canvas, 269, 215, 124, 54, 13, const Color(0xFF60414F));
    _roundRect(canvas, 132, 254, 278, 39, 12, const Color(0xFF755060));
    _roundRect(canvas, 124, 239, 29, 49, 9, const Color(0xFF8A5B6B));
    _roundRect(canvas, 391, 239, 28, 49, 9, const Color(0xFF8A5B6B));
    _roundRect(canvas, 147, 291, 9, 15, 2, const Color(0xFFB09B93));
    _roundRect(canvas, 389, 291, 9, 15, 2, const Color(0xFFB09B93));

    // First viewer: red sweatshirt, remote in hand, relaxed crossed legs.
    _path(
        canvas,
        _blue,
        (p) => p
          ..moveTo(179, 247)
          ..quadraticBezierTo(215, 244, 239, 251)
          ..lineTo(277, 289)
          ..lineTo(263, 301)
          ..lineTo(222, 273)
          ..lineTo(187, 272));
    _path(
        canvas,
        const Color(0xFF7A89AE),
        (p) => p
          ..moveTo(182, 255)
          ..lineTo(209, 261)
          ..lineTo(183, 296)
          ..lineTo(164, 292));
    _roundRect(canvas, 155, 291, 32, 12, 5, _cream);
    _roundRect(canvas, 262, 292, 30, 12, 5, _cream);
    _path(
        canvas,
        _red,
        (p) => p
          ..moveTo(181, 191)
          ..quadraticBezierTo(199, 179, 219, 193)
          ..quadraticBezierTo(232, 212, 231, 250)
          ..quadraticBezierTo(207, 263, 177, 248)
          ..lineTo(165, 216));
    _stroke(
        canvas,
        const Color(0xFFAD1E31),
        3,
        (p) => p
          ..moveTo(190, 208)
          ..lineTo(183, 239)
          ..lineTo(206, 245));
    _path(
        canvas,
        _red,
        (p) => p
          ..moveTo(216, 196)
          ..quadraticBezierTo(227, 196, 236, 221)
          ..lineTo(264, 208)
          ..lineTo(270, 218)
          ..quadraticBezierTo(242, 247, 229, 238)
          ..lineTo(213, 215));
    _roundRect(canvas, 259, 205, 20, 12, 6, _skin);
    canvas.save();
    canvas.translate(272, 203);
    canvas.rotate(-0.35);
    _roundRect(canvas, -4, -13, 10, 23, 3, _hair);
    canvas.drawCircle(const Offset(1, -7), 1.5, Paint()..color = _red);
    _rect(canvas, -1, 0, 4, 2, const Color(0xFF8E8E99));
    canvas.restore();
    _roundRect(canvas, 193, 177, 14, 20, 5, _skin);
    _roundRect(canvas, 184, 150, 31, 38, 13, _skin);
    _path(
        canvas,
        _hair,
        (p) => p
          ..moveTo(183, 172)
          ..quadraticBezierTo(172, 147, 189, 143)
          ..quadraticBezierTo(213, 136, 220, 156)
          ..lineTo(201, 155)
          ..lineTo(193, 170)
          ..lineTo(190, 163)
          ..lineTo(186, 165));
    canvas.drawCircle(const Offset(191, 171), 4, Paint()..color = _skin);
    _stroke(
        canvas,
        _hair,
        2,
        (p) => p
          ..moveTo(203, 168)
          ..lineTo(213, 168)
          ..lineTo(213, 174)
          ..lineTo(204, 174)
          ..close()
          ..moveTo(203, 169)
          ..lineTo(195, 166));

    // Second viewer: cream tee, dark trousers, and a striped popcorn tub.
    _path(
        canvas,
        const Color(0xFF343444),
        (p) => p
          ..moveTo(315, 247)
          ..lineTo(366, 246)
          ..quadraticBezierTo(375, 260, 361, 277)
          ..lineTo(348, 300)
          ..lineTo(333, 297)
          ..lineTo(341, 271)
          ..lineTo(323, 273)
          ..lineTo(308, 298)
          ..lineTo(291, 296));
    _roundRect(canvas, 285, 293, 28, 12, 5, const Color(0xFFAEAAB7));
    _roundRect(canvas, 331, 295, 31, 12, 5, const Color(0xFFAEAAB7));
    _path(
        canvas,
        _cream,
        (p) => p
          ..moveTo(318, 190)
          ..quadraticBezierTo(340, 180, 359, 195)
          ..lineTo(374, 225)
          ..lineTo(360, 232)
          ..lineTo(365, 252)
          ..quadraticBezierTo(341, 263, 310, 249)
          ..lineTo(307, 219)
          ..lineTo(297, 225)
          ..lineTo(291, 209));
    _stroke(
        canvas,
        const Color(0xFFC9BFBE),
        2,
        (p) => p
          ..moveTo(319, 211)
          ..lineTo(316, 233)
          ..moveTo(353, 209)
          ..lineTo(359, 230));
    _roundRect(canvas, 328, 177, 14, 20, 5, _skinLight);
    _roundRect(canvas, 321, 149, 31, 39, 13, _skinLight);
    _path(
        canvas,
        _hair,
        (p) => p
          ..moveTo(319, 168)
          ..quadraticBezierTo(308, 148, 324, 142)
          ..quadraticBezierTo(347, 134, 357, 150)
          ..lineTo(351, 163)
          ..lineTo(339, 157)
          ..lineTo(326, 161)
          ..lineTo(326, 175));
    canvas.drawCircle(const Offset(325, 171), 4, Paint()..color = _skinLight);
    _stroke(
        canvas,
        const Color(0xFF8D5E50),
        1.6,
        (p) => p
          ..moveTo(341, 178)
          ..quadraticBezierTo(346, 181, 349, 177));
    _stroke(
        canvas,
        _skinLight,
        10,
        (p) => p
          ..moveTo(301, 222)
          ..quadraticBezierTo(300, 238, 326, 235)
          ..moveTo(366, 226)
          ..lineTo(347, 238));
    _path(
        canvas,
        _red,
        (p) => p
          ..moveTo(324, 225)
          ..lineTo(350, 225)
          ..lineTo(346, 253)
          ..lineTo(328, 253));
    _path(
        canvas,
        _cream,
        (p) => p
          ..moveTo(330, 225)
          ..lineTo(335, 225)
          ..lineTo(336, 253)
          ..lineTo(332, 253));
    _path(
        canvas,
        _cream,
        (p) => p
          ..moveTo(342, 225)
          ..lineTo(346, 225)
          ..lineTo(342, 253)
          ..lineTo(339, 253));
    for (var i = 0; i < 7; i++) {
      canvas.drawCircle(Offset(327 + i * 3.5, 224 - (i % 2) * 3), 4,
          Paint()..color = const Color(0xFFFFE3AF));
    }

    // Small floating film tiles finish the composition.
    canvas.save();
    canvas.translate(437, 184);
    canvas.rotate(0.15);
    _roundRect(canvas, 0, 0, 53, 43, 9, const Color(0xFF322930));
    _roundRect(canvas, 0, 0, 53, 10, 3, const Color(0xFF7C626B));
    for (var i = 0; i < 4; i++) {
      _path(
          canvas,
          const Color(0xFFD6C6C6),
          (p) => p
            ..moveTo(5 + i * 13, 0)
            ..lineTo(11 + i * 13, 0)
            ..lineTo(6 + i * 13, 10)
            ..lineTo(i * 13 - 1, 10));
    }
    _path(
        canvas,
        _red,
        (p) => p
          ..moveTo(23, 18)
          ..lineTo(34, 25)
          ..lineTo(23, 32));
    canvas.restore();
    _stroke(
        canvas,
        const Color(0xFFAA827D),
        2,
        (p) => p
          ..moveTo(50, 94)
          ..lineTo(50, 106)
          ..moveTo(44, 100)
          ..lineTo(56, 100)
          ..moveTo(432, 40)
          ..lineTo(432, 48)
          ..moveTo(428, 44)
          ..lineTo(436, 44));
    canvas.restore();
  }

  void _rect(
          Canvas canvas, double x, double y, double w, double h, Color color) =>
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = color);

  void _roundRect(Canvas canvas, double x, double y, double w, double h,
          double radius, Color color) =>
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, y, w, h), Radius.circular(radius)),
          Paint()..color = color);

  void _path(Canvas canvas, Color color, void Function(Path) draw) {
    final path = Path();
    draw(path);
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _stroke(
      Canvas canvas, Color color, double width, void Function(Path) draw) {
    final path = Path();
    draw(path);
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(covariant _MovieNightPainter oldDelegate) => false;
}
