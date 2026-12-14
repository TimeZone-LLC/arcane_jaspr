/// Shared, self-contained illustrations for NeuComic. Keep the SVGs in the
/// stylesheet so galleries never fetch an asset per post or depend on app URLs.
class NeuComicArt {
  const NeuComicArt._();

  static String _image(String svg) =>
      'url("data:image/svg+xml,${Uri.encodeComponent(svg)}")';

  static final String styles =
      '''
#arcane-root.arcane-theme-neubrutalism.neucomic {
  --neucomic-pin-image: ${_image(_pin)};
  --neucomic-clip-image: ${_image(_clip)};
  --neucomic-gum-image: ${_image(_gum)};
  --neucomic-tape-image: ${_image(_tape)};
  --neucomic-nib-image: ${_image(_nib)};
  --neucomic-swipe-image: ${_image(_swipe)};
  --neucomic-flare-image: ${_image(_flare)};
}
''';

  static const String _pin = r'''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 60 63">
<g stroke-linejoin="round" stroke="#151724" stroke-width="3.2">
<path d="M29 57L17 35L24 30Z" fill="#fff3da"/>
<path d="M3 43C5 32 12 32 13 24L12 17L29 10Q32 23 44 24C54 24 56 37 43 46C31 55 4 59 3 43Z" fill="#991f30"/>
<path d="M4 44Q4 36 12 30L15 19L27 13Q32 27 42 26Q54 32 33 43Q13 53 4 44Z" fill="#ff5035"/>
<path d="M13 37Q22 36 32 28L26 13L12 20Z" fill="#be2731" stroke="none"/>
<path d="M4 18C-1 5 30 -2 34 7L37 16C41 25 10 36 7 27Z" fill="#a5202c"/>
<ellipse cx="19.5" cy="13" rx="16" ry="9" transform="rotate(-20 19.5 13)" fill="#ff5435"/>
</g><path fill="none" stroke="#fff2bc" stroke-width="3.8" stroke-linecap="round" d="M10 14Q12 10 20 8M10 41L14 36"/><path fill="#ffb13c" d="M28 41Q42 34 42 29Q49 34 28 41Z"/>
</svg>
''';

  static const String _clip = r'''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 62 71"><g stroke="#131620" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M18 46L16 17Q15 2 28 3Q41 2 41 15L44 44" fill="none" stroke-width="7"/><path d="M18 46L16 17Q15 2 28 3Q41 2 41 15L44 44" fill="none" stroke="#e2dfd1" stroke-width="3"/><path d="M4 35L9 28L53 28L59 36L52 62L11 62Z" fill="#232431"/><path d="M5 35H58L53 29L10 29Z" fill="#4e5664"/><path d="M10 61H53" stroke-width="7"/><path d="M15 58L8 39M12 32H38" fill="none" stroke="#f5f4db" stroke-width="2"/><path d="M20 61L21 53L27 46L24 24Q22 14 33 14Q45 13 42 25L36 46L42 55L43 62" fill="none" stroke-width="6"/><path d="M20 61L21 53L27 46L24 24Q22 14 33 14Q45 13 42 25L36 46L42 55L43 62" fill="none" stroke="#fff8e3"/></g></svg>
''';

  static const String _gum = r'''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 82 64"><path stroke="#291628" stroke-width="3" fill="#e24d89" d="M4 26C3 19 9 16 14 16C15 3 28 0 39 7Q54 1 60 15C75 13 82 30 70 36Q70 41 60 41C56 43 59 55 53 54C48 54 55 42 44 44C36 46 32 41 28 45C24 48 30 62 22 61C14 61 24 43 13 41C4 40 0 32 4 26Z"/>
<path fill="#ff91b9" d="M6 25Q5 19 17 18Q19 2 37 10Q51 3 59 18C70 13 80 28 64 32C51 36 45 29 38 36Q22 42 15 34Q4 34 6 25Z"/>
<path fill="none" stroke="#ad336b" stroke-width="2.5" stroke-linecap="round" d="M31 23Q39 16 45 22M15 29Q22 26 21 33M54 26L59 24M27 17L31 15"/>
<path stroke="#fff3db" stroke-width="4" stroke-linecap="round" d="M21 14Q23 10 30 10M45 11L49 12M10 24L12 23" fill="none"/>
<path d="M48 29Q44 32 40 30M65 19L68 21" stroke="#fff3db" stroke-width="2.5" fill="none" stroke-linecap="round"/></svg>
''';

  static const String _tape = r'''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 162 42" preserveAspectRatio="none">
<defs><pattern id="p" patternUnits="userSpaceOnUse" width="6" height="6" patternTransform="rotate(-28)"><circle cx="2" cy="3" r=".9" fill="#9f6828" opacity=".36"/></pattern>
<path id="t" d="M3 2L158 3L155 8L160 10L156 16L160 19L154 23L159 27L155 31L158 39L4 40L7 35L2 31L7 28L3 25L8 20L2 14L6 12L1 8L6 7Z"/></defs>
<use href="#t" fill="#ffda81" fill-opacity=".91" stroke="#68472a" stroke-width="1.4"/><use href="#t" fill="url(#p)"/>
<path stroke="#fff4ce" stroke-width="2.5" opacity=".8" d="M11 6L149 7M17 36L43 35M99 36L139 35M32 18L81 17"/>
<path stroke="#ad7327" opacity=".58" d="M8 22L146 22M18 24L94 24M10 12L27 11M125 29L151 29"/>
<path fill="#fff1c2" d="M66 4L76 4L60 38L53 38ZM78 4L82 4L68 38L65 38Z" opacity=".6"/></svg>
''';

