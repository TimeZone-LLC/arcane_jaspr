import 'package:arcane_ui_cli/src/profile.dart';
import 'package:test/test.dart';

void main() {
  test(
    'linux profiles distinguish the Flutter backend from the EGL device',
    () {
      expect(linuxRendererReport({'scene': {}}), isEmpty);
      for (final backend in ['software', 'opengl']) {
        for (final mesa in [true, false]) {
          final report = {
            'linuxRenderer': backend,
            'mesaSoftwareDetected': mesa,
          };
          expect(linuxRendererReport({...report, 'other': 'omit'}), report);
        }
      }
      for (final invalid in [
        {'linuxRenderer': 'software'},
        {'linuxRenderer': 'hardware', 'mesaSoftwareDetected': false},
        {'linuxRenderer': 'opengl', 'mesaSoftwareDetected': 'yes'},
      ]) {
        expect(() => linuxRendererReport(invalid), throwsFormatException);
      }
    },
  );

  const device = {
    'id': 'test-id',
    'name': 'Personal device',
    'isSupported': true,
    'targetPlatform': 'android-arm64',
    'sdk': 'Android 16',
    'emulator': false,
  };

  test(
    'profile reports identify the platform without recording identifiers',
    () {
      expect(profileTarget([device], 'test-id'), {
        'targetPlatform': 'android-arm64',
        'sdk': 'Android 16',
      });
      expect(
        profileTarget([
          {...device, 'id': 'macos', 'targetPlatform': 'darwin'},
        ], 'macos')['targetPlatform'],
        'darwin',
      );
      expect(() => profileTarget([device], 'unknown'), throwsArgumentError);
      for (final override in [
        {'emulator': true},
        {'targetPlatform': 'web-javascript'},
      ]) {
        expect(
          () => profileTarget([
            {...device, ...override},
          ], 'test-id'),
          throwsUnsupportedError,
        );
      }
    },
  );
  test(
    'profiles require complete and consistent frame metrics for each exercise',
    () {
      const sample = {
        'frames': 120,
        'elapsedUs': 2000000,
        'intervalP95Us': 16666,
        'buildOverBudget': 0,
        'rasterOverBudget': 1,
        'buildP95Us': 800,
        'rasterP95Us': 1200,
        'p95Us': 3500,
        'overBudget': 2,
      };
      expect(frameReport({'scroll': sample}, 'scroll'), sample);
      const reference = {
        ...sample,
        'paints': 118,
        'widthPx': 1280,
        'heightPx': 720,
      };
      expect(frameReport({'reference': reference}, 'reference'), reference);
      for (final override in [
        {'paints': 1},
        {'widthPx': 0},
        {'heightPx': -1},
        {'widthPx': null},
      ]) {
        expect(
          () => frameReport({
            'reference': {...reference, ...override},
          }, 'reference'),
          throwsFormatException,
        );
      }
      const scene = {
        ...sample,
        'paints': 84,
        'minCells': 256,
        'maxCells': 8960,
      };
      expect(frameReport({'scene': scene}, 'scene'), scene);
      for (final override in [
        {'paints': 0},
        {'minCells': 0},
        {'minCells': 400, 'maxCells': 320},
        {'maxCells': 8961},
      ]) {
        expect(
          () => frameReport({
            'scene': {...scene, ...override},
          }, 'scene'),
          throwsFormatException,
        );
      }
      expect(
        () => frameReport({'scroll': sample}, 'scene'),
        throwsFormatException,
      );
      for (final invalid in [
        {'frames': 0},
        {'frames': 1},
        {'elapsedUs': 0},
        {'intervalP95Us': -1},
        {'buildP95Us': 3600},
        {'buildOverBudget': 3},
        {'rasterOverBudget': 3},
        {'overBudget': 121},
        {'p95Us': -1},
        {'rasterP95Us': null},
      ]) {
        expect(
          () => frameReport({
            'scene': {...sample, ...invalid},
          }, 'scene'),
          throwsFormatException,
        );
      }
    },
  );
}
