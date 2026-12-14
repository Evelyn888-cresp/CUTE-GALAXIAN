# Cute Galaxian – 8086 Assembly (MASM + DOSBox)

Proyecto final de Arquitectura del Computador – Yachay Tech.
Autora: Evelyn Crespo

Juego tipo **Galaxian** escrito en ensamblador 8086, hecho a partir del tutorial de **Pong** de *Programming Dimension*. Usa modo gráfico **CGA** (320 x 200, 4 colores, paleta rosa pastel) y el **PC Speaker** para los sonidos y la música.

---

## Cómo ejecutarlo

Archivos necesarios en la misma carpeta: `GALAXIAN.ASM`, `MASM.EXE` y `LINK.EXE`.

En DOSBox:

```
mount c c:\users\usuario\desktop\pong
c:
masm /a galaxian.asm;
link galaxian;
galaxian
```

## Controles

| Tecla | Acción |
| --- | --- |
| `S` | Empezar el juego (menú) |
| `A` / `D` | Mover la nave a la izquierda / derecha |
| `Espacio` | Disparar |
| `R` | Jugar otra vez (pantalla de game over) |
| `E` | Volver al menú / salir |

## Reglas

- Hay **8 aliens** en **2 filas** que se mueven de lado a lado. Cuando tocan un borde, rebotan y bajan.
- Cada cierto tiempo, un alien sale de la formación y **ataca en picada** hacia la nave, como en el Galaxian original.
- Los aliens también lanzan **bombas** hacia abajo.
- **Puntaje:** 1 punto por alien destruido; **2 puntos** si se destruye mientras ataca en picada.
- Cuando se destruyen los 8 aliens, aparece una oleada nueva.
- **Game over** si una bomba o un alien en picada golpea la nave, o si la formación llega abajo.

## Relación con Pong

| Pong (tutorial) | Galaxian (este proyecto) |
| --- | --- |
| Paleta que se mueve con el teclado | Nave abajo que se mueve con A/D |
| Pelota que se mueve y rebota | Bala que sube; aliens que rebotan con `NEG` en los bordes |
| Colisión pelota–paleta | Colisión bala–alien, bomba–nave y alien–nave (rectángulos) |
| Puntos por jugador | Puntaje por alien destruido |
| Ciclo `CHECK_TIME` con `INT 21h` (2Ch) | El mismo ciclo, con más objetos |
| Menú y game over | Menú, game over con puntaje final y reinicio |

## Estructura del código

| Procedimiento | Qué hace |
| --- | --- |
| `MAIN` | Ciclo principal: revisa la escena y, cada vez que cambia el reloj, mueve y dibuja todo |
| `CLEAR_SCREEN` | Pone el modo CGA 04h, el fondo y la paleta |
| `PINTAR_RECT` | Pinta un rectángulo píxel por píxel (`INT 10h`, AH=0Ch) |
| `MOVER_NAVE` / `DIBUJAR_NAVE` | Lee el teclado (`INT 16h`) y dibuja la nave |
| `MOVER_BALA` / `REVISAR_CHOQUE_BALA` | Sube la bala y revisa si choca con un alien |
| `MOVER_ALIENS` / `DIBUJAR_ALIENS` | Movimiento lateral, rebote y bajada de la formación |
| `MOVER_ATACANTE` / `REVISAR_CHOQUE_DIVE_NAVE` | Alien que ataca en picada y su choque con la nave |
| `MOVER_BOMBA` / `DIBUJAR_BOMBA` | Bombas de los aliens |
| `DIBUJAR_PUNTAJE` / `ACTUALIZAR_TEXTO_PUNTOS` | Convierte el puntaje a texto y lo escribe |
| `TOCAR_SONIDO`, `SONIDO_DISPARO`, `SONIDO_INICIO`, `SONIDO_PERDER` | Efectos de sonido con el PC Speaker |
| `TOCAR_MUSICA` | Música de fondo, una nota cada pocos frames |
| `DRAW_MAIN_MENU` / `DRAW_GAME_OVER_MENU` | Pantallas de menú y de game over |
| `CONCLUDE_EXIT_GAME` | Apaga el sonido, vuelve al modo texto y sale |

## Sonido

El PC Speaker se controla con el timer 8253:
divisor = 1193180 / frecuencia → puerto `43h` (0B6h), puerto `42h` (byte bajo y alto), puerto `61h` para encender/apagar.

Efectos: disparo, explosión de alien, fanfarria de inicio, sonido de perder y música de fondo.

## Retos principales

- **Saltos fuera de rango:** en MASM los saltos condicionales solo llegan a ±127 bytes. Se resolvió invirtiendo la condición y usando `JMP`.
- **Alien en picada:** guardar su posición original (`CASA_X`, `CASA_Y`) para que vuelva a la formación.
- **Sonido:** los sonidos duraban casi nada; se usó `INT 15h` (AH=86h) para esperar el tiempo correcto.
- **Música sin detener el juego:** se toca una nota cada pocos frames con un contador.
