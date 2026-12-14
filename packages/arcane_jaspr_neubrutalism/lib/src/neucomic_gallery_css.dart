/// A pinboard of individually mounted prints. The justified layout measures
/// the paper margin and caption before clamping each requested rotation.
class NeuComicGalleryCss {
  const NeuComicGalleryCss._();

  static const String styles = r'''
#arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery {
  --arcane-gallery-decoration-clearance: 13px;
  --neucomic-board-stock: #e7cc9e;
  --neucomic-board-dot: #673d2421;
  position: relative;
  container-name: arcane-comic-gallery;
  container-type: inline-size;
  background: radial-gradient(circle at 3px 3px, var(--neucomic-board-dot) .8px, transparent 1.2px) 0 0 / 9px 9px var(--neucomic-board-stock);
  box-shadow: inset 0 3px var(--neucomic-black), inset 0 8px #13161b26, inset 0 -3px var(--neucomic-black);
}

html.dark #arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery,
#arcane-root.arcane-theme-neubrutalism.neucomic.dark .neubrutalism-gallery {
  --neucomic-board-stock: #1a303a;
  --neucomic-board-dot: #c2dfed20;
}

#arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile {
  --arcane-gallery-panel-angle: var(--neucomic-tilt);
  --neucomic-pin: var(--neucomic-pin-image) center / contain no-repeat;
  --neucomic-clip: var(--neucomic-clip-image) center / contain no-repeat;
  --neucomic-gum: var(--neucomic-gum-image) center / contain no-repeat;
  --neucomic-tape: var(--neucomic-tape-image) center / 100% 62% no-repeat;
  --neucomic-corners: var(--neucomic-tape-image) center / 100% 52% no-repeat;
  position: relative;
  padding-top: 22px;
  border: 2px solid #17151b;
  border-radius: 0;
  background: #fff4d7;
  color: var(--neucomic-black);
  box-shadow: 0 0 0 6px #fff4d7, 0 0 0 8px #17151b, 4px 5px 0 8px #10121985;
  text-decoration: none !important;
  transform: rotate(var(--arcane-gallery-panel-rotation, 0deg)) !important;
  transform-origin: center;
}

/* The fasteners are paint only. They cannot intercept taps or change the
   intrinsic size of the artwork, including when an image arrives late. */
#arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile::before,
#arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile::after {
  content: "";
  position: absolute;
  pointer-events: none;
  z-index: 2;
  left: var(--neucomic-position);
  top: -31px;
  width: var(--neucomic-mount-width, min(35%, 128px));
  height: 45px;
  background: var(--neucomic-mount);
  transform: translateX(-50%) rotate(var(--neucomic-twist));
  filter: hue-rotate(var(--neucomic-hue, 0deg)) drop-shadow(2px 3px 0 #090b1555);
}

#arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile::after {
  display: var(--neucomic-pair, none);
  left: 90%;
  transform: translateX(-50%) rotate(29deg);
}

@container arcane-comic-gallery (max-width: 600px) {
  #arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile {
    --arcane-gallery-panel-angle: var(--neucomic-phone-tilt);
    padding-top: 18px;
  }

  #arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile::before,
  #arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile::after {
    height: 38px;
    top: -26px;
  }
}

@media (max-width: 600px) {
  #arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery {
    row-gap: 56px !important;
    padding: 42px 16px 26px !important;
  }
}

#arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile-media {
  border-radius: 0;
  box-shadow: 0 -2px #17151b;
}

#arcane-root.arcane-theme-neubrutalism.neucomic :is(.neubrutalism-gallery-tile-caption, .neubrutalism-gallery-tile-footer) {
  padding: 6px 8px 4px;
  color: var(--neucomic-black);
  font-family: 'Comic Neue', var(--font-sans);
  overflow-wrap: anywhere;
}

#arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile-caption {
  justify-content: center;
  align-items: stretch;
  gap: 1px;
  border-top: 2px solid #17151b;
  min-height: 50px;
}

#arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile-footer {
  font-size: .875rem;
  line-height: 1.25;
}

#arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile-title {
  font-size: 1.1875rem;
  font-weight: 700;
  line-height: 1.12;
}

#arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile-meta {
  font-size: .875rem;
  line-height: 1.1;
  font-weight: 700;
  color: #584b3d;
}

#arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile:is(:focus-visible, :focus-within) {
  outline: 3px solid var(--ring) !important;
  outline-offset: 9px;
  z-index: 3;
}

@media (hover: hover) {
  #arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile:hover {
    outline: 2px solid var(--ring);
    outline-offset: 8px;
  }
}

@media (forced-colors: active), print {
  #arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile::before,
  #arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile::after {
    display: none;
  }
  #arcane-root.arcane-theme-neubrutalism.neucomic .neubrutalism-gallery-tile {
    transform: none !important;
    padding-top: 0;
  }
}
''';
}
