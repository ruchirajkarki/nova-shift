# The first web version

Flatborn, then called Nova Shift, began on the website Khelghar, drawn with Three.js in a Next.js page. This is that code as it was, with the
page that later showed the Godot build in a frame (`page/nova-shift-frame.tsx`).

It doesn't run on its own. It needs the rules (`rules/` here, imported as `@khelghar/nova-shift`), Khelghar's own parts
(`@/components`, `@/lib`), and `three` 0.187, `@react-three/fiber` 9.8, `tone` 15.1 and `howler` 2.2. `public/audio` and
`public/art` were served as `/audio/nova-shift` and `/art/nova-shift`. It shows the first 18 rooms.
