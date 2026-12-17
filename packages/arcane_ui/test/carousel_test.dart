import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test(
    'the cycle duration covers every item and preserves fractional travel',
    () {
      final motion = CarouselMotion();
      motion.advance(.5, 4, 8);
      expect(motion.position, .25);
      expect(
        [for (var i = 0; i < 4; i++) motion.slot(i, 4)],
        [-.25, .75, 1.75, 2.75],
      );
      motion.advance(7, 4, 8);
      expect(motion.slot(3, 4), -.75);
      expect(motion.slot(0, 4), .25);
      expect(motion.nearest(4), 0);
      motion.advance(.5, 4, 8);
      expect(motion.position, 0);
      motion.advance(2, 4, 0);
      expect(motion.position, 0);
    },
  );

  test(
    'dragging pauses motion, wraps in both directions and delays resumption',
    () {
      final motion = CarouselMotion();
      var updates = 0;
      final track = CarouselTrack(
        config: const ArcaneInfiniteCarousel(
          animationDuration: 8,
          resumeDelay: 2,
          children: [Text('A'), Text('B'), Text('C'), Text('D')],
        ),
        motion: motion,
        visible: 2,
        playing: true,
        onPageChanged: () => updates++,
      );
      final stride = track.stride(600);
      expect(stride, 312);
      motion.beginDrag();
      track.drag(stride * .75, 600, rtl: false);
      track.advance(3);
      expect(motion.position, 3.25);
      expect(track.interactive(3), isTrue);
      expect(track.interactive(0), isTrue);
      expect(track.interactive(1), isFalse);
      track.release();
      expect(motion.position, 3);
      track.advance(1.75);
      expect(motion.position, 3);
      track.advance(.75);
      expect(motion.position, 3.25);
      motion.beginDrag();
      track.drag(stride, 600, rtl: true);
      track.release();
      expect(motion.position, 0);
      expect(updates, 2);
    },
  );
}
