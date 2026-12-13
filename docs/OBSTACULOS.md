# Obstáculos ambientales (raíces, enredaderas, telarañas, escombros)

Decisión (diciembre): ciertos pasos se bloquean con obstáculos **sólidos, sin daño y no interactivos**.
No son enemigos ni puzles. Se ponen como **objetos vivos** en `Interactables` de la sala (lámina 3D con
`StaticBody3D`), así **no hay que volver a renderizar** los fondos.

Origen: 5 láminas de Chris (IA). Recortadas a PNG con transparencia, máximo 512 px, en
`assets/props/obstacles/`. Recorte automático: las piezas colgantes y las telarañas conservan algo de
gris entre las hebras (venía pintado así). Si se necesita más limpio, ChatGPT las rehace (encargo P23).

## Catálogo

| Archivo | Qué es | Uso | Ancho aprox. |
|---|---|---|---|
| `bloqueo_raices` | Muralla de raíces gruesas que tapa un paso | **Bloquea** puerta o pasillo | 2,0 m |
| `bloqueo_raices_tierra` | Raíces entre dos postes con tierra y piedras | **Bloquea** pasillo | 2,0 m |
| `bloqueo_puerta_ramas` | Marco de puerta tapado por ramas y hojas | **Bloquea** puerta | 1,2 m |
| `bloqueo_telarana_cuerda` | Telaraña densa con cuerda en un vano | **Bloquea** puerta (solo sótanos) | 1,4 m |
| `telarana_arco` | Telaraña en arco que cierra un túnel | **Bloquea** (subterráneo) | 2,0 m |
| `telarana_pasillo` | Telaraña entre dos pilares | **Bloquea** pasillo | 2,0 m |
| `muro_hoyo_raices` | Muro con hoyo lleno de raíces | Pared rota (decoración o bloqueo) | 2,0 m |
| `muro_raiz_grieta` | Muro agrietado con raíz que lo atraviesa | Decoración de pared | 2,0 m |
| `muro_ladrillo_raiz` | Muro de ladrillo derrumbado con raíces | Bloquea la mitad de un paso | 2,0 m |
| `pilar_raices` | Pilar de hormigón roto con raíces | Columna, obstáculo chico | 0,6 m |
| `enredadera_muro` | Muro cubierto de hiedra | Decoración de pared | 1,8 m |
| `enredadera_esquina` | Esquina cubierta de hiedra y techo | Decoración de esquina | 2,0 m |
| `enredadera_techo` | Hiedra colgando de una viga | Decoración alta | 2,0 m |
| `raices_colgantes` | Raíces secas colgando | Decoración alta | 1,8 m |
| `raices_grieta` | Raíces y hiedra saliendo de una grieta | Decoración de pared | 1,6 m |
| `telarana_muro` | Telaraña sobre muro agrietado | Decoración de pared (sótanos) | 1,5 m |
| `telarana_esquina` | Telaraña en esquina de techo | Decoración de esquina (sótanos) | 1,5 m |
| `raices_suelo` | Raíces rompiendo el piso | Decoración de suelo (plana) | 1,5 m |
| `escombros_piedras` | Montón de piedras con pasto | Obstáculo bajo | 1,2 m |
| `escombros_tierra` | Montón de tierra con hojas | Obstáculo bajo | 1,2 m |

## Reglas de uso
- Un obstáculo que bloquea **nunca** corta el único camino de la historia: siempre hay otra ruta.
- Máximo 2 obstáculos por sala (rendimiento en Android: transparencia con *alpha scissor*, sin sombras).
- Las telarañas solo van en sótanos, túneles y cuartos cerrados (`cuarto_drenaje`, `underpass`,
  `sala_maquinas`); en el andén abierto no tienen sentido.
- No van en salas seguras con máquina de escribir, salvo como decoración de pared.
- Dónde poner cada uno: propuesta de ChatGPT en `docs/zonas/obstaculos_propuesta.md` (P23), la revisa Opus.
