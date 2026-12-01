;; ============================================================
;; SNAKE: Operacion Escape  -  Juego en NetLogo (6.x)
;; Snake esquiva soldados y llega a la bandera en 5 ecosistemas
;; ============================================================

globals [
  nivel            ;; nivel actual (1 a 5)
  vidas            ;; vidas restantes
  puntos           ;; puntaje acumulado
  delay            ;; cada cuantos ticks se mueven los soldados (menor = mas rapido)
  ecosistema       ;; nombre del ecosistema del nivel
  juego-activo?    ;; false cuando se gana o se pierde
  color-suelo      ;; color del piso del nivel
  color-obs        ;; color de los obstaculos del nivel
]

breed [ snakes snake ]
breed [ soldados soldado ]
breed [ metas meta ]

patches-own [ obstaculo? visitado? ]

;; ------------------------------------------------------------
;; SETUP
;; ------------------------------------------------------------
to setup
  clear-all
  reset-ticks
  set juego-activo? false
  set-default-shape snakes "serpiente"
  set-default-shape soldados "person"
  set-default-shape metas "flag"
  set nivel 1
  set vidas 5
  set puntos 0
  cargar-nivel
  set juego-activo? true
end

to cargar-nivel
  clear-turtles
  set delay item (nivel - 1) [ 16 13 11 9 7 ]
  set ecosistema item (nivel - 1) [ "Selva" "Desierto" "Pantano" "Tundra" "Volcan" ]
  set color-suelo item (nivel - 1) (list (green + 2) (yellow + 3) (lime - 2) (white - 1) (gray - 3))
  set color-obs item (nivel - 1) (list (green - 3) (brown + 1) (blue - 1) (cyan - 2) (red - 1))
  generar-mapa
  ask patch 11 11 [ set pcolor orange ]
  create-metas 1 [
    set color black
    set size 1.2
    move-to patch 11 11
  ]
  create-snakes 1 [
    set color item (nivel - 1) (list yellow black yellow black lime)
    set size 1.2
    move-to patch -11 -11
  ]
  crear-soldados
  display
  user-message item (nivel - 1) [
    "NIVEL 1 - SELVA: Snake escapa del laboratorio de la Corporacion Venom. Los soldados vigilan la selva. Llega a la bandera (esquina superior derecha) para encontrar el camino al desierto."
    "NIVEL 2 - DESIERTO: Snake cruzo la selva pero Venom envio mas soldados, ahora mas rapidos. Llega a la bandera para alcanzar el pantano."
    "NIVEL 3 - PANTANO: El agua bloquea el paso y los soldados empiezan a PERSEGUIRTE si te acercas. Llega a la bandera para escapar hacia las montanas frias."
    "NIVEL 4 - TUNDRA: El hielo es traicionero y el ejercito es enorme. Los soldados te detectan desde lejos. Solo falta el volcan, donde esta la base de Venom."
    "NIVEL 5 - VOLCAN: La base final de Venom. Soldados muy rapidos y lava por todos lados. Llega a la bandera para destruir la Corporacion y ser libre."
  ]
end

;; ------------------------------------------------------------
;; MAPA Y OBSTACULOS
;; ------------------------------------------------------------
to generar-mapa
  let cantidad 30 + 10 * nivel
  let ok false
  while [ not ok ] [
    ask patches [
      set visitado? false
      ifelse (abs pxcor = max-pxcor or abs pycor = max-pycor) [
        set obstaculo? true
        set pcolor color-obs
      ] [
        set obstaculo? false
        set pcolor color-suelo
      ]
    ]
    ask n-of cantidad (patches with [
        not obstaculo?
        and distance patch -11 -11 > 3
        and distance patch 11 11 > 3 ]) [
      set obstaculo? true
      set pcolor color-obs
    ]
    set ok camino-libre?
  ]
end

;; Revisa que exista al menos un camino de la salida a la meta
to-report camino-libre?
  ask patches [ set visitado? false ]
  let inicio patch -11 -11
  ask inicio [ set visitado? true ]
  let frontera (patch-set inicio)
  while [ any? frontera ] [
    set frontera (patch-set [ neighbors4 with [ not obstaculo? and not visitado? ] ] of frontera)
    ask frontera [ set visitado? true ]
  ]
  report [ visitado? ] of patch 11 11
end

;; ------------------------------------------------------------
;; SOLDADOS
;; ------------------------------------------------------------
to crear-soldados
  create-soldados (1 + nivel) [
    set color magenta
    set size 1.1
    move-to one-of patches with [
      not obstaculo?
      and distance patch -11 -11 > 8
      and not any? soldados-here ]
    set heading one-of [ 0 90 180 270 ]
  ]
end

to mover-soldados
  let j one-of snakes
  let radio item (nivel - 1) [ 0 0 0 3 4 ]
  ask soldados [
    ifelse (radio > 0 and distance j <= radio) [
      perseguir j
    ] [
      patrullar
    ]
  ]
end

to patrullar
  let p patch-ahead 1
  ifelse (p != nobody and not [ obstaculo? ] of p) [
    fd 1
  ] [
    set heading one-of [ 0 90 180 270 ]
  ]
  if random 100 < 10 [ set heading one-of [ 0 90 180 270 ] ]
end

to perseguir [ objetivo ]
  let mejor min-one-of (neighbors4 with [ not obstaculo? ]) [ distance objetivo ]
  if mejor != nobody [
    face mejor
    fd 1
  ]
end

