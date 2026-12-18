"""Package the original Jaspr sites and the portable reader for one origin."""
import argparse
import re
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED


def require_asset(file):
    if not file.is_file() or not file.stat().st_size:
        raise FileNotFoundError(f'Missing or empty {file}. Rebuild the site before packaging.')


def add_site(archive, folder, mount):
    for file in sorted(folder.rglob('*')):
        if not file.is_file() or file.name.startswith('.'):
            continue
        relative = file.relative_to(folder).as_posix()
        name = f'{mount}/{relative}'
        if mount == 'reader' and relative == 'index.html':
            html = file.read_text(encoding='utf-8').replace('<base href="/"/>', '<base href="/reader/"/>')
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
    package({
        'arcane_jaspr': args.jaspr / 'arcane_jaspr_docs/arcane_jaspr_docs_web/build/jaspr',
        'arcane_lexicon': args.lexicon / 'example/build/jaspr',
        'reader': reader / 'web/build/jaspr',
    }, args.output)


def package(sites, output):
    # Incremental builds can leave just the HTML. Check the client and
    # referenced fonts before opening the previous archive for writing.
    for folder in sites.values():
        require_asset(folder / 'index.html')
    reader = sites['reader']
    require_asset(reader / 'main.client.dart.js')
    html = (reader / 'index.html').read_text(encoding='utf-8')
    styles = {'fonts/faces.css', *re.findall(r"""href=["'](fonts/[^"']+\.css)["']""", html)}
    for style in styles:
        css = reader / style
        require_asset(css)
        for font in re.findall(r"""url\(["']?([^"')]+)""", css.read_text(encoding='utf-8')):
            require_asset(css.parent / font)

    with ZipFile(output, 'w', ZIP_DEFLATED) as archive:
        for mount, folder in sites.items():
            add_site(archive, folder, mount)
        # Preserve links shared by previous versions of the reader.
        archive.writestr('index.html', """<!doctype html>
<html lang="en"><meta charset="utf-8"><title>Arcane Docs</title>
<script>location.replace(location.hash.startsWith('#/') ? '/reader/' + location.hash : '/arcane_jaspr/docs/')</script>
<a href="/arcane_jaspr/docs/">Arcane Jaspr</a>
<a href="/arcane_lexicon/">Arcane Lexicon</a>
<a href="/reader/">Reader</a></html>""")


if __name__ == '__main__':
    main()
