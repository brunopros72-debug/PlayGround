# Aiko Yukishiro en Godot 4 — Bosque de Kurihara

Proyecto jugable top-down para **Godot 4.3+** (probado con 4.3.stable, renderizador Compatibility y filtro Nearest).

## Abrir y jugar

1. Abre `project.godot` en Godot 4.
2. Pulsa **F5** (escena principal: `world.tscn`).
3. Controles:
   - **WASD / flechas**: mover a Aiko.
   - **Shift**: correr.
   - **E**: recoger el objeto cercano (animación de mano).
   - **R**: descansar (se informa que falta el fotograma; no se sustituye).
   - **Táctil (Godot)**: arrastra el dedo sobre la pantalla para moverte; la vista web añade joystick y botones `CORRER` / `E`.

## Recursos del personaje

- `assets/aiko/source_seq372_0.jpg`: hoja recibida en el chat (JPEG 840×1024).
- `assets/aiko/frames/rowXX_colYY.png`: **57 fotogramas individuales**, 120×124 RGBA, fondo blanco eliminado mediante flood fill desde los bordes.
- `assets/aiko/aiko_spriteframes.tres`: recurso `SpriteFrames` de Godot 4.
- `assets/aiko/aiko_manifest.json`: fila, columna, recorte y línea de pies de cada fotograma.
- `tools/extract_aiko.py`: reproducible con `python3 tools/extract_aiko.py`. Solo recorta, limpia fondo y coloca sobre un lienzo común; **no escala, estira, recolorea ni redibuja** al personaje.

### Mapeo de animaciones

| Animación | Fila | Fotogramas | FPS | Loop | Nota |
|---|---:|---:|---:|---|---|
| `idle` | 1 | 6 | 6 | sí | frontal |
| `walk_down` | 3 | 8 | 10 | sí | frontal |
| `walk_left` | 8 | 6 | 10 | sí | perfil izquierdo |
| `walk_right` | 8 | 6 | 10 | sí | mismo perfil con `flip_h` (espejo horizontal, sin deformar) |
| `run` | 5 | 5 | 12 | sí | frontal |
| `pick_up` | 4 | 4 | 8 | no | gesto de mano; se reproduce una vez |
| `idle_book` | 9 | 6 | 5 | sí | pose extra con libro; **no** se usa como `rest` |

### Fotogramas faltantes (no inventados)

- **`walk_up`**: la hoja no tiene ninguna vista de espaldas. Al moverse hacia arriba, Aiko mantiene `idle`, se mueve normalmente y el juego avisa una vez.
- **`rest`**: la hoja no contiene una pose de descanso (sentada, acostada o dormida). `R` avisa mediante HUD/consola; no se usa la pose del libro como sustituto.

Las filas 2, 6 y 7 (`walk_alt`, `walk_book`, `idle_alt`) también se recortaron y están disponibles en `frames/` y en el manifiesto, pero no se asignaron a direcciones inexistentes.

### Escena del personaje (`aiko.tscn`)

- `CharacterBody2D` con `motion_mode = Floating`, capa 2, máscara 1.
- `AnimatedSprite2D` con `sprite_frames = aiko_spriteframes.tres`, filtro Nearest y `offset = (0, -56)`.
- Origen en los pies: cada fotograma de 120×124 tiene el ancla en el píxel `(60, 118)`; el sprite eleva 118 px la textura para que los pies coincidan con el origen del nodo.
- `CollisionShape2D`: `CircleShape2D` de radio 8 en `(0, -3)`.
- `Camera2D` hija con zoom 1.5 y suavizado.

### Bosque, colisiones y profundidad

- `world.tscn` / `world.gd`: bosque de 1600×1000 con 46 árboles, claro, estanque, sendero, hoguera y 9 objetos recogibles.
- `WorldItems` tiene `y_sort_enabled = true`. Cada árbol es un `StaticBody2D` con origen en la base del tronco y colisión circular en el tronco; Aiko se ordena por sus pies, por lo que puede pasar **detrás y delante** de copas y objetos.
- `ground.gd` dibuja el terreno pixel art por código.
- HUD mínima: recursos recogidos, ayuda de teclas y aviso de animaciones faltantes.

## Versión web jugable

La vista previa web reutiliza exactamente los mismos recortes PNG y la misma lógica de animación, orden Y, colisiones, recogida, carrera, ciclo día/noche y supervivencia (hambre, sed, energía y frío nocturno).

```bash
bash start.sh   # sirve dist/ (copia de public/) en el puerto 3000
```
