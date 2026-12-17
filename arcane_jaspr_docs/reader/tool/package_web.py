"""Package the original Jaspr sites and the portable reader for one origin."""
import argparse
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED


def add_site(archive, folder, mount):
    if not (folder / 'index.html').is_file():
        raise FileNotFoundError(f'Build the site in {folder} before packaging.')
    for file in sorted(folder.rglob('*')):
        if not file.is_file() or file.name.startswith('.'):
            continue
        relative = file.relative_to(folder).as_posix()
        name = f'{mount}/{relative}'
        if mount == 'reader' and relative == 'index.html':
            html = file.read_text().replace('<base href="/"/>', '<base href="/reader/"/>')
            archive.writestr(name, html)
        else:
            archive.write(file, name)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('jaspr', type=Path, help='Arcane Jaspr checkout')
    parser.add_argument('lexicon', type=Path, help='Arcane Lexicon checkout')
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    reader = Path(__file__).resolve().parents[1]
    with ZipFile(args.output, 'w', ZIP_DEFLATED) as archive:
        add_site(archive, args.jaspr / 'arcane_jaspr_docs/arcane_jaspr_docs_web/build/jaspr', 'arcane_jaspr')
        add_site(archive, args.lexicon / 'example/build/jaspr', 'arcane_lexicon')
        add_site(archive, reader / 'web/build/jaspr', 'reader')
        # Preserve links shared by previous versions of the reader.
        archive.writestr('index.html', """<!doctype html>
<html lang="en"><meta charset="utf-8"><title>Arcane Docs</title>
<script>location.replace(location.hash.startsWith('#/') ? '/reader/' + location.hash : '/arcane_jaspr/docs/')</script>
<a href="/arcane_jaspr/docs/">Arcane Jaspr</a>
<a href="/arcane_lexicon/">Arcane Lexicon</a>
<a href="/reader/">Reader</a></html>""")


if __name__ == '__main__':
    main()
