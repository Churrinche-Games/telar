# Telar: itch.io page

`churrinche-games.itch.io/telar`. The description field is rich text, not Markdown: open
`build/itch-description.html` (made from the description below), select all, copy and paste it in,
so the bold, lists and links come along.

## Edit game

| Field | Enter |
|---|---|
| Title | Telar |
| Project URL | `telar` |
| Short description or tagline | `Nonogramas que se tejen. / Nonograms you weave.` |
| Classification | Games |
| Kind of project | HTML |
| Release status | Released |
| Pricing | **$0 or donate** (pay what you want), suggested donation empty |
| Uploads | `build/telar-web.zip` through butler (below), "This file will be played in the browser" |
| Embed options | Viewport 540 × 960; Mobile friendly (orientation: portrait); Fullscreen button; no scrollbars |
| Genre | Puzzle |
| Tags | nonogram, picross, logic, puzzle, relaxing, animals, argentina, singleplayer |
| AI generation disclosure | Yes: code, graphics, sounds, text |
| Custom noun | (empty) |
| Community | Comments |
| Visibility | Public, once the upload is in |
| Cover image | `build/store/cover-630x500.png` |
| Screenshots | `build/store/screenshots/en-US/en-US-1080x1920-{1-cloth,2-half,3-loom,4-win,5-lesson}.png`, in that order |

## Description

---

**Telar**: los números te dicen cuántos hilos van seguidos en cada fila y en cada columna. Tejé las celdas
y aparece un paño; juntá todos los paños y se desenrolla el tejido entero, con el dibujo que hasta ese
momento no podías ver.

- 12 tejidos y 77 paños, desde 5×5 hasta 10×10. Siempre se resuelve pensando, sin adivinar.
- Si nunca jugaste un nonograma, el primer tejido te enseña paso a paso. Las pistas te explican el porqué.
- Animales, plantas y lugares de la Argentina, un huayno tranquilo y una llama que te acompaña.
- Español e inglés. Sin reloj, sin anuncios, sin cuentas, sin recopilar datos.

Jugalo acá en el navegador, o en Android desde [Google Play](https://play.google.com/store/apps/details?id=com.churrinche.telar).
Con el dedo o el mouse; con teclado, flechas para moverte, espacio para tejer y X para tachar.

**Telar** ("loom" in Spanish): the numbers tell you how many threads go together in each row and each
column. Weave the cells and a panel appears; join all the panels and the whole cloth unrolls, with the
picture you couldn't see until then.

- 12 weavings and 77 panels, from 5×5 to 10×10. Always solved by thinking, never by guessing.
- Never played a nonogram? The first weaving teaches you step by step. Hints explain why.
- Animals, plants and places from Argentina, a calm huayno and a llama that keeps you company.
- Spanish and English. No clock, no ads, no accounts, no data collection.

Play it here in your browser, or on Android from [Google Play](https://play.google.com/store/apps/details?id=com.churrinche.telar).
Use a finger or the mouse; on a keyboard, arrows to move, Space to weave and X to cross out.

🧶 **Telar es gratis y lo va a seguir siendo. / Telar is free and will stay free.**
Si te gusta / If you enjoy it: [Cafecito](https://cafecito.app/churrinche-games) ·
[GitHub Sponsors](https://github.com/sponsors/Churrinche-Games) · [Ko-fi](https://ko-fi.com/churrinchegames)

Bombo legüero: [CarlosCarty (Freesound)](https://freesound.org/people/CarlosCarty/sounds/451314/), CC BY 4.0, cortado y mezclado / cut and mixed

Código / Source: [github.com/Churrinche-Games/telar](https://github.com/Churrinche-Games/telar)

---

## Upload

After the page exists (it can stay as a draft):

```sh
tools/export.sh web
~/.local/bin/butler push build/web churrinche-games/telar:web
```
