// Keep all decoration below the copy. These values also drive the rendered plates,
// whose original foreground and background are composited separately in scene.frag.
const rewindArt = v.map((page) => {
  const centre = page.focus ? page.focus[1] / 874 : .67;
  return [centre, page.id === 'alterego' ? .48 : .60, page.id === 'alterego' ? .65 : .75, page.stage || page.clip ? 1 : 0];
});
for (const page of v) {
  const move = page.next?.move;
  page.next = { move: move === 'burn' ? 'burn' : move === 'iris' || move === 'clip' ? 'iris' : 'swipe' };
}
// No effect between fries and the screen listing dining, cinema and music experiences.
v.find((page) => page.id === 'fries').next = { move: 'none' };
const rewindPointer = { x: 0, y: 0, targetX: 0, targetY: 0 };
addEventListener('pointermove', (event) => {
  rewindPointer.targetX = event.clientX / innerWidth * 2 - 1;
  rewindPointer.targetY = event.clientY / innerHeight * 2 - 1;
});
addEventListener('pointerout', (event) => {
  if (!event.relatedTarget) rewindPointer.targetX = rewindPointer.targetY = 0;
});

addEventListener('pointerup', (event) => {
  if (event.pointerType === 'touch') rewindPointer.targetX = rewindPointer.targetY = 0;
});
// Both sides of the direct cut appear fully composed, without a delayed reveal.
for (const page of v.filter((page) => ['fries', 'box'].includes(page.id))) {
  delete page.stage;
  for (const text of page.text) {
    text.anim = 'static';
    text.html = text.html.replace(/ data-count="[^"]*"/g, '');
  }
}
// Keep the persona name with its heading, above the smaller card.
const persona = v.find((page) => page.id === 'alterego');
persona.text[1].style = d(340, 24, 354);
persona.text[1].delay = 500;

// This interlude needs only the moving texture, without its old blurred wash.
rewindArt[v.findIndex((page) => page.id === "type")][3] = -1;
