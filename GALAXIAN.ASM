
; =====================================================
; CUTE GALAXIAN - juego tipo Galaxian en ensamblador 8086
; Basado en el tutorial de Pong de Programming Dimension
; Modo grafico CGA 320x200 (4 colores) y sonido con PC Speaker
; Autora: Evelyn Crespo
; =====================================================

; STACK: memoria de la pila. CALL guarda aqui la direccion
; a la que debe volver cuando llega a RET.

; GUIA DE SALTOS (despues de CMP A,B, que resta A - B y cambia las banderas):
;   JE  salta si A = B  (ZF = 1)        JNE salta si A <> B (ZF = 0)
;   JL  salta si A < B                  JLE salta si A <= B
;   JG  salta si A > B                  JGE salta si A >= B
;   JZ  salta si el resultado fue 0 (ZF = 1)
;   JMP salta siempre, sin revisar banderas
;   CALL salta a un procedimiento y RET regresa a la linea siguiente
STACK SEGMENT PARA STACK
	DB 64 DUP (' ')                     ; reserva 64 bytes
STACK ENDS

; DATA: todas las variables del juego con su valor inicial
; DB = 1 byte (0 a 255)   DW = 2 bytes (0 a 65535)
; Pantalla: X = columna (0 a 319, crece a la derecha)
;           Y = fila    (0 a 199, crece hacia abajo)
DATA SEGMENT PARA 'DATA'

	; variables de pantalla y control (base de Pong)
	WINDOW_WIDTH DW 140h                ; 140h = 320 pixeles de ancho
	WINDOW_HEIGHT DW 0C8h               ; 0C8h = 200 pixeles de alto
	WINDOW_BOUNDS DW 6                  ; margen de 6 pixeles en los bordes
	TIME_AUX DB 0                       ; centesimas del frame anterior
	GAME_ACTIVE DB 1                    ; 1 = jugando, 0 = perdio
	EXITING_GAME DB 0                   ; 1 = el jugador eligio salir
	CURRENT_SCENE DB 0                  ; 0 = menu, 1 = juego

	; textos del menu y puntaje
	PUNTOS DB 0                         ; puntaje como numero
	TEXT_SCORE DB 'SCORE: ','$'         ; los textos terminan en $ (INT 21h, funcion 09h)
	TEXT_POINTS DB '000','$'            ; puntaje como texto de 3 cifras
	TEXT_TITLE DB '* CUTE GALAXIAN *','$'
	TEXT_START DB 'S - START GAME','$'
	TEXT_EXIT DB 'E - EXIT GAME','$'
	TEXT_KEYS DB 'A/D MOVE   SPACE SHOOT','$'
	TEXT_GAMEOVER DB 'GAME OVER','$'
	TEXT_FINAL DB 'FINAL SCORE: ','$'
	TEXT_AGAIN DB 'R - PLAY AGAIN','$'
	TEXT_MENU DB 'E - MAIN MENU','$'

	; variables para pintar rectangulos
	RECT_X DW 0                         ; columna donde empieza
	RECT_Y DW 0                         ; fila donde empieza
	RECT_W DW 0                         ; ancho
	RECT_H DW 0                         ; alto
	RECT_COLOR DB 0                     ; color: 0 negro, 1 celeste, 2 rosado, 3 blanco

	; nave del jugador
	NAVE_X DW 152                       ; columna inicial (centrada)
	NAVE_Y DW 180                       ; fila (abajo de la pantalla)
	NAVE_W DW 16                        ; ancho
	NAVE_H DW 6                         ; alto
	NAVE_VEL DW 6                       ; pixeles que avanza por tecla

	; disparo del jugador
	BALA_ON DB 0                        ; 0 = no hay bala, 1 = bala subiendo
	BALA_X DW 0
	BALA_Y DW 0
	BALA_W DW 2                         ; ancho
	BALA_H DW 5                         ; alto
	BALA_VEL DW 8                       ; pixeles que sube por frame

	; 8 aliens (fila 1: aliens 1 al 4, fila 2: aliens 5 al 8)
	; cada alien tiene X (columna), Y (fila) y VIVO (1 = vivo, 0 = destruido)
	ALIEN1_X DW 40
	ALIEN1_Y DW 25
	ALIEN1_VIVO DB 1

	ALIEN2_X DW 95
	ALIEN2_Y DW 25
	ALIEN2_VIVO DB 1

	ALIEN3_X DW 150
	ALIEN3_Y DW 25
	ALIEN3_VIVO DB 1

	ALIEN4_X DW 205
	ALIEN4_Y DW 25
	ALIEN4_VIVO DB 1

	ALIEN5_X DW 40
	ALIEN5_Y DW 45
	ALIEN5_VIVO DB 1

	ALIEN6_X DW 95
	ALIEN6_Y DW 45
	ALIEN6_VIVO DB 1

	ALIEN7_X DW 150
	ALIEN7_Y DW 45
	ALIEN7_VIVO DB 1

	ALIEN8_X DW 205
	ALIEN8_Y DW 45
	ALIEN8_VIVO DB 1

	ALIENS_QUEDAN DB 8                  ; cuantos aliens siguen vivos
	ALIEN_TAM DW 10                     ; cada alien mide 10 pixeles
	VEL_ALIENS DW 3                     ; pixeles por frame (+ derecha, - izquierda)
	TOCO_BORDE DB 0                     ; 1 = algun alien toco el borde

	; bala enemiga
	BOMBA_ON DB 0                       ; 0 = no hay bomba cayendo
	BOMBA_X DW 0
	BOMBA_Y DW 0
	BOMBA_VEL DW 4                      ; pixeles que baja por frame
	TURNO_BALA DB 1                     ; que alien dispara la proxima vez

	; alien que baja atacando en picada
	ATACANTE_ON DB 0                    ; 1 = hay un alien atacando
	ATACANTE_NUM DB 0                   ; numero del alien atacante (0 = ninguno)
	CONTADOR_DIVE DB 0                  ; cuenta frames hasta el siguiente ataque
	TURNO_DIVE DB 1                     ; que alien ataca la proxima vez
	CASA_X DW 0                ; lugar de la formacion al que vuelve el atacante
	CASA_Y DW 0

	; variables de sonido
	SONIDO_FREQ DW 1200        ; divisor del timer = 1193180 / frecuencia
	SONIDO_TIEMPO DW 15000     ; duracion en microsegundos

	; musica de fondo, 0 = silencio
	; cada numero es el divisor del timer: 2712 = la, 2280 = do, 2032 = re, 1810 = mi, 1522 = sol, 1356 = la agudo
	MUSICA_NOTAS DW 2712,0,2712,2280,2712,2032,2712,1810,2032,0,1810,2032,2280,0,2415,0
	             DW 2280,0,2280,1810,2280,1522,2280,1356,1522,0,1356,1522,1810,0,2032,0
	MUSICA_POS DW 0            ; posicion en la lista (avanza de 2 en 2 porque cada nota es DW)
	MUSICA_CONT DB 1           ; frames que faltan para cambiar de nota
	FRAMES_NOTA DB 2           ; cuantos frames dura cada nota (mas chico = mas rapido)

DATA ENDS

