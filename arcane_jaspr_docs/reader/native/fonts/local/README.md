# Local font previews

A fresh checkout uses Inter and Space Grotesk for the Jaspr body and heading aliases. The app ships font notices in `fonts/NOTICES.txt`.

From the native project, `python3 fonts/preview.py` links the existing Akzidenz-Grotesk Pro and ITC Avant Garde files from the repository’s `assets/fonts` into both local hosts. The links are ignored by Git. Keep the checkout on a single volume, and run the script before copying the hosts into an isolated build.

The two proprietary families are subject to their owners’ license terms. This checkout contains no confirmation of app or web redistribution rights. For distribution without those rights, run `python3 fonts/preview.py --clear` before building. Build from clean output directories to avoid retaining previously bundled assets.
