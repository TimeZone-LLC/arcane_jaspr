# Arcane Jaspr documentation

| Project | Purpose |
| --- | --- |
| [arcane_jaspr_docs_web](arcane_jaspr_docs_web/) | Jaspr documentation website published by the [GitHub Pages workflow](../.github/workflows/deploy.yml). Its `content/` directory is the source for Arcane Jaspr articles. |
| [reader](reader/README.md) | Separate Arcane UI app for browsing Jaspr and Lexicon together. It builds a static web app and Flutter apps for Android, iOS, macOS and Windows. |

## Work on the website

The website uses a sibling `arcane_lexicon` checkout alongside `arcane_jaspr`. The Pages workflow records the revision used for deployment. Install the Jaspr CLI and put Dart's global executable directory on your `PATH`.

From this directory, start the site at <http://localhost:8080>.

```sh
dart pub global activate jaspr_cli 0.23.5
cd arcane_jaspr_docs_web
dart pub get
dart run tool/generate_component_catalog.dart
dart ../../tool/arcane_jaspr_demo.dart
```

Edit website examples in [demo_registry.dart](arcane_jaspr_docs_web/lib/components/demo_registry.dart). The catalog generator writes `content/docs/components-catalog.md`. After changing content, [refresh the reader's bundled book](reader/README.md#refresh-the-book) too.

## Build the website

Run from `arcane_jaspr_docs_web/`. Icon generation uses Python 3 and Pillow. The build script refreshes the catalog and search index before writing the static site to `build/jaspr/`.

```sh
dart run tool/build.dart --domain=https://timezone-llc.github.io/arcane_jaspr --base-url=/arcane_jaspr
```