; CODE: las instrucciones del programa
CODE SEGMENT PARA 'CODE'

	; -----------------------------------------------------
	; MAIN: procedimiento principal
	; 1) prepara DS   2) ciclo CHECK_TIME (un frame por vuelta)   3) salidas
	; -----------------------------------------------------
	MAIN PROC FAR
	ASSUME CS:CODE,DS:DATA,SS:STACK     ; dice a MASM que segmento usa cada registro
	PUSH DS                             ; guarda DS en la pila (como en el tutorial)
	SUB AX,AX                           ; AX = 0
	PUSH AX                             ; guarda 0 en la pila
	MOV AX,DATA                         ; AX = direccion del segmento DATA
	MOV DS,AX                           ; DS apunta a DATA (MOV DS,DATA directo no existe)
	POP AX                              ; saca de la pila
	POP AX                              ; saca de la pila

		CALL CLEAR_SCREEN               ; pone el modo CGA

		CHECK_TIME:                     ; inicio del ciclo: cada vuelta es un frame

			CMP EXITING_GAME,01h        ; CMP resta sin guardar; si son iguales ZF = 1
			JE START_EXIT_PROCESS       ; si EXITING_GAME = 1 (ZF = 1) -> salir

			CMP CURRENT_SCENE,00h
			JE SHOW_MAIN_MENU           ; si CURRENT_SCENE = 0 (ZF = 1) -> menu

			CMP GAME_ACTIVE,00h
			JE SHOW_GAME_OVER           ; si GAME_ACTIVE = 0 (ZF = 1) -> game over

			; revisar reloj del sistema (centesimas en DL)
			MOV AH,2Ch                  ; funcion 2Ch del DOS: leer la hora
			INT 21h                     ; DL = centesimas de segundo

			CMP DL,TIME_AUX             ; compara con el frame anterior
			JE CHECK_TIME               ; si DL = TIME_AUX (ZF = 1): no paso tiempo, repetir

			MOV TIME_AUX,DL             ; guarda el tiempo nuevo

			; limpiar y dibujar todo el frame
			CALL CLEAR_SCREEN           ; borra la pantalla

			; en cada frame: MOVER cambia X y Y, DIBUJAR pinta en la nueva posicion
			; (CALL salta al procedimiento y vuelve con RET)
			CALL MOVER_NAVE
			CALL DIBUJAR_NAVE

			CALL MOVER_BALA
			CALL DIBUJAR_BALA

			CALL MOVER_ALIENS
			CALL MOVER_ATACANTE
			CALL DIBUJAR_ALIENS

			CALL MOVER_BOMBA
			CALL DIBUJAR_BOMBA

			CALL DIBUJAR_PUNTAJE
			CALL TOCAR_MUSICA

			JMP CHECK_TIME              ; JMP salta siempre: siguiente frame

		SHOW_GAME_OVER:
			CALL DRAW_GAME_OVER_MENU    ; dibuja game over y espera R o E
			JMP CHECK_TIME

		SHOW_MAIN_MENU:
			CALL DRAW_MAIN_MENU         ; dibuja el menu y espera S o E
			JMP CHECK_TIME

		START_EXIT_PROCESS:
			CALL CONCLUDE_EXIT_GAME     ; apaga el sonido y termina

		RET
	MAIN ENDP

	; ---------------------------------------
	; NAVE DEL JUGADOR
	; ----------------------------------

	; MOVER_NAVE: lee el teclado y mueve la nave o dispara
	MOVER_NAVE PROC NEAR

		; ver si se presiono una tecla sin detener el ciclo
		MOV AH,01h                      ; funcion 01h: hay tecla? (no espera)
		INT 16h                         ; INT 16h = servicios de teclado
		JZ FIN_MOVER_NAVE               ; ZF = 1 si no hay tecla: salir

		MOV AH,00h                      ; funcion 00h: leer la tecla
		INT 16h                         ; AL = codigo ASCII de la tecla

		CMP AL,'a'                      ; A o a -> izquierda
		JE NAVE_IZQ                     ; si AL = 'a' (ZF = 1)
		CMP AL,'A'
		JE NAVE_IZQ                     ; si AL = 'A' (ZF = 1)
		CMP AL,'d'                      ; D o d -> derecha
		JE NAVE_DER                     ; si AL = 'd' (ZF = 1)
		CMP AL,'D'
		JE NAVE_DER                     ; si AL = 'D' (ZF = 1)
		CMP AL,' '                      ; espacio -> disparar
		JE DISPARAR_BALA                ; si AL = ' ' (ZF = 1)
		RET                             ; otra tecla: no hace nada

		NAVE_IZQ:                       ; mover a la izquierda
			MOV AX,NAVE_VEL             ; AX = 6
			SUB NAVE_X,AX               ; NAVE_X = NAVE_X - 6
			MOV AX,WINDOW_BOUNDS        ; AX = 6 (borde izquierdo)
			CMP NAVE_X,AX               ; se paso del borde izquierdo?
			JL TOPE_IZQ                 ; si NAVE_X < 6: se paso del borde
			RET
			TOPE_IZQ:
				MOV NAVE_X,AX           ; la deja justo en el borde
				RET

		NAVE_DER:                       ; mover a la derecha
			MOV AX,NAVE_VEL
			ADD NAVE_X,AX               ; NAVE_X = NAVE_X + 6
			MOV AX,WINDOW_WIDTH         ; AX = 320
			SUB AX,WINDOW_BOUNDS        ; AX = 320 - 6
			SUB AX,NAVE_W               ; AX = 320 - 6 - 16 = limite derecho
			CMP NAVE_X,AX
			JG TOPE_DER                 ; si NAVE_X > limite: se paso del borde
			RET
			TOPE_DER:
				MOV NAVE_X,AX
				RET

		DISPARAR_BALA:                  ; disparar
			CMP BALA_ON,1               ; ya hay una bala? solo una a la vez
			JE FIN_MOVER_NAVE           ; si BALA_ON = 1 (ZF = 1): no dispara

			MOV AX,NAVE_X               ; AX = NAVE_X
			ADD AX,7                    ; la bala sale del centro de la nave
			MOV BALA_X,AX

			MOV AX,NAVE_Y               ; AX = NAVE_Y
			SUB AX,6                    ; un poco arriba de la nave
			MOV BALA_Y,AX

			MOV BALA_ON,1               ; enciende la bala

			CALL SONIDO_DISPARO         ; sonido de disparo

		FIN_MOVER_NAVE:
		RET
	MOVER_NAVE ENDP

	; DIBUJAR_NAVE: copia los datos de la nave a RECT y llama a PINTAR_RECT
	DIBUJAR_NAVE PROC NEAR

		; base de la nave (rosado)
		MOV AX,NAVE_X
		MOV RECT_X,AX
		MOV AX,NAVE_Y
		MOV RECT_Y,AX
		MOV AX,NAVE_W
		MOV RECT_W,AX
		MOV AX,NAVE_H
		MOV RECT_H,AX
		MOV RECT_COLOR,2                ; base rosada
		CALL PINTAR_RECT

		; punta de la nave (blanco)
		MOV AX,NAVE_X
		ADD AX,6                        ; punta centrada
		MOV RECT_X,AX
		MOV AX,NAVE_Y
		SUB AX,4                        ; 4 pixeles arriba de la base
		MOV RECT_Y,AX
		MOV RECT_W,4
		MOV RECT_H,4
		MOV RECT_COLOR,3                ; punta blanca
		CALL PINTAR_RECT

		RET
	DIBUJAR_NAVE ENDP

	; -----------------------------------------------------
	; DISPARO DEL JUGADOR Y CHOQUE CON CADA ALIEN
	; -----------------------------------------------------

	; MOVER_BALA: sube la bala y revisa si choco con un alien
	MOVER_BALA PROC NEAR

		CMP BALA_ON,0                   ; no hay bala?
		JE FIN_MOVER_BALA               ; si BALA_ON = 0 (ZF = 1): no hay bala, salir

		MOV AX,BALA_VEL                 ; AX = 8
		SUB BALA_Y,AX                   ; BALA_Y = BALA_Y - 8 (sube)

		MOV AX,WINDOW_BOUNDS            ; AX = 6 (borde de arriba)
		CMP BALA_Y,AX                   ; llego arriba?
		JL APAGAR_BALA                  ; si BALA_Y < 6: salio de la pantalla, apagarla

		CALL REVISAR_CHOQUE_BALA        ; revisar si toco un alien
		RET

		APAGAR_BALA:
			MOV BALA_ON,0

		FIN_MOVER_BALA:
		RET
	MOVER_BALA ENDP

	; REVISAR_CHOQUE_BALA: revisa la bala contra cada alien vivo
	; FORMULA (choque de rectangulos, igual que en Pong):
	;   hay choque solo si se cumplen las 4 condiciones a la vez:
	;   1) BALA_X + BALA_W > ALIEN_X              (la bala no esta a la izquierda)
	;   2) BALA_X < ALIEN_X + ALIEN_TAM           (la bala no esta a la derecha)
	;   3) BALA_Y + BALA_H > ALIEN_Y              (la bala no esta arriba)
	;   4) BALA_Y < ALIEN_Y + ALIEN_TAM           (la bala no esta abajo)
	;   si UNA falla, JLE o JGE salta al siguiente alien: no hay choque
	; Ejemplo: alien en X=40,Y=25 (ocupa 40-50 y 25-35), bala en X=44,Y=30:
	;   46>40 si, 44<50 si, 35>25 si, 30<35 si -> CHOQUE
	; El mismo bloque se repite para los 8 aliens.
	REVISAR_CHOQUE_BALA PROC NEAR

		; --- revisar choque con alien 1 ---
		CMP ALIEN1_VIVO,1               ; el alien 1 esta vivo?
		JE CHECK_A1                     ; vivo (ZF = 1): revisar choque
		JMP IR_A2                       ; muerto: pasar al alien 2
		CHECK_A1:
			MOV AX,BALA_X               ; AX = BALA_X
			ADD AX,BALA_W               ; AX = BALA_X + BALA_W (borde derecho de la bala)
			CMP AX,ALIEN1_X             ; condicion 1: compara con el borde izquierdo del alien
			JLE IR_A2                   ; si AX <= ALIEN1_X: bala a la izquierda -> no choca
			MOV AX,ALIEN1_X             ; AX = ALIEN1_X
			ADD AX,ALIEN_TAM            ; AX = ALIEN1_X + 10 (borde derecho del alien)
			CMP BALA_X,AX               ; condicion 2
			JGE IR_A2                   ; si BALA_X >= AX: bala a la derecha -> no choca
			MOV AX,BALA_Y               ; AX = BALA_Y
			ADD AX,BALA_H               ; AX = BALA_Y + BALA_H (borde de abajo de la bala)
			CMP AX,ALIEN1_Y             ; condicion 3
			JLE IR_A2                   ; si AX <= ALIEN1_Y: bala arriba -> no choca
			MOV AX,ALIEN1_Y             ; AX = ALIEN1_Y
			ADD AX,ALIEN_TAM            ; AX = ALIEN1_Y + 10 (borde de abajo del alien)
			CMP BALA_Y,AX               ; condicion 4
			JGE IR_A2                   ; si BALA_Y >= AX: bala abajo -> no choca

			MOV ALIEN1_VIVO,0           ; si llega aqui hay choque: el alien muere
			MOV BALA_ON,0               ; se apaga la bala
			INC PUNTOS                  ; +1 punto
			CMP ATACANTE_ON,1           ; estaba atacando en picada?
			JNE GOLPE_A1                ; no estaba atacando (ZF = 0): sin extra
			CMP ATACANTE_NUM,1          ; el atacante es el alien 1?
			JNE GOLPE_A1                ; no: sin extra
			MOV ATACANTE_ON,0
			MOV ATACANTE_NUM,0
			INC PUNTOS                  ; +1 punto extra
			GOLPE_A1:
			CALL CONTAR_BAJA            ; puntaje, sonido y contar aliens
			RET

		; --- revisar choque con alien 2 ---
		; (aliens 2 al 8: el mismo bloque que el alien 1)
		IR_A2:
		CMP ALIEN2_VIVO,1
		JE CHECK_A2
		JMP IR_A3
		CHECK_A2:
			MOV AX,BALA_X
			ADD AX,BALA_W
			CMP AX,ALIEN2_X
			JLE IR_A3
			MOV AX,ALIEN2_X
			ADD AX,ALIEN_TAM
			CMP BALA_X,AX
			JGE IR_A3
			MOV AX,BALA_Y
			ADD AX,BALA_H
			CMP AX,ALIEN2_Y
			JLE IR_A3
			MOV AX,ALIEN2_Y
			ADD AX,ALIEN_TAM
			CMP BALA_Y,AX
			JGE IR_A3

			MOV ALIEN2_VIVO,0
			MOV BALA_ON,0
			INC PUNTOS
			CMP ATACANTE_ON,1
			JNE GOLPE_A2
			CMP ATACANTE_NUM,2
			JNE GOLPE_A2
			MOV ATACANTE_ON,0
			MOV ATACANTE_NUM,0
			INC PUNTOS
			GOLPE_A2:
			CALL CONTAR_BAJA
			RET

		; --- revisar choque con alien 3 ---
		IR_A3:
		CMP ALIEN3_VIVO,1
		JE CHECK_A3
		JMP IR_A4
		CHECK_A3:
			MOV AX,BALA_X
			ADD AX,BALA_W
			CMP AX,ALIEN3_X
			JLE IR_A4
			MOV AX,ALIEN3_X
			ADD AX,ALIEN_TAM
			CMP BALA_X,AX
			JGE IR_A4
			MOV AX,BALA_Y
			ADD AX,BALA_H
			CMP AX,ALIEN3_Y
			JLE IR_A4
			MOV AX,ALIEN3_Y
			ADD AX,ALIEN_TAM
			CMP BALA_Y,AX
			JGE IR_A4

			MOV ALIEN3_VIVO,0
			MOV BALA_ON,0
			INC PUNTOS
			CMP ATACANTE_ON,1
			JNE GOLPE_A3
			CMP ATACANTE_NUM,3
			JNE GOLPE_A3
			MOV ATACANTE_ON,0
			MOV ATACANTE_NUM,0
			INC PUNTOS
			GOLPE_A3:
			CALL CONTAR_BAJA
			RET

		; --- revisar choque con alien 4 ---
		IR_A4:
		CMP ALIEN4_VIVO,1
		JE CHECK_A4
		JMP IR_A5
		CHECK_A4:
			MOV AX,BALA_X
			ADD AX,BALA_W
			CMP AX,ALIEN4_X
			JLE IR_A5
			MOV AX,ALIEN4_X
			ADD AX,ALIEN_TAM
			CMP BALA_X,AX
			JGE IR_A5
			MOV AX,BALA_Y
			ADD AX,BALA_H
			CMP AX,ALIEN4_Y
			JLE IR_A5
			MOV AX,ALIEN4_Y
			ADD AX,ALIEN_TAM
			CMP BALA_Y,AX
			JGE IR_A5

			MOV ALIEN4_VIVO,0
			MOV BALA_ON,0
			INC PUNTOS
			CMP ATACANTE_ON,1
			JNE GOLPE_A4
			CMP ATACANTE_NUM,4
			JNE GOLPE_A4
			MOV ATACANTE_ON,0
			MOV ATACANTE_NUM,0
			INC PUNTOS
			GOLPE_A4:
			CALL CONTAR_BAJA
			RET

		; --- revisar choque con alien 5 ---
		IR_A5:
		CMP ALIEN5_VIVO,1
		JE CHECK_A5
		JMP IR_A6
		CHECK_A5:
			MOV AX,BALA_X
			ADD AX,BALA_W
			CMP AX,ALIEN5_X
			JLE IR_A6
			MOV AX,ALIEN5_X
			ADD AX,ALIEN_TAM
			CMP BALA_X,AX
			JGE IR_A6
			MOV AX,BALA_Y
			ADD AX,BALA_H
			CMP AX,ALIEN5_Y
			JLE IR_A6
			MOV AX,ALIEN5_Y
			ADD AX,ALIEN_TAM
			CMP BALA_Y,AX
			JGE IR_A6

			MOV ALIEN5_VIVO,0
			MOV BALA_ON,0
			INC PUNTOS
			CMP ATACANTE_ON,1
			JNE GOLPE_A5
			CMP ATACANTE_NUM,5
			JNE GOLPE_A5
			MOV ATACANTE_ON,0
			MOV ATACANTE_NUM,0
			INC PUNTOS
			GOLPE_A5:
			CALL CONTAR_BAJA
			RET

		; --- revisar choque con alien 6 ---
		IR_A6:
		CMP ALIEN6_VIVO,1
		JE CHECK_A6
		JMP IR_A7
		CHECK_A6:
			MOV AX,BALA_X
			ADD AX,BALA_W
			CMP AX,ALIEN6_X
			JLE IR_A7
			MOV AX,ALIEN6_X
			ADD AX,ALIEN_TAM
			CMP BALA_X,AX
			JGE IR_A7
			MOV AX,BALA_Y
			ADD AX,BALA_H
			CMP AX,ALIEN6_Y
			JLE IR_A7
			MOV AX,ALIEN6_Y
			ADD AX,ALIEN_TAM
			CMP BALA_Y,AX
			JGE IR_A7

			MOV ALIEN6_VIVO,0
			MOV BALA_ON,0
			INC PUNTOS
			CMP ATACANTE_ON,1
			JNE GOLPE_A6
			CMP ATACANTE_NUM,6
			JNE GOLPE_A6
			MOV ATACANTE_ON,0
			MOV ATACANTE_NUM,0
			INC PUNTOS
			GOLPE_A6:
			CALL CONTAR_BAJA
			RET

		; --- revisar choque con alien 7 ---
		IR_A7:
		CMP ALIEN7_VIVO,1
		JE CHECK_A7
		JMP IR_A8
		CHECK_A7:
			MOV AX,BALA_X
			ADD AX,BALA_W
			CMP AX,ALIEN7_X
			JLE IR_A8
			MOV AX,ALIEN7_X
			ADD AX,ALIEN_TAM
			CMP BALA_X,AX
			JGE IR_A8
			MOV AX,BALA_Y
			ADD AX,BALA_H
			CMP AX,ALIEN7_Y
			JLE IR_A8
			MOV AX,ALIEN7_Y
			ADD AX,ALIEN_TAM
			CMP BALA_Y,AX
			JGE IR_A8

			MOV ALIEN7_VIVO,0
			MOV BALA_ON,0
			INC PUNTOS
			CMP ATACANTE_ON,1
			JNE GOLPE_A7
			CMP ATACANTE_NUM,7
			JNE GOLPE_A7
			MOV ATACANTE_ON,0
			MOV ATACANTE_NUM,0
			INC PUNTOS
			GOLPE_A7:
			CALL CONTAR_BAJA
			RET

		; --- revisar choque con alien 8 ---
		IR_A8:
		CMP ALIEN8_VIVO,1
		JE CHECK_A8
		JMP FIN_CHOQUE_BALA
		CHECK_A8:
			MOV AX,BALA_X
			ADD AX,BALA_W
			CMP AX,ALIEN8_X
			JLE FIN_CHOQUE_BALA
			MOV AX,ALIEN8_X
			ADD AX,ALIEN_TAM
			CMP BALA_X,AX
			JGE FIN_CHOQUE_BALA
			MOV AX,BALA_Y
			ADD AX,BALA_H
			CMP AX,ALIEN8_Y
			JLE FIN_CHOQUE_BALA
			MOV AX,ALIEN8_Y
			ADD AX,ALIEN_TAM
			CMP BALA_Y,AX
			JGE FIN_CHOQUE_BALA

			MOV ALIEN8_VIVO,0
			MOV BALA_ON,0
			INC PUNTOS
			CMP ATACANTE_ON,1
			JNE GOLPE_A8
			CMP ATACANTE_NUM,8
			JNE GOLPE_A8
			MOV ATACANTE_ON,0
			MOV ATACANTE_NUM,0
			INC PUNTOS
			GOLPE_A8:
			CALL CONTAR_BAJA

		FIN_CHOQUE_BALA:
		RET
	REVISAR_CHOQUE_BALA ENDP

	; CONTAR_BAJA: actualiza el puntaje, suena la explosion y cuenta aliens
	CONTAR_BAJA PROC NEAR

		CALL ACTUALIZAR_TEXTO_PUNTOS

		MOV SONIDO_FREQ,3800            ; sonido grave de explosion
		MOV SONIDO_TIEMPO,30000
		CALL TOCAR_SONIDO

		DEC ALIENS_QUEDAN               ; queda un alien menos
		CMP ALIENS_QUEDAN,0             ; ALIENS_QUEDAN = 0?
		JNE FIN_CONTAR_BAJA             ; no es 0 (ZF = 0): todavia hay aliens
		CALL REINICIAR_ALIENS           ; si no quedan, nueva oleada

		FIN_CONTAR_BAJA:
		RET
	CONTAR_BAJA ENDP

	; DIBUJAR_BALA: pinta la bala (blanca) si esta encendida
	DIBUJAR_BALA PROC NEAR

		CMP BALA_ON,0
		JE FIN_DIBUJAR_BALA

		MOV AX,BALA_X
		MOV RECT_X,AX
		MOV AX,BALA_Y
		MOV RECT_Y,AX
		MOV RECT_W,2
		MOV RECT_H,5
		MOV RECT_COLOR,3                ; bala blanca
		CALL PINTAR_RECT

		FIN_DIBUJAR_BALA:
		RET
	DIBUJAR_BALA ENDP

	; -----------------------------------------------------
	; MOVIMIENTO DE LOS 8 ALIENS EN FORMACION
	; -----------------------------------------------------

	; MOVER_ALIENS: mueve la formacion de lado a lado
	; FORMULAS:
	;   cada frame:  ALIEN_X = ALIEN_X + VEL_ALIENS   (VEL = 3 derecha, -3 izquierda)
	;   toca borde si ALIEN_X <= 8  o  ALIEN_X >= 300
	;   rebote:      VEL_ALIENS = -VEL_ALIENS  (NEG)   y   ALIEN_Y = ALIEN_Y + 8
	;   pierde si    ALIEN_Y >= 170 (la formacion llego abajo)
	MOVER_ALIENS PROC NEAR

		MOV TOCO_BORDE,0                ; todavia nadie toco el borde
		MOV BX,VEL_ALIENS               ; BX = velocidad (+3 o -3)

		; mover alien 1 si esta vivo y no esta en picada
		CMP ALIEN1_VIVO,1               ; el alien 1 esta vivo?
		JNE MOVER_A2                    ; si no esta vivo (ZF = 0): saltar
		CMP ATACANTE_NUM,1              ; si esta en picada, no se mueve con la formacion
		JE MOVER_A2                     ; si es el atacante (ZF = 1): saltar
		ADD ALIEN1_X,BX                 ; avanza a la derecha o a la izquierda
		CMP ALIEN1_X,8                  ; toco el borde izquierdo?
		JLE BORDE_A1                    ; si ALIEN1_X <= 8: toco el borde
		CMP ALIEN1_X,300                ; toco el borde derecho?
		JGE BORDE_A1                    ; si ALIEN1_X >= 300: toco el borde
		JMP MOVER_A2                    ; no toco: siguiente alien
		BORDE_A1:
			MOV TOCO_BORDE,1            ; marca que hay que rebotar

		; (aliens 2 al 8: el mismo bloque que el alien 1)
		MOVER_A2:
		CMP ALIEN2_VIVO,1
		JNE MOVER_A3
		CMP ATACANTE_NUM,2
		JE MOVER_A3
		ADD ALIEN2_X,BX
		CMP ALIEN2_X,8
		JLE BORDE_A2
		CMP ALIEN2_X,300
		JGE BORDE_A2
		JMP MOVER_A3
		BORDE_A2:
			MOV TOCO_BORDE,1

		MOVER_A3:
		CMP ALIEN3_VIVO,1
		JNE MOVER_A4
		CMP ATACANTE_NUM,3
		JE MOVER_A4
		ADD ALIEN3_X,BX
		CMP ALIEN3_X,8
		JLE BORDE_A3
		CMP ALIEN3_X,300
		JGE BORDE_A3
		JMP MOVER_A4
		BORDE_A3:
			MOV TOCO_BORDE,1

		MOVER_A4:
		CMP ALIEN4_VIVO,1
		JNE MOVER_A5
		CMP ATACANTE_NUM,4
		JE MOVER_A5
		ADD ALIEN4_X,BX
		CMP ALIEN4_X,8
		JLE BORDE_A4
		CMP ALIEN4_X,300
		JGE BORDE_A4
		JMP MOVER_A5
		BORDE_A4:
			MOV TOCO_BORDE,1

		MOVER_A5:
		CMP ALIEN5_VIVO,1
		JNE MOVER_A6
		CMP ATACANTE_NUM,5
		JE MOVER_A6
		ADD ALIEN5_X,BX
		CMP ALIEN5_X,8
		JLE BORDE_A5
		CMP ALIEN5_X,300
		JGE BORDE_A5
		JMP MOVER_A6
		BORDE_A5:
			MOV TOCO_BORDE,1

		MOVER_A6:
		CMP ALIEN6_VIVO,1
		JNE MOVER_A7
		CMP ATACANTE_NUM,6
		JE MOVER_A7
		ADD ALIEN6_X,BX
		CMP ALIEN6_X,8
		JLE BORDE_A6
		CMP ALIEN6_X,300
		JGE BORDE_A6
		JMP MOVER_A7
		BORDE_A6:
			MOV TOCO_BORDE,1

		MOVER_A7:
		CMP ALIEN7_VIVO,1
		JNE MOVER_A8
		CMP ATACANTE_NUM,7
		JE MOVER_A8
		ADD ALIEN7_X,BX
		CMP ALIEN7_X,8
		JLE BORDE_A7
		CMP ALIEN7_X,300
		JGE BORDE_A7
		JMP MOVER_A8
		BORDE_A7:
			MOV TOCO_BORDE,1

		MOVER_A8:
		CMP ALIEN8_VIVO,1
		JNE MOVER_CASA
		CMP ATACANTE_NUM,8
		JE MOVER_CASA
		ADD ALIEN8_X,BX
		CMP ALIEN8_X,8
		JLE BORDE_A8
		CMP ALIEN8_X,300
		JGE BORDE_A8
		JMP MOVER_CASA
		BORDE_A8:
			MOV TOCO_BORDE,1

		; el lugar al que vuelve el atacante tambien avanza con la formacion
		MOVER_CASA:
		CMP ATACANTE_ON,1
		JNE REVISAR_REBOTE
		ADD CASA_X,BX                   ; la casa del atacante se mueve con la formacion

		REVISAR_REBOTE:
		CMP TOCO_BORDE,1                ; algun alien toco el borde?
		JE HACER_REBOTE                 ; si TOCO_BORDE = 1 (ZF = 1): rebotar
		RET                             ; no toco: terminar

		; cambiar direccion y bajar todos los aliens vivos
		HACER_REBOTE:
			NEG VEL_ALIENS              ; NEG cambia el signo: 3 -> -3 (rebote, como en Pong)
			MOV BX,VEL_ALIENS           ; BX = nueva velocidad

			; la casa del atacante rebota y baja igual que los demas
			CMP ATACANTE_ON,1
			JNE BAJAR_A1
			ADD CASA_X,BX
			ADD CASA_Y,8

			BAJAR_A1:
			CMP ALIEN1_VIVO,1
			JNE BAJAR_A2
			CMP ATACANTE_NUM,1
			JE BAJAR_A2
			ADD ALIEN1_X,BX             ; se mueve con la nueva direccion
			ADD ALIEN1_Y,8              ; baja 8 pixeles
			CMP ALIEN1_Y,170            ; llego abajo (fila 170)?
			JL BAJAR_A2                 ; si ALIEN1_Y < 170: todo bien, siguiente
			JMP PERDIO_POR_BAJADA       ; si llego, el jugador pierde

			; (aliens 2 al 8: el mismo bloque que el alien 1)
			BAJAR_A2:
			CMP ALIEN2_VIVO,1
			JNE BAJAR_A3
			CMP ATACANTE_NUM,2
			JE BAJAR_A3
			ADD ALIEN2_X,BX
			ADD ALIEN2_Y,8
			CMP ALIEN2_Y,170
			JL BAJAR_A3
			JMP PERDIO_POR_BAJADA

			BAJAR_A3:
			CMP ALIEN3_VIVO,1
			JNE BAJAR_A4
			CMP ATACANTE_NUM,3
			JE BAJAR_A4
			ADD ALIEN3_X,BX
			ADD ALIEN3_Y,8
			CMP ALIEN3_Y,170
			JL BAJAR_A4
			JMP PERDIO_POR_BAJADA

			BAJAR_A4:
			CMP ALIEN4_VIVO,1
			JNE BAJAR_A5
			CMP ATACANTE_NUM,4
			JE BAJAR_A5
			ADD ALIEN4_X,BX
			ADD ALIEN4_Y,8
			CMP ALIEN4_Y,170
			JL BAJAR_A5
			JMP PERDIO_POR_BAJADA

			BAJAR_A5:
			CMP ALIEN5_VIVO,1
			JNE BAJAR_A6
			CMP ATACANTE_NUM,5
			JE BAJAR_A6
			ADD ALIEN5_X,BX
			ADD ALIEN5_Y,8
			CMP ALIEN5_Y,170
			JL BAJAR_A6
			JMP PERDIO_POR_BAJADA

			BAJAR_A6:
			CMP ALIEN6_VIVO,1
			JNE BAJAR_A7
			CMP ATACANTE_NUM,6
			JE BAJAR_A7
			ADD ALIEN6_X,BX
			ADD ALIEN6_Y,8
			CMP ALIEN6_Y,170
			JL BAJAR_A7
			JMP PERDIO_POR_BAJADA

			BAJAR_A7:
			CMP ALIEN7_VIVO,1
			JNE BAJAR_A8
			CMP ATACANTE_NUM,7
			JE BAJAR_A8
			ADD ALIEN7_X,BX
			ADD ALIEN7_Y,8
			CMP ALIEN7_Y,170
			JL BAJAR_A8
			JMP PERDIO_POR_BAJADA

			BAJAR_A8:
			CMP ALIEN8_VIVO,1
			JNE FIN_MOVER_ALIENS
			CMP ATACANTE_NUM,8
			JE FIN_MOVER_ALIENS
			ADD ALIEN8_X,BX
			ADD ALIEN8_Y,8
			CMP ALIEN8_Y,170
			JL FIN_MOVER_ALIENS

		PERDIO_POR_BAJADA:
			MOV GAME_ACTIVE,0           ; GAME_ACTIVE = 0 -> game over
			CALL SONIDO_PERDER

		FIN_MOVER_ALIENS:
		RET
	MOVER_ALIENS ENDP

	; -----------------------------------------------------
	; ATAQUE EN PICADA (UN ALIEN SE LANZA CONTRA LA NAVE)
	; -----------------------------------------------------

	; MOVER_ATACANTE: ataque en picada
	; FORMULAS:
	;   cada frame CONTADOR_DIVE = CONTADOR_DIVE + 1; si llega a 50 sale un atacante
	;   TURNO_DIVE va 1,2,...,8,1,2... para elegir que alien ataca
	;   en picada: ALIEN_Y = ALIEN_Y + 4
	;              si ALIEN_X < NAVE_X  -> ALIEN_X = ALIEN_X + 2 (va a la derecha)
	;              si no                -> ALIEN_X = ALIEN_X - 2 (va a la izquierda)
	;   si ALIEN_Y >= 190 vuelve a su lugar (CASA_X, CASA_Y)
	MOVER_ATACANTE PROC NEAR

		CMP ATACANTE_ON,1               ; ya hay un alien atacando?
		JNE ELEGIR_ATACANTE             ; si no hay atacante (ZF = 0): elegir uno
		JMP BAJAR_ATACANTE              ; si hay: moverlo

		ELEGIR_ATACANTE:
		; esperar 50 frames antes de lanzar un alien
		INC CONTADOR_DIVE               ; cuenta un frame mas
		CMP CONTADOR_DIVE,50            ; ya pasaron 50 frames?
		JGE LANZAR_ATACANTE             ; si CONTADOR_DIVE >= 50: lanzar
		RET                             ; todavia no

		LANZAR_ATACANTE:
		MOV CONTADOR_DIVE,0             ; reinicia la cuenta

		; ir rotando del alien 1 al 8
		MOV AL,TURNO_DIVE               ; AL = alien al que le toca
		INC TURNO_DIVE                  ; el turno avanza
		CMP TURNO_DIVE,9                ; paso del 8?
		JL PROBAR_CANDIDATO             ; si TURNO_DIVE < 9: sigue
		MOV TURNO_DIVE,1                ; despues del 8 vuelve al 1

		PROBAR_CANDIDATO:
		CMP AL,1                        ; le toca al alien 1?
		JNE CAND_2                      ; no (ZF = 0): probar el 2
		CMP ALIEN1_VIVO,1               ; el alien 1 esta vivo?
		JE LANZA_1                      ; vivo (ZF = 1): lanzarlo
		RET                             ; esta muerto: no ataca esta vez
		LANZA_1:
		MOV ATACANTE_NUM,1              ; el alien 1 es el atacante
		MOV AX,ALIEN1_X
		MOV CASA_X,AX                   ; guarda su lugar en la formacion
		MOV AX,ALIEN1_Y
		MOV CASA_Y,AX
		MOV ATACANTE_ON,1               ; empieza el ataque
		RET

		; (aliens 2 al 8: el mismo bloque que el alien 1)
		CAND_2:
		CMP AL,2
		JNE CAND_3
		CMP ALIEN2_VIVO,1
		JE LANZA_2
		RET
		LANZA_2:
		MOV ATACANTE_NUM,2
		MOV AX,ALIEN2_X
		MOV CASA_X,AX
		MOV AX,ALIEN2_Y
		MOV CASA_Y,AX
		MOV ATACANTE_ON,1
		RET

		CAND_3:
		CMP AL,3
		JNE CAND_4
		CMP ALIEN3_VIVO,1
		JE LANZA_3
		RET
		LANZA_3:
		MOV ATACANTE_NUM,3
		MOV AX,ALIEN3_X
		MOV CASA_X,AX
		MOV AX,ALIEN3_Y
		MOV CASA_Y,AX
		MOV ATACANTE_ON,1
		RET

		CAND_4:
		CMP AL,4
		JNE CAND_5
		CMP ALIEN4_VIVO,1
		JE LANZA_4
		RET
		LANZA_4:
		MOV ATACANTE_NUM,4
		MOV AX,ALIEN4_X
		MOV CASA_X,AX
		MOV AX,ALIEN4_Y
		MOV CASA_Y,AX
		MOV ATACANTE_ON,1
		RET

		CAND_5:
		CMP AL,5
		JNE CAND_6
		CMP ALIEN5_VIVO,1
		JE LANZA_5
		RET
		LANZA_5:
		MOV ATACANTE_NUM,5
		MOV AX,ALIEN5_X
		MOV CASA_X,AX
		MOV AX,ALIEN5_Y
		MOV CASA_Y,AX
		MOV ATACANTE_ON,1
		RET

		CAND_6:
		CMP AL,6
		JNE CAND_7
		CMP ALIEN6_VIVO,1
		JE LANZA_6
		RET
		LANZA_6:
		MOV ATACANTE_NUM,6
		MOV AX,ALIEN6_X
		MOV CASA_X,AX
		MOV AX,ALIEN6_Y
		MOV CASA_Y,AX
		MOV ATACANTE_ON,1
		RET

		CAND_7:
		CMP AL,7
		JNE CAND_8
		CMP ALIEN7_VIVO,1
		JE LANZA_7
		RET
		LANZA_7:
		MOV ATACANTE_NUM,7
		MOV AX,ALIEN7_X
		MOV CASA_X,AX
		MOV AX,ALIEN7_Y
		MOV CASA_Y,AX
		MOV ATACANTE_ON,1
		RET

		CAND_8:
		CMP ALIEN8_VIVO,1
		JE LANZA_8
		RET
		LANZA_8:
		MOV ATACANTE_NUM,8
		MOV AX,ALIEN8_X
		MOV CASA_X,AX
		MOV AX,ALIEN8_Y
		MOV CASA_Y,AX
		MOV ATACANTE_ON,1
		RET

		; mover el alien atacante hacia abajo y seguir la nave
		BAJAR_ATACANTE:
		CMP ATACANTE_NUM,1              ; busca cual alien ataca y salta a su bloque
		JNE NO_DIVE_1                   ; no es el 1 (ZF = 0): revisar el 2
		JMP DIVE_1                      ; es el 1: moverlo
		NO_DIVE_1:
		CMP ATACANTE_NUM,2
		JNE NO_DIVE_2
		JMP DIVE_2
		NO_DIVE_2:
		CMP ATACANTE_NUM,3
		JNE NO_DIVE_3
		JMP DIVE_3
		NO_DIVE_3:
		CMP ATACANTE_NUM,4
		JNE NO_DIVE_4
		JMP DIVE_4
		NO_DIVE_4:
		CMP ATACANTE_NUM,5
		JNE NO_DIVE_5
		JMP DIVE_5
		NO_DIVE_5:
		CMP ATACANTE_NUM,6
		JNE NO_DIVE_6
		JMP DIVE_6
		NO_DIVE_6:
		CMP ATACANTE_NUM,7
		JNE NO_DIVE_7
		JMP DIVE_7
		NO_DIVE_7:
		CMP ATACANTE_NUM,8
		JNE NO_DIVE_8
		JMP DIVE_8
		NO_DIVE_8:
		MOV ATACANTE_ON,0
		MOV ATACANTE_NUM,0
		RET

		DIVE_1:
			ADD ALIEN1_Y,4              ; baja 4 pixeles
			MOV AX,NAVE_X               ; AX = NAVE_X
			CMP ALIEN1_X,AX             ; esta a la izquierda de la nave?
			JL DIVE_1_DER               ; si ALIEN1_X < NAVE_X: ir a la derecha
			SUB ALIEN1_X,2              ; no: se mueve a la izquierda
			JMP DIVE_1_CHECK            ; ya se movio: revisar choque
			DIVE_1_DER:
			ADD ALIEN1_X,2              ; si: se mueve a la derecha (persigue la nave)
			DIVE_1_CHECK:
			MOV AX,ALIEN1_X
			MOV RECT_X,AX               ; RECT_X = posicion del alien (para el choque)
			MOV AX,ALIEN1_Y
			MOV RECT_Y,AX
			CALL REVISAR_CHOQUE_DIVE_NAVE   ; toco la nave?
			CMP ALIEN1_Y,190            ; llego al fondo (fila 190)?
			JGE DIVE_1_VUELVE           ; si ALIEN1_Y >= 190: volver
			RET                         ; si no: sigue bajando
			DIVE_1_VUELVE:
			; no choco: vuelve a su lugar en la formacion
			MOV AX,CASA_X
			MOV ALIEN1_X,AX             ; vuelve a su lugar en la formacion
			MOV AX,CASA_Y
			MOV ALIEN1_Y,AX
			MOV ATACANTE_ON,0           ; termina el ataque
			MOV ATACANTE_NUM,0
			RET

		; (aliens 2 al 8: el mismo bloque que el alien 1)
		DIVE_2:
			ADD ALIEN2_Y,4
			MOV AX,NAVE_X
			CMP ALIEN2_X,AX
			JL DIVE_2_DER
			SUB ALIEN2_X,2
			JMP DIVE_2_CHECK
			DIVE_2_DER:
			ADD ALIEN2_X,2
			DIVE_2_CHECK:
			MOV AX,ALIEN2_X
			MOV RECT_X,AX
			MOV AX,ALIEN2_Y
			MOV RECT_Y,AX
			CALL REVISAR_CHOQUE_DIVE_NAVE
			CMP ALIEN2_Y,190
			JGE DIVE_2_VUELVE
			RET
			DIVE_2_VUELVE:
			; no choco: vuelve a su lugar en la formacion
			MOV AX,CASA_X
			MOV ALIEN2_X,AX
			MOV AX,CASA_Y
			MOV ALIEN2_Y,AX
			MOV ATACANTE_ON,0
			MOV ATACANTE_NUM,0
			RET

		DIVE_3:
			ADD ALIEN3_Y,4
			MOV AX,NAVE_X
			CMP ALIEN3_X,AX
			JL DIVE_3_DER
			SUB ALIEN3_X,2
			JMP DIVE_3_CHECK
			DIVE_3_DER:
			ADD ALIEN3_X,2
			DIVE_3_CHECK:
			MOV AX,ALIEN3_X
			MOV RECT_X,AX
			MOV AX,ALIEN3_Y
			MOV RECT_Y,AX
			CALL REVISAR_CHOQUE_DIVE_NAVE
			CMP ALIEN3_Y,190
			JGE DIVE_3_VUELVE
			RET
			DIVE_3_VUELVE:
			; no choco: vuelve a su lugar en la formacion
			MOV AX,CASA_X
			MOV ALIEN3_X,AX
			MOV AX,CASA_Y
			MOV ALIEN3_Y,AX
			MOV ATACANTE_ON,0
			MOV ATACANTE_NUM,0
			RET

		DIVE_4:
			ADD ALIEN4_Y,4
			MOV AX,NAVE_X
			CMP ALIEN4_X,AX
			JL DIVE_4_DER
			SUB ALIEN4_X,2
			JMP DIVE_4_CHECK
			DIVE_4_DER:
			ADD ALIEN4_X,2
			DIVE_4_CHECK:
			MOV AX,ALIEN4_X
			MOV RECT_X,AX
			MOV AX,ALIEN4_Y
			MOV RECT_Y,AX
			CALL REVISAR_CHOQUE_DIVE_NAVE
			CMP ALIEN4_Y,190
			JGE DIVE_4_VUELVE
			RET
			DIVE_4_VUELVE:
			; no choco: vuelve a su lugar en la formacion
			MOV AX,CASA_X
			MOV ALIEN4_X,AX
			MOV AX,CASA_Y
			MOV ALIEN4_Y,AX
			MOV ATACANTE_ON,0
			MOV ATACANTE_NUM,0
			RET

		DIVE_5:
			ADD ALIEN5_Y,4
			MOV AX,NAVE_X
			CMP ALIEN5_X,AX
			JL DIVE_5_DER
			SUB ALIEN5_X,2
			JMP DIVE_5_CHECK
			DIVE_5_DER:
			ADD ALIEN5_X,2
			DIVE_5_CHECK:
			MOV AX,ALIEN5_X
			MOV RECT_X,AX
			MOV AX,ALIEN5_Y
			MOV RECT_Y,AX
			CALL REVISAR_CHOQUE_DIVE_NAVE
			CMP ALIEN5_Y,190
			JGE DIVE_5_VUELVE
			RET
			DIVE_5_VUELVE:
			; no choco: vuelve a su lugar en la formacion
			MOV AX,CASA_X
			MOV ALIEN5_X,AX
			MOV AX,CASA_Y
			MOV ALIEN5_Y,AX
			MOV ATACANTE_ON,0
			MOV ATACANTE_NUM,0
			RET

		DIVE_6:
			ADD ALIEN6_Y,4
			MOV AX,NAVE_X
			CMP ALIEN6_X,AX
			JL DIVE_6_DER
			SUB ALIEN6_X,2
			JMP DIVE_6_CHECK
			DIVE_6_DER:
			ADD ALIEN6_X,2
			DIVE_6_CHECK:
			MOV AX,ALIEN6_X
			MOV RECT_X,AX
			MOV AX,ALIEN6_Y
			MOV RECT_Y,AX
			CALL REVISAR_CHOQUE_DIVE_NAVE
			CMP ALIEN6_Y,190
			JGE DIVE_6_VUELVE
			RET
			DIVE_6_VUELVE:
			; no choco: vuelve a su lugar en la formacion
			MOV AX,CASA_X
			MOV ALIEN6_X,AX
			MOV AX,CASA_Y
			MOV ALIEN6_Y,AX
			MOV ATACANTE_ON,0
			MOV ATACANTE_NUM,0
			RET

		DIVE_7:
			ADD ALIEN7_Y,4
			MOV AX,NAVE_X
			CMP ALIEN7_X,AX
			JL DIVE_7_DER
			SUB ALIEN7_X,2
			JMP DIVE_7_CHECK
			DIVE_7_DER:
			ADD ALIEN7_X,2
			DIVE_7_CHECK:
			MOV AX,ALIEN7_X
			MOV RECT_X,AX
			MOV AX,ALIEN7_Y
			MOV RECT_Y,AX
			CALL REVISAR_CHOQUE_DIVE_NAVE
			CMP ALIEN7_Y,190
			JGE DIVE_7_VUELVE
			RET
			DIVE_7_VUELVE:
			; no choco: vuelve a su lugar en la formacion
			MOV AX,CASA_X
			MOV ALIEN7_X,AX
			MOV AX,CASA_Y
			MOV ALIEN7_Y,AX
			MOV ATACANTE_ON,0
			MOV ATACANTE_NUM,0
			RET

		DIVE_8:
			ADD ALIEN8_Y,4
			MOV AX,NAVE_X
			CMP ALIEN8_X,AX
			JL DIVE_8_DER
			SUB ALIEN8_X,2
			JMP DIVE_8_CHECK
			DIVE_8_DER:
			ADD ALIEN8_X,2
			DIVE_8_CHECK:
			MOV AX,ALIEN8_X
			MOV RECT_X,AX
			MOV AX,ALIEN8_Y
			MOV RECT_Y,AX
			CALL REVISAR_CHOQUE_DIVE_NAVE
			CMP ALIEN8_Y,190
			JGE DIVE_8_VUELVE
			RET
			DIVE_8_VUELVE:
			; no choco: vuelve a su lugar en la formacion
			MOV AX,CASA_X
			MOV ALIEN8_X,AX
			MOV AX,CASA_Y
			MOV ALIEN8_Y,AX
			MOV ATACANTE_ON,0
			MOV ATACANTE_NUM,0
			RET

	MOVER_ATACANTE ENDP

	; REVISAR_CHOQUE_DIVE_NAVE: choque del alien atacante con la nave
	; (las mismas 4 comparaciones de rectangulos)
	REVISAR_CHOQUE_DIVE_NAVE PROC NEAR

		; RECT_X y RECT_Y traen la posicion del alien atacante
		MOV AX,RECT_X
		ADD AX,ALIEN_TAM                ; AX = borde derecho del alien
		CMP AX,NAVE_X
		JLE NO_CHOCO_DIVE               ; alien a la izquierda de la nave -> no choca

		MOV AX,NAVE_X
		ADD AX,NAVE_W                   ; AX = borde derecho de la nave
		CMP RECT_X,AX
		JGE NO_CHOCO_DIVE               ; alien a la derecha -> no choca

		MOV AX,RECT_Y
		ADD AX,ALIEN_TAM                ; AX = borde de abajo del alien
		CMP AX,NAVE_Y
		JLE NO_CHOCO_DIVE               ; alien arriba de la nave -> no choca

		MOV AX,NAVE_Y
		ADD AX,NAVE_H                   ; AX = borde de abajo de la nave
		CMP RECT_Y,AX
		JGE NO_CHOCO_DIVE               ; alien abajo -> no choca

		MOV ATACANTE_ON,0               ; si llega aqui hay choque
		MOV ATACANTE_NUM,0
		MOV GAME_ACTIVE,0               ; GAME_ACTIVE = 0 -> game over
		CALL SONIDO_PERDER

		NO_CHOCO_DIVE:
		RET
	REVISAR_CHOQUE_DIVE_NAVE ENDP

	; -----------------------------------------------------
	; DIBUJAR LOS 8 ALIENS Y REINICIAR OLEADA
	; -----------------------------------------------------

	; DIBUJAR_ALIENS: pinta cada alien vivo
	; fila 1 rosada (2), fila 2 celeste (1), atacante blanco (3)
	DIBUJAR_ALIENS PROC NEAR

		; alien 1
		CMP ALIEN1_VIVO,1               ; solo se dibuja si esta vivo
		JNE DIB_A2                      ; muerto (ZF = 0): no se dibuja
		MOV AX,ALIEN1_X
		MOV RECT_X,AX
		MOV AX,ALIEN1_Y
		MOV RECT_Y,AX
		MOV RECT_COLOR,2                ; fila 1 rosada
		CMP ATACANTE_NUM,1              ; es el atacante?
		JNE PINTAR_1                    ; no es el atacante: queda rosado
		MOV RECT_COLOR,3                ; si: se pinta blanco
		PINTAR_1:
		CALL DIBUJAR_UN_ALIEN

		; (aliens 2 al 8: el mismo bloque que el alien 1)
		DIB_A2:
		CMP ALIEN2_VIVO,1
		JNE DIB_A3
		MOV AX,ALIEN2_X
		MOV RECT_X,AX
		MOV AX,ALIEN2_Y
		MOV RECT_Y,AX
		MOV RECT_COLOR,2
		CMP ATACANTE_NUM,2
		JNE PINTAR_2
		MOV RECT_COLOR,3
		PINTAR_2:
		CALL DIBUJAR_UN_ALIEN

		DIB_A3:
		CMP ALIEN3_VIVO,1
		JNE DIB_A4
		MOV AX,ALIEN3_X
		MOV RECT_X,AX
		MOV AX,ALIEN3_Y
		MOV RECT_Y,AX
		MOV RECT_COLOR,2
		CMP ATACANTE_NUM,3
		JNE PINTAR_3
		MOV RECT_COLOR,3
		PINTAR_3:
		CALL DIBUJAR_UN_ALIEN

		DIB_A4:
		CMP ALIEN4_VIVO,1
		JNE DIB_A5
		MOV AX,ALIEN4_X
		MOV RECT_X,AX
		MOV AX,ALIEN4_Y
		MOV RECT_Y,AX
		MOV RECT_COLOR,2
		CMP ATACANTE_NUM,4
		JNE PINTAR_4
		MOV RECT_COLOR,3
		PINTAR_4:
		CALL DIBUJAR_UN_ALIEN

		; fila 2 en color celeste (1)
		DIB_A5:
		CMP ALIEN5_VIVO,1
		JNE DIB_A6
		MOV AX,ALIEN5_X
		MOV RECT_X,AX
		MOV AX,ALIEN5_Y
		MOV RECT_Y,AX
		MOV RECT_COLOR,1
		CMP ATACANTE_NUM,5
		JNE PINTAR_5
		MOV RECT_COLOR,3
		PINTAR_5:
		CALL DIBUJAR_UN_ALIEN

		DIB_A6:
		CMP ALIEN6_VIVO,1
		JNE DIB_A7
		MOV AX,ALIEN6_X
		MOV RECT_X,AX
		MOV AX,ALIEN6_Y
		MOV RECT_Y,AX
		MOV RECT_COLOR,1
		CMP ATACANTE_NUM,6
		JNE PINTAR_6
		MOV RECT_COLOR,3
		PINTAR_6:
		CALL DIBUJAR_UN_ALIEN

		DIB_A7:
		CMP ALIEN7_VIVO,1
		JNE DIB_A8
		MOV AX,ALIEN7_X
		MOV RECT_X,AX
		MOV AX,ALIEN7_Y
		MOV RECT_Y,AX
		MOV RECT_COLOR,1
		CMP ATACANTE_NUM,7
		JNE PINTAR_7
		MOV RECT_COLOR,3
		PINTAR_7:
		CALL DIBUJAR_UN_ALIEN

		DIB_A8:
		CMP ALIEN8_VIVO,1
		JNE FIN_DIBUJAR_ALIENS
		MOV AX,ALIEN8_X
		MOV RECT_X,AX
		MOV AX,ALIEN8_Y
		MOV RECT_Y,AX
		MOV RECT_COLOR,1
		CMP ATACANTE_NUM,8
		JNE PINTAR_8
		MOV RECT_COLOR,3
		PINTAR_8:
		CALL DIBUJAR_UN_ALIEN

		FIN_DIBUJAR_ALIENS:
		RET
	DIBUJAR_ALIENS ENDP

	; DIBUJAR_UN_ALIEN: cuerpo de 10x7 y franja negra de ojos
	DIBUJAR_UN_ALIEN PROC NEAR

		; cuerpo del alien
		MOV RECT_W,10
		MOV RECT_H,7
		CALL PINTAR_RECT                ; cuerpo

		; ojos negros
		ADD RECT_X,2
		ADD RECT_Y,2
		MOV RECT_W,6
		MOV RECT_H,2
		MOV RECT_COLOR,0                ; ojos negros
		CALL PINTAR_RECT

		RET
	DIBUJAR_UN_ALIEN ENDP

	; REINICIAR_ALIENS: vuelve a poner los 8 aliens en su lugar (nueva oleada)
	REINICIAR_ALIENS PROC NEAR

		MOV VEL_ALIENS,3
		MOV ALIENS_QUEDAN,8
		MOV BOMBA_ON,0
		MOV ATACANTE_ON,0
		MOV ATACANTE_NUM,0
		MOV CONTADOR_DIVE,0

		MOV ALIEN1_X,40
		MOV ALIEN1_Y,25
		MOV ALIEN1_VIVO,1

		MOV ALIEN2_X,95
		MOV ALIEN2_Y,25
		MOV ALIEN2_VIVO,1

		MOV ALIEN3_X,150
		MOV ALIEN3_Y,25
		MOV ALIEN3_VIVO,1

		MOV ALIEN4_X,205
		MOV ALIEN4_Y,25
		MOV ALIEN4_VIVO,1

		MOV ALIEN5_X,40
		MOV ALIEN5_Y,45
		MOV ALIEN5_VIVO,1

		MOV ALIEN6_X,95
		MOV ALIEN6_Y,45
		MOV ALIEN6_VIVO,1

		MOV ALIEN7_X,150
		MOV ALIEN7_Y,45
		MOV ALIEN7_VIVO,1

		MOV ALIEN8_X,205
		MOV ALIEN8_Y,45
		MOV ALIEN8_VIVO,1

		RET
	REINICIAR_ALIENS ENDP

	; -----------------------------------------------------
	; DISPAROS DE LOS ALIENS
	; -----------------------------------------------------

	; MOVER_BOMBA: un alien vivo dispara por turnos y la bomba baja
	; FORMULAS:
	;   BOMBA_Y = BOMBA_Y + 4 cada frame; se apaga si BOMBA_Y > 194
	;   choque con la nave: las mismas 4 condiciones de rectangulos (bomba de 2x5)
	MOVER_BOMBA PROC NEAR

		CMP BOMBA_ON,1                  ; ya hay una bomba cayendo?
		JNE ELEGIR_DISPARO              ; si no hay bomba (ZF = 0): elegir quien dispara
		JMP BAJAR_BOMBA                 ; si hay: bajarla

		ELEGIR_DISPARO:
		; elegir el siguiente alien para disparar
		MOV AL,TURNO_BALA               ; AL = alien al que le toca disparar
		INC TURNO_BALA                  ; el turno avanza
		CMP TURNO_BALA,9
		JL DISPARO_CANDIDATO            ; si TURNO_BALA < 9: sigue
		MOV TURNO_BALA,1                ; despues del 8 vuelve al 1

		DISPARO_CANDIDATO:
		CMP AL,1                        ; le toca al alien 1?
		JNE BALA_A2                     ; no (ZF = 0): probar el 2
		CMP ALIEN1_VIVO,1               ; el alien 1 esta vivo?
		JE DISPARA_1                    ; vivo (ZF = 1): disparar
		RET                             ; muerto: no dispara esta vez
		DISPARA_1:
		MOV AX,ALIEN1_X
		ADD AX,4                        ; la bomba sale del centro del alien
		MOV BOMBA_X,AX
		MOV AX,ALIEN1_Y
		ADD AX,10                       ; debajo del alien
		MOV BOMBA_Y,AX
		MOV BOMBA_ON,1                  ; enciende la bomba
		RET

		; (aliens 2 al 8: el mismo bloque que el alien 1)
		BALA_A2:
		CMP AL,2
		JNE BALA_A3
		CMP ALIEN2_VIVO,1
		JE DISPARA_2
		RET
		DISPARA_2:
		MOV AX,ALIEN2_X
		ADD AX,4
		MOV BOMBA_X,AX
		MOV AX,ALIEN2_Y
		ADD AX,10
		MOV BOMBA_Y,AX
		MOV BOMBA_ON,1
		RET

		BALA_A3:
		CMP AL,3
		JNE BALA_A4
		CMP ALIEN3_VIVO,1
		JE DISPARA_3
		RET
		DISPARA_3:
		MOV AX,ALIEN3_X
		ADD AX,4
		MOV BOMBA_X,AX
		MOV AX,ALIEN3_Y
		ADD AX,10
		MOV BOMBA_Y,AX
		MOV BOMBA_ON,1
		RET

		BALA_A4:
		CMP AL,4
		JNE BALA_A5
		CMP ALIEN4_VIVO,1
		JE DISPARA_4
		RET
		DISPARA_4:
		MOV AX,ALIEN4_X
		ADD AX,4
		MOV BOMBA_X,AX
		MOV AX,ALIEN4_Y
		ADD AX,10
		MOV BOMBA_Y,AX
		MOV BOMBA_ON,1
		RET

		BALA_A5:
		CMP AL,5
		JNE BALA_A6
		CMP ALIEN5_VIVO,1
		JE DISPARA_5
		RET
		DISPARA_5:
		MOV AX,ALIEN5_X
		ADD AX,4
		MOV BOMBA_X,AX
		MOV AX,ALIEN5_Y
		ADD AX,10
		MOV BOMBA_Y,AX
		MOV BOMBA_ON,1
		RET

		BALA_A6:
		CMP AL,6
		JNE BALA_A7
		CMP ALIEN6_VIVO,1
		JE DISPARA_6
		RET
		DISPARA_6:
		MOV AX,ALIEN6_X
		ADD AX,4
		MOV BOMBA_X,AX
		MOV AX,ALIEN6_Y
		ADD AX,10
		MOV BOMBA_Y,AX
		MOV BOMBA_ON,1
		RET

		BALA_A7:
		CMP AL,7
		JNE BALA_A8
		CMP ALIEN7_VIVO,1
		JE DISPARA_7
		RET
		DISPARA_7:
		MOV AX,ALIEN7_X
		ADD AX,4
		MOV BOMBA_X,AX
		MOV AX,ALIEN7_Y
		ADD AX,10
		MOV BOMBA_Y,AX
		MOV BOMBA_ON,1
		RET

		BALA_A8:
		CMP ALIEN8_VIVO,1
		JE DISPARA_8
		RET
		DISPARA_8:
		MOV AX,ALIEN8_X
		ADD AX,4
		MOV BOMBA_X,AX
		MOV AX,ALIEN8_Y
		ADD AX,10
		MOV BOMBA_Y,AX
		MOV BOMBA_ON,1
		RET

		BAJAR_BOMBA:
			MOV AX,BOMBA_VEL
			ADD BOMBA_Y,AX              ; BOMBA_Y = BOMBA_Y + 4 (baja)

			CMP BOMBA_Y,194             ; llego al fondo?
			JG APAGAR_BOMBA             ; si BOMBA_Y > 194: apagarla

			; revisar choque con la nave del jugador
			MOV AX,BOMBA_X
			ADD AX,2                    ; AX = borde derecho de la bomba
			CMP AX,NAVE_X
			JLE FIN_MOVER_BOMBA         ; bomba a la izquierda de la nave -> no choca

			MOV AX,NAVE_X
			ADD AX,NAVE_W               ; AX = borde derecho de la nave
			CMP BOMBA_X,AX
			JGE FIN_MOVER_BOMBA         ; bomba a la derecha de la nave -> no choca

			MOV AX,BOMBA_Y
			ADD AX,5                    ; AX = borde de abajo de la bomba
			CMP AX,NAVE_Y
			JLE FIN_MOVER_BOMBA         ; bomba arriba de la nave -> no choca

			MOV AX,NAVE_Y
			ADD AX,NAVE_H               ; AX = borde de abajo de la nave
			CMP BOMBA_Y,AX
			JGE FIN_MOVER_BOMBA         ; bomba abajo de la nave -> no choca

			MOV BOMBA_ON,0              ; si llega aqui hay choque
			MOV GAME_ACTIVE,0           ; GAME_ACTIVE = 0 -> game over
			CALL SONIDO_PERDER
			RET

		APAGAR_BOMBA:
			MOV BOMBA_ON,0

		FIN_MOVER_BOMBA:
		RET
	MOVER_BOMBA ENDP

	; DIBUJAR_BOMBA: pinta la bomba (celeste) si esta encendida
	DIBUJAR_BOMBA PROC NEAR

		CMP BOMBA_ON,0
		JE FIN_DIBUJAR_BOMBA

		MOV AX,BOMBA_X
		MOV RECT_X,AX
		MOV AX,BOMBA_Y
		MOV RECT_Y,AX
		MOV RECT_W,2
		MOV RECT_H,5
		MOV RECT_COLOR,1                ; bomba celeste
		CALL PINTAR_RECT

		FIN_DIBUJAR_BOMBA:
		RET
	DIBUJAR_BOMBA ENDP

	; -----------------------------------------------------
	; PINTAR RECTANGULOS, PUNTAJE Y MENUS
	; -----------------------------------------------------

	; PINTAR_RECT: pinta un rectangulo pixel por pixel
	; usa RECT_X, RECT_Y, RECT_W, RECT_H y RECT_COLOR
	; DOS CICLOS:
	;   columnas: pinta (CX,DX), CX = CX + 1, repite mientras CX - RECT_X < RECT_W
	;   filas:    CX vuelve a RECT_X, DX = DX + 1, repite mientras DX - RECT_Y < RECT_H
	; Total de pixeles = RECT_W x RECT_H  (nave: 16 x 6 = 96)
	PINTAR_RECT PROC NEAR

		MOV CX,RECT_X                   ; CX = columna inicial
		MOV DX,RECT_Y                   ; DX = fila inicial

		CICLO_RECT:
			MOV AH,0Ch                  ; funcion 0Ch: pintar un pixel
			MOV AL,RECT_COLOR           ; AL = color
			MOV BH,00h                  ; pagina 0
			INT 10h                     ; INT 10h = servicios de video: pinta (CX, DX)

			INC CX                      ; siguiente columna
			MOV AX,CX
			SUB AX,RECT_X               ; AX = pixeles pintados en esta fila
			CMP AX,RECT_W               ; ya llego al ancho?
			JL CICLO_RECT               ; si es menor, sigue en la fila

			MOV CX,RECT_X               ; vuelve a la primera columna
			INC DX                      ; baja una fila

			MOV AX,DX
			SUB AX,RECT_Y               ; AX = filas pintadas
			CMP AX,RECT_H               ; ya llego al alto?
			JL CICLO_RECT               ; si es menor, pinta otra fila

		RET
	PINTAR_RECT ENDP

	; DIBUJAR_PUNTAJE: escribe SCORE: 000 arriba a la izquierda
	DIBUJAR_PUNTAJE PROC NEAR

		MOV AH,02h                      ; funcion 02h: mover el cursor
		MOV BH,00h
		MOV DH,00h                      ; fila 0
		MOV DL,01h                      ; columna 1
		INT 10h

		MOV AH,09h                      ; funcion 09h: escribir texto hasta el $
		LEA DX,TEXT_SCORE               ; DX = direccion del texto
		INT 21h

		MOV AH,09h
		LEA DX,TEXT_POINTS
		INT 21h

		RET
	DIBUJAR_PUNTAJE ENDP

	; ACTUALIZAR_TEXTO_PUNTOS: convierte PUNTOS (numero) en texto de 3 cifras
	; FORMULA: cifra = residuo de dividir entre 10;  caracter = cifra + 30h
	; Ejemplo PUNTOS = 27:
	;   27 / 10 -> AL = 2, AH = 7 -> '7' (37h)
	;    2 / 10 -> AL = 0, AH = 2 -> '2' (32h)
	;    AL = 0              -> '0' (30h)      texto = '027'
	ACTUALIZAR_TEXTO_PUNTOS PROC NEAR

		MOV AX,0                        ; AX = 0 (limpia AH)
		MOV AL,PUNTOS                   ; AX = puntos

		MOV BL,10                       ; BL = 10 (divisor)
		DIV BL                          ; divide entre 10: AL = cociente, AH = residuo
		ADD AH,30h                      ; + 30h convierte la cifra en su caracter ASCII
		MOV [TEXT_POINTS+2],AH          ; unidades

		MOV AH,0                        ; AH = 0 para dividir otra vez
		DIV BL
		ADD AH,30h
		MOV [TEXT_POINTS+1],AH          ; decenas

		ADD AL,30h
		MOV [TEXT_POINTS],AL            ; centenas

		RET
	ACTUALIZAR_TEXTO_PUNTOS ENDP

	; REINICIAR_TODO: deja todo como al empezar una partida
	REINICIAR_TODO PROC NEAR

		MOV PUNTOS,0
		CALL ACTUALIZAR_TEXTO_PUNTOS
		MOV NAVE_X,152
		MOV BALA_ON,0
		MOV MUSICA_POS,0
		MOV MUSICA_CONT,1
		CALL REINICIAR_ALIENS

		RET
	REINICIAR_TODO ENDP

	; DRAW_GAME_OVER_MENU: pantalla de game over con el puntaje final
	DRAW_GAME_OVER_MENU PROC NEAR

		CALL CLEAR_SCREEN

		MOV AH,02h                      ; funcion 02h: cursor en fila DH, columna DL
		MOV BH,00h
		MOV DH,06h
		MOV DL,0Fh
		INT 10h
		MOV AH,09h
		LEA DX,TEXT_GAMEOVER            ; GAME OVER
		INT 21h

		MOV AH,02h
		MOV BH,00h
		MOV DH,09h
		MOV DL,0Ch
		INT 10h
		MOV AH,09h
		LEA DX,TEXT_FINAL               ; FINAL SCORE:
		INT 21h
		MOV AH,09h
		LEA DX,TEXT_POINTS              ; el puntaje
		INT 21h

		MOV AH,02h
		MOV BH,00h
		MOV DH,0Ch
		MOV DL,0Dh
		INT 10h
		MOV AH,09h
		LEA DX,TEXT_AGAIN
		INT 21h

		MOV AH,02h
		MOV BH,00h
		MOV DH,0Eh
		MOV DL,0Dh
		INT 10h
		MOV AH,09h
		LEA DX,TEXT_MENU
		INT 21h

		ESPERAR_GAME_OVER:
			MOV AH,00h                  ; funcion 00h: espera una tecla
			INT 16h

			CMP AL,'R'
			JE VOLVER_A_JUGAR           ; si AL = 'R' (ZF = 1): jugar otra vez
			CMP AL,'r'
			JE VOLVER_A_JUGAR
			CMP AL,'E'
			JE IR_AL_MENU               ; si AL = 'E' (ZF = 1): ir al menu
			CMP AL,'e'
			JE IR_AL_MENU
			JMP ESPERAR_GAME_OVER       ; otra tecla: seguir esperando

		VOLVER_A_JUGAR:
			CALL REINICIAR_TODO         ; R: reinicia todo
			MOV GAME_ACTIVE,01h         ; y vuelve a jugar
			RET

		IR_AL_MENU:
			MOV GAME_ACTIVE,00h         ; E: vuelve al menu
			MOV CURRENT_SCENE,00h
			RET

	DRAW_GAME_OVER_MENU ENDP

	; DRAW_MAIN_MENU: pantalla de inicio con el titulo y las opciones
	DRAW_MAIN_MENU PROC NEAR

		CALL CLEAR_SCREEN
		CALL REINICIAR_TODO             ; deja todo listo para una partida nueva
		CALL DIBUJAR_ALIENS             ; aliens y nave de adorno
		CALL DIBUJAR_NAVE

		MOV AH,02h
		MOV BH,00h
		MOV DH,09h
		MOV DL,0Bh
		INT 10h
		MOV AH,09h
		LEA DX,TEXT_TITLE
		INT 21h

		MOV AH,02h
		MOV BH,00h
		MOV DH,0Ch
		MOV DL,0Dh
		INT 10h
		MOV AH,09h
		LEA DX,TEXT_START
		INT 21h

		MOV AH,02h
		MOV BH,00h
		MOV DH,0Eh
		MOV DL,0Dh
		INT 10h
		MOV AH,09h
		LEA DX,TEXT_EXIT
		INT 21h

		MOV AH,02h
		MOV BH,00h
		MOV DH,11h
		MOV DL,09h
		INT 10h
		MOV AH,09h
		LEA DX,TEXT_KEYS
		INT 21h

		ESPERAR_MENU:
			MOV AH,00h                  ; funcion 00h: espera una tecla
			INT 16h

			CMP AL,'S'
			JE INICIAR_JUEGO            ; si AL = 'S' (ZF = 1): empezar
			CMP AL,'s'
			JE INICIAR_JUEGO
			CMP AL,'E'
			JE SALIR_JUEGO              ; si AL = 'E' (ZF = 1): salir
			CMP AL,'e'
			JE SALIR_JUEGO
			JMP ESPERAR_MENU            ; otra tecla: seguir esperando

		INICIAR_JUEGO:
			MOV CURRENT_SCENE,01h       ; CURRENT_SCENE = 1 -> empieza el juego
			MOV GAME_ACTIVE,01h
			CALL SONIDO_INICIO          ; fanfarria de inicio
			RET

		SALIR_JUEGO:
			MOV EXITING_GAME,01h        ; EXITING_GAME = 1 -> salir
			RET

	DRAW_MAIN_MENU ENDP

	; -----------------------------------------------------
	; SONIDO Y PANTALLA
	; -----------------------------------------------------

	; TOCAR_SONIDO: hace sonar el PC Speaker
	; FORMULA: divisor = 1193180 / frecuencia   (1193180 Hz = reloj del timer)
	;   ejemplo: SONIDO_FREQ = 1200 -> 1193180 / 1200 = 994 Hz
	;   divisor grande = sonido grave, divisor chico = sonido agudo
	; SONIDO_TIEMPO = duracion en microsegundos (15000 = 0,015 s)
	TOCAR_SONIDO PROC NEAR

		MOV AL,0B6h                     ; 0B6h: canal 2 del timer, onda cuadrada
		OUT 43h,AL                      ; puerto 43h = control del timer
		MOV AX,SONIDO_FREQ              ; AX = divisor
		OUT 42h,AL                      ; byte bajo del divisor
		MOV AL,AH
		OUT 42h,AL                      ; byte alto del divisor

		IN AL,61h                       ; lee el puerto 61h
		OR AL,03h                       ; prende los bits 0 y 1
		OUT 61h,AL                      ; el parlante suena

		; esperar SONIDO_TIEMPO microsegundos mientras suena (INT 15h, funcion 86h)
		MOV AH,86h                      ; funcion 86h: esperar
		MOV CX,0                        ; CX:DX = microsegundos (CX = parte alta = 0)
		MOV DX,SONIDO_TIEMPO            ; DX = duracion
		INT 15h                         ; INT 15h espera ese tiempo mientras suena

		IN AL,61h
		AND AL,0FCh                     ; apaga los bits 0 y 1
		OUT 61h,AL                      ; silencio

		RET
	TOCAR_SONIDO ENDP

	; SONIDO_DISPARO: pitido agudo y corto (unos 994 Hz)
	SONIDO_DISPARO PROC NEAR

		MOV SONIDO_FREQ,1200
		MOV SONIDO_TIEMPO,15000
		CALL TOCAR_SONIDO

		RET
	SONIDO_DISPARO ENDP

	; SONIDO_INICIO: fanfarria de 4 notas al empezar
	SONIDO_INICIO PROC NEAR

		; fanfarria corta al empezar: do mi sol do agudo
		MOV SONIDO_TIEMPO,60000
		MOV SONIDO_FREQ,2280
		CALL TOCAR_SONIDO
		MOV SONIDO_FREQ,1810
		CALL TOCAR_SONIDO
		MOV SONIDO_FREQ,1522
		CALL TOCAR_SONIDO
		MOV SONIDO_FREQ,1140
		CALL TOCAR_SONIDO

		RET
	SONIDO_INICIO ENDP

	; TOCAR_MUSICA: musica de fondo, cambia de nota cada 2 frames
	TOCAR_MUSICA PROC NEAR

		; la musica NO detiene el juego: en cada frame se descuenta MUSICA_CONT
		; y solo cuando llega a 0 se cambia la nota que suena en el parlante
		DEC MUSICA_CONT                 ; MUSICA_CONT - 1; si llega a 0, ZF = 1
		JZ SIGUIENTE_NOTA               ; ZF = 1 -> toca cambiar de nota
		RET                             ; todavia no: sigue sonando la misma nota

		SIGUIENTE_NOTA:
		MOV AL,FRAMES_NOTA
		MOV MUSICA_CONT,AL              ; reinicia la cuenta de frames

		MOV SI,MUSICA_POS               ; SI = posicion de la nota en la lista
		MOV AX,MUSICA_NOTAS[SI]         ; AX = nota que toca ahora
		ADD MUSICA_POS,2                ; siguiente nota (2 bytes por nota)
		CMP MUSICA_POS,64               ; 32 notas x 2 bytes = 64: se acabo el riff?
		JL REVISAR_NOTA
		MOV MUSICA_POS,0                ; si se acabo, vuelve a empezar

		REVISAR_NOTA:
		CMP AX,0                        ; 0 = silencio
		JE SILENCIO_MUSICA

		; programar el timer con la nota (igual que en TOCAR_SONIDO) y prender el parlante
		MOV BX,AX                       ; guarda la nota en BX
		MOV AL,0B6h
		OUT 43h,AL                      ; canal 2 del timer, onda cuadrada
		MOV AX,BX
		OUT 42h,AL                      ; byte bajo de la nota
		MOV AL,AH
		OUT 42h,AL                      ; byte alto de la nota
		IN AL,61h
		OR AL,03h                       ; prende los bits 0 y 1: el parlante suena
		OUT 61h,AL
		RET

		SILENCIO_MUSICA:
		IN AL,61h
		AND AL,0FCh                     ; apaga los bits 0 y 1: silencio
		OUT 61h,AL
		RET
	TOCAR_MUSICA ENDP

	; SONIDO_PERDER: dos notas graves cuando el jugador pierde
	SONIDO_PERDER PROC NEAR

		MOV SONIDO_FREQ,3000
		MOV SONIDO_TIEMPO,60000
		CALL TOCAR_SONIDO

		MOV SONIDO_FREQ,4800
		MOV SONIDO_TIEMPO,60000
		CALL TOCAR_SONIDO

		RET
	SONIDO_PERDER ENDP

	; CLEAR_SCREEN: pone el modo CGA (borra la pantalla) y la paleta
	CLEAR_SCREEN PROC NEAR

		MOV AH,00h                      ; funcion 00h: cambiar el modo de video
		MOV AL,04h                      ; modo 04h = CGA 320x200, 4 colores
		INT 10h                         ; INT 10h = servicios de video

		MOV AH,0Bh                      ; funcion 0Bh: colores
		MOV BH,00h                      ; 00h = fondo
		MOV BL,10h                      ; fondo negro, colores brillantes
		INT 10h

		MOV AH,0Bh
		MOV BH,01h                      ; 01h = paleta
		MOV BL,01h                      ; paleta 1: celeste, rosado, blanco
		INT 10h

		RET
	CLEAR_SCREEN ENDP

	; CONCLUDE_EXIT_GAME: apaga el sonido, vuelve a modo texto y sale a DOS
	CONCLUDE_EXIT_GAME PROC NEAR

		IN AL,61h
		AND AL,0FCh                     ; apaga el parlante
		OUT 61h,AL

		MOV AH,00h
		MOV AL,02h                      ; modo 02h = texto
		INT 10h

		MOV AH,4Ch                      ; funcion 4Ch: terminar el programa
		INT 21h

	CONCLUDE_EXIT_GAME ENDP

CODE ENDS
END MAIN