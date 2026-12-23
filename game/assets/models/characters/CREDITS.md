# Personajes y animaciones

Todo es de **Quaternius**, con licencia **CC0** (uso libre, también comercial, sin atribución obligatoria).
Se usan las ediciones gratuitas ("Standard").

| Paquete | Se usa para | Origen |
|---|---|---|
| Universal Base Characters | Cuerpos, cabezas y pelo | https://quaternius.itch.io/universal-base-characters |
| Modular Character Outfits - Fantasy | Ropa y armaduras | https://quaternius.itch.io/modular-character-outfits-fantasy |
| Universal Animation Library | Animaciones (`assets/animations/humanoid.res`) | https://quaternius.itch.io/universal-animation-library |
| Universal Animation Library 2 | Animaciones (`assets/animations/humanoid.res`) | https://quaternius.itch.io/universal-animation-library-2 |

La cota de malla, las placas de hierro, los cascos y la capa son propios: los genera
`src/debug/character_builder/armor_patterns.gd` a la medida de cada cuerpo.

Los archivos `.scn` y `.res` los genera `src/debug/character_builder/character_builder.gd`
a partir de los paquetes originales, que se descargan en `builds/descargas` (fuera de git).