  static const String _nib = r'''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 188 148">
<defs>
 <pattern id="p" width="5" height="5" patternUnits="userSpaceOnUse" patternTransform="rotate(27)"><circle r="1.2" cx="2.5" cy="2.5" fill="#993427"/></pattern>
 <path id="face" d="M45 70Q34 43 36 12Q38 3 47 9L81 30Q89 28 96 29L91 22L109 28L107 20L118 28Q139 8 152 9Q155 25 150 60Q158 68 157 77L165 73Q164 84 158 89L165 90Q144 122 103 122Q57 129 33 102L43 100Q32 94 29 84L39 86Z"/>
 <path id="paw" d="M0 12C0 -7 34 -11 41 5C48 20 37 28 31 25C27 33 17 31 14 27C4 31 -2 25 0 12Z"/>
</defs>
<g stroke-linejoin="round" stroke-linecap="round" stroke="#101722" stroke-width="4">
<path d="M43 96L17 45L16 23L34 36L64 91Z" fill="#ffcd36"/>
<path d="M17 45L16 23L34 36L29 35L29 40L22 39L22 44Z" fill="#ffe6bb" stroke-width="2"/>
<path d="M16 23L17 34L23 29Z"/><path d="M24 44L49 91" stroke-width="2"/>
<path d="M64 98L55 131L139 131L132 97Z" fill="#151b27"/>
<g transform="rotate(-7 95 73)">
<use href="#face" stroke="#fff1ce" stroke-width="11"/>
<use href="#face" fill="#101722"/>
<path d="M46 21L69 35L50 52Z M143 21L125 35L143 47Z" fill="#ff7251" stroke="none"/>
<path d="M49 30L55 48L58 39L65 41ZM136 33L140 39L141 27Z" stroke="none"/>
<path d="M57 73C54 47 83 35 92 61C93 37 130 34 133 63Q135 74 129 82C152 89 136 114 101 115C59 121 40 98 62 88Q57 82 57 73Z" fill="#fff2cd" stroke="none"/>
<g fill="#0b121f" stroke="none">
<ellipse cx="73" cy="68" rx="10" ry="15"/><ellipse cx="108" cy="65" rx="10" ry="15"/>
<path d="M70 64L75 54L77 62L83 64L76 66L73 73L72 67L66 65ZM105 61L110 51L112 59L118 61L111 63L108 70L107 64L101 62Z" fill="#fff6da"/>
<path d="M83 83 Q88 77 100 81Q106 84 93 90Q85 89 83 83Z"/>
<path d="M75 94Q94 100 119 84 Q109 108 92 109Q82 109 75 94Z"/>
<path d="M87 105Q91 98 102 101Q98 107 87 105" fill="#fa533c"/>
<path d="M121 43Q119 35 105 40Q117 31 121 43M65 47Q66 38 80 42Q70 42 65 47" fill="#fff0c3"/>
</g>
<path d="M78 92Q71 91 71 98 M117 83L122 86" fill="none" stroke-width="2.5"/>
<path d="M71 88L14 78M69 92L9 96M122 83L179 64M126 89L179 86" fill="none" stroke="#fff0c3" stroke-width="5"/>
<path d="M71 88L14 78M69 92L9 96M122 83L179 64M126 89L179 86" fill="none" stroke-width="2.6"/>
<path d="M53 108Q84 125 138 103L131 119L144 135L121 131L124 139L109 127L72 127Z" fill="#f45437"/>
<path d="M56 111Q84 126 135 107L126 121L139 132L110 126L73 126Z" fill="url(#p)" stroke="none"/>
</g>
<g fill="#fff3d4"><use href="#paw" x="39" y="112"/><use href="#paw" x="117" y="111"/></g>
<path d="M53 139Q51 132 55 126M70 137Q70 129 72 125M131 138Q129 130 133 125M148 136Q148 128 150 124" fill="none" stroke-width="3"/>
</g></svg>
''';

  static const String _swipe = r'''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 500 36" preserveAspectRatio="none"><path fill="#f55236" d="M3 19Q151 -4 485 7L426 9L498 13L486 16L492 17Q280 13 104 33L137 26L10 35L24 29L1 31L16 26L0 26L36 19ZM214 28L469 20L320 27L394 26L157 35Z"/></svg>
''';

  static const String _flare = r'''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 132 84"><path fill="#ffcb38" stroke="#101620" stroke-width="3" d="M5 3L39 38L24 3L54 33L53 11L65 36L89 5L77 38L122 18L88 48L128 53L81 60L87 79L61 66L32 78L45 62L5 67L27 51Z"/><path fill="#151922" d="M6 78L31 66L33 71ZM96 6L89 25L106 10Z"/></svg>
''';
}
