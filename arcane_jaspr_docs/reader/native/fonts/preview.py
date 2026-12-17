"""Link licensed local faces for a preview, or unlink them with --clear."""
import argparse
import os
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--clear', action='store_true')
options = parser.parse_args()
native = Path(__file__).resolve().parent
web = native.parents[1] / 'web/web/fonts'
assets = native.parents[3] / 'assets/fonts'
families = {
    'Akzidenz-GroteskPro': {
        300: 'akzidenzgroteskpro_light.ttf',
        400: 'akzidenzgroteskpro_regular.ttf',
        500: 'akzidenzgroteskpro_md.ttf',
        700: 'akzidenzgroteskpro_bold.ttf',
    },
    'ITCAvantGardeStd': {
        400: 'ITCAvantGardeStd-Bk.ttf',
        500: 'ITCAvantGardeStd-Md.ttf',
        600: 'ITCAvantGardeStd-Demi.ttf',
        700: 'ITCAvantGardeStd-Bold.ttf',
    },
}
css = web / 'local/preview.css'
css.unlink(missing_ok=True)
rules = []
for family, faces in families.items():
    available = all((assets / family / file).is_file() for file in faces.values())
    for weight, file in faces.items():
        for folder in [native, web]:
            target = folder / 'local' / f'{family}-{weight}.ttf'
            target.unlink(missing_ok=True)
            if available and not options.clear:
                os.link(assets / family / file, target)
        if available and not options.clear:
            rules.append(f"""@font-face {{
  font-family: '{family}';
  src: url('{target.name}') format('truetype');
  font-weight: {weight};
  font-display: swap;
}}""")
if rules:
    css.write_text('\n\n'.join(rules) + '\n')