;; ------------------------------------------------------------
;; JUGADOR
;; ------------------------------------------------------------
to mover-jugador [ paso-x paso-y ]
  if juego-activo? != true [ stop ]
  let j one-of snakes
  let destino [ patch-at paso-x paso-y ] of j
  if (destino != nobody and not [ obstaculo? ] of destino) [
    ask j [ move-to destino ]
    revisar-colisiones
    if juego-activo? [ revisar-meta ]
  ]
end

to arriba
  mover-jugador 0 1
end

to abajo
  mover-jugador 0 -1
end

to izquierda
  mover-jugador -1 0
end

to derecha
  mover-jugador 1 0
end

;; ------------------------------------------------------------
;; REGLAS DEL JUEGO
;; ------------------------------------------------------------
to revisar-colisiones
  let j one-of snakes
  if any? soldados with [ distance j < 0.5 ] [ perder-vida ]
end

to revisar-meta
  let j one-of snakes
  if ([ pxcor ] of j = 11 and [ pycor ] of j = 11) [ subir-nivel ]
end

to perder-vida
  set vidas vidas - 1
  ifelse vidas <= 0 [
    set juego-activo? false
    user-message "GAME OVER: los soldados de Venom atraparon a Snake. Presiona setup para intentarlo de nuevo."
  ] [
    ask soldados [ die ]
    ask snakes [ move-to patch -11 -11 ]
    crear-soldados
    user-message (word "Un soldado te toco! Te quedan " vidas " vidas. El nivel se reinicia.")
  ]
end

to subir-nivel
  set puntos puntos + 100 * nivel
  ifelse nivel >= 5 [
    set juego-activo? false
    user-message (word "VICTORIA! Snake destruyo la Corporacion Venom y es libre. Puntaje final: " puntos)
  ] [
    set nivel nivel + 1
    cargar-nivel
  ]
end

;; ------------------------------------------------------------
;; GO (bucle principal)
;; ------------------------------------------------------------
to go
  if juego-activo? != true [ stop ]
  if ticks mod delay = 0 [
    mover-soldados
    revisar-colisiones
  ]
  tick
end
@#$#@#$#@
GRAPHICS-WINDOW
230
10
780
560
-1
-1
22.0
1
10
1
1
1
0
1
1
1
-12
12
-12
12
0
0
1
ticks
30.0

BUTTON
10
10
100
43
setup
setup
NIL
1
T
OBSERVER
NIL
NIL
NIL
NIL
1

BUTTON
110
10
200
43
go
go
T
1
T
OBSERVER
NIL
NIL
NIL
NIL
1

MONITOR
10
60
100
105
Nivel
nivel
0
1
11

MONITOR
110
60
200
105
Vidas
vidas
0
1
11

MONITOR
10
115
100
160
Puntos
puntos
0
1
11

MONITOR
110
115
200
160
Ecosistema
ecosistema
0
1
11

BUTTON
75
260
135
293
W (arriba)
arriba
NIL
1
T
OBSERVER
NIL
W
NIL
NIL
1

BUTTON
10
300
70
333
A (izq)
izquierda
NIL
1
T
OBSERVER
NIL
A
NIL
NIL
1

BUTTON
75
300
135
333
S (abajo)
abajo
NIL
1
T
OBSERVER
NIL
S
NIL
NIL
1

BUTTON
140
300
200
333
D (der)
derecha
NIL
1
T
OBSERVER
NIL
D
NIL
NIL
1

@#$#@#$#@
## QUE ES ESTO

Snake: Operacion Escape. Eres Snake, una serpiente agente que debe cruzar 5 ecosistemas (selva, desierto, pantano, tundra y volcan) esquivando soldados hasta llegar a la bandera.

## COMO JUGAR

1. Presiona `setup` y luego `go`.
2. Muevete con las teclas W A S D (o los botones).
3. Llega a la bandera (esquina superior derecha) sin que te toque un soldado.
4. Tienes 5 vidas. Cada nivel: mas soldados, mas rapidos y nuevos obstaculos.
@#$#@#$#@
default
true
0
Polygon -7500403 true true 150 5 40 250 150 205 260 250

circle
false
0
Circle -7500403 true true 0 0 300

flag
false
0
Rectangle -7500403 true true 60 15 75 300
Polygon -7500403 true true 90 150 270 90 90 30
Line -7500403 true 75 135 90 135
Line -7500403 true 75 45 90 45

person
false
0
Circle -7500403 true true 110 5 80
Polygon -7500403 true true 105 90 120 195 90 285 105 300 135 300 150 225 165 300 195 300 210 285 180 195 195 90
Rectangle -7500403 true true 127 79 172 94
Polygon -7500403 true true 195 90 240 150 225 180 165 105
Polygon -7500403 true true 105 90 60 150 75 180 135 105

serpiente
false
0
Circle -7500403 true true 45 45 210
Circle -1 true false 85 85 50
Circle -1 true false 165 85 50
Circle -16777216 true false 100 100 20
Circle -16777216 true false 180 100 20
Rectangle -2674135 true false 140 200 160 275
@#$#@#$#@
NetLogo 6.4.0
@#$#@#$#@
@#$#@#$#@
@#$#@#$#@
@#$#@#$#@
@#$#@#$#@
default
0.0
-0.2 0 0.0 1.0
0.0 1 1.0 0.0
0.2 0 0.0 1.0
link direction
true
0
Line -7500403 true 150 150 90 180
Line -7500403 true 150 150 210 180
@#$#@#$#@
0
@#$#@#$#@
