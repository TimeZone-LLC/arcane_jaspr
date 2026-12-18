import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile

from package_web import package


class PackageWebTest(unittest.TestCase):
    def test_incomplete_reader_preserves_previous_archive(self):
        with TemporaryDirectory() as tmp:
            root = Path(tmp) / 'site'
            output = Path(tmp) / 'Web.zip'
            output.write_bytes(b'previous')
            (root / 'fonts').mkdir(parents=True)
            (root / 'index.html').write_text('<base href="/"/><link href="fonts/faces.css">')
            (root / 'main.client.dart.js').touch()
            files = {
                'main.client.dart.js': 'main()',
                'fonts/faces.css': "src: url('test.woff2')",
                'fonts/test.woff2': 'font',
            }
            for path, data in files.items():
                with self.assertRaisesRegex(FileNotFoundError, Path(path).name):
                    package({'reader': root}, output)
                self.assertEqual(output.read_bytes(), b'previous')
                (root / path).write_text(data)

            package({'reader': root}, output)
            with ZipFile(output) as archive:
                self.assertIn(b'<base href="/reader/"/>', archive.read('reader/index.html'))
                self.assertEqual(archive.read('reader/fonts/test.woff2'), b'font')


if __name__ == '__main__':
    unittest.main()
