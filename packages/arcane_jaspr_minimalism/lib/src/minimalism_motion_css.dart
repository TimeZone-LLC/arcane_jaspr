const String minimalismMotionCss = r'''
.minimalism-orbit {
  --minimalism-orbit-state: paused;
  position: relative;
  inline-size: 100%;
  aspect-ratio: 1;
  min-inline-size: 0;
  color: var(--foreground, #25251f);
  isolation: isolate;
  container-type: inline-size;
}
.minimalism-orbit-guides { position: absolute; inset: 0; pointer-events: none; }
.minimalism-orbit-ring {
  position: absolute;
  inset: 18%;
  border: 1px solid color-mix(in srgb, currentColor 20%, transparent);
  border-radius: 50%;
}
.minimalism-orbit-ring:nth-child(2) { inset: 29%; }
.minimalism-orbit-ring:nth-child(3) { inset: 40%; }
.minimalism-orbit-ring::before, .minimalism-orbit-ring::after {
  content: '+';
  position: absolute;
  top: 50%;
  font: 400 0.7rem/1 var(--font-mono, monospace);
  color: var(--muted-foreground, #66665d);
  transform: translate(-50%, -50%);
}
.minimalism-orbit-ring::before { left: 0; }
.minimalism-orbit-ring::after { left: 100%; }
.minimalism-orbit-origin { position: absolute; inset: 50% auto auto 50%; transform: translate(-50%, -50%); opacity: 0.5; }
.minimalism-orbit-track {
  position: absolute;
  inset: var(--minimalism-orbit-inset);
  transform: rotate(var(--minimalism-orbit-phase));
  animation: minimalism-orbit-turn var(--minimalism-orbit-duration, 120s) linear infinite;
  animation-play-state: var(--minimalism-orbit-state);
  pointer-events: none;
}
.minimalism-orbit-point {
  position: absolute;
  inset: 0 auto auto 50%;
  inline-size: max-content;
  max-inline-size: min(10rem, 28cqi);
  transform: translate(-50%, -50%);
  pointer-events: auto;
  overflow-wrap: anywhere;
}
.minimalism-orbit-counterturn {
  transform: rotate(var(--minimalism-orbit-counterphase));
  animation: minimalism-orbit-counterturn var(--minimalism-orbit-duration, 120s) linear infinite;
  animation-play-state: var(--minimalism-orbit-state);
}
.minimalism-orbit-mark { display: block; font: 400 0.9rem/1 var(--font-mono, monospace); }
.minimalism-orbit[data-minimalism-motion-state="running"] { --minimalism-orbit-state: running; }
.minimalism-orbit:is(:hover, :focus-within, [data-animated="false"], [data-minimalism-motion-state="paused"]),
[data-minimalism-motion="off"] .minimalism-orbit,
.minimalism-orbit[data-minimalism-motion="off"] { --minimalism-orbit-state: paused; }
@keyframes minimalism-orbit-turn {
  from { transform: rotate(var(--minimalism-orbit-phase)); }
  to { transform: rotate(calc(var(--minimalism-orbit-phase) + 1turn)); }
}
@keyframes minimalism-orbit-counterturn {
  from { transform: rotate(var(--minimalism-orbit-counterphase)); }
  to { transform: rotate(calc(var(--minimalism-orbit-counterphase) - 1turn)); }
}
.minimalism-reveal { min-inline-size: 0; }
.minimalism-reveal[data-minimalism-reveal="waiting"] { opacity: 0; transform: translateY(0.75rem); }
.minimalism-reveal[data-minimalism-reveal="entered"] {
  animation: minimalism-reveal-enter var(--minimalism-reveal-duration, 700ms) cubic-bezier(0.22, 1, 0.36, 1) var(--minimalism-reveal-delay, 0ms) both;
}
.minimalism-reveal[data-minimalism-motion-state="paused"] { animation-play-state: paused; }
.minimalism-reveal:is(:focus-within, [data-animated="false"], [data-minimalism-motion="off"]),
[data-minimalism-motion="off"] .minimalism-reveal {
  opacity: 1;
  transform: none;
  animation: none;
}
@keyframes minimalism-reveal-enter {
  from { opacity: 0; transform: translateY(0.75rem); }
  to { opacity: 1; transform: translateY(0); }
}
@media (prefers-reduced-motion: reduce) {
  .minimalism-orbit { --minimalism-orbit-state: paused !important; }
  .minimalism-reveal { opacity: 1 !important; transform: none !important; animation: none !important; }
}
''';
