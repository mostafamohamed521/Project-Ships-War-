; ============================================================
;  SHIPS WAR - 8086 / TASM
; ============================================================

.MODEL SMALL
.STACK 100h

.DATA

; ----------------- Text & UI -----------------

WelcomeScr1 db 13,10,'      _____________________________________________________________________$'
WelcomeScr2 db 13,10,'     |                                                                     |$'
WelcomeScr3 db 13,10,'     |                   <<  Welcome To Ships War  >>                      |$'
WelcomeScr4 db 13,10,'     |                                                                     |$'
WelcomeScr5 db 13,10,'     |         INSTRUCTIONS:                                               |$'
WelcomeScr6 db 13,10,'     |                                                                     |$'
WelcomeScr7 db 13,10,'     | - Objective: Destroy all enemy ships by guessing their coordinates. |$'
WelcomeScr8 db 13,10,'     | - Input coordinates like: A1 or C5 or G7 (Letter then Digit).       |$'
WelcomeScr9 db 13,10,'     | - Each player places 10 ships on a 7x7 grid (rows A-G, columns 1-7) |$'
WelcomeScr10 db 13,10,'     | - First to reduce opponent''s score to 0 wins.                       |$'
WelcomeScr11 db 13,10,'     |                                                                     |$'
WelcomeScr12 db 13,10,'     |                press {p} to go play:-                               |$'
WelcomeScr13 db 13,10,'     |_____________________________________________________________________|$'

BoardHeader1 db 13,10,'  _________________________________ ________________________________$'
BoardHeader1a db 13,10,' |               You               |            Computer            |$'

BoardHeader2 db 13,10,' |                                 |                                |$'
BoardHeader2a db 13,10,' |     1   2   3   4   5   6   7   |     1   2   3   4   5   6   7  |$'
BoardHeader2b db 13,10,' |                                 |                                |$'

ScoresLabel db 13,10,' |         Your Score   : $'
ScoresMid   db '       |       Computer Score : $'
BoardBottom db 13,10,'$'

EnterShipsMsg db 13,10,'Enter coordinate for your ship (e.g., A1): $'
EnterCoordMsg db 13,10,'Enter Coordinate: $'
InvalidMsg    db 13,10,'Invalid or out-of-range coordinate, try again...$'
DupShipMsg    db 13,10,'You already placed a ship there, choose another coordinate...$'
HitMsg        db 13,10,'You HIT an enemy ship!$'
MissMsg       db 13,10,'You MISSED.$'
CompHitMsg    db 13,10,'Computer HIT your ship!$'
CompMissMsg   db 13,10,'Computer MISSED.$'
PressAnyMsg   db 13,10,'Press any key to continue...$'

; ================= Victory Screen =================

VictoryMsg1  db 13,10,'            _________________________________________________$'
VictoryMsg2  db 13,10,'           |                 Vectoryy...........             |$'
VictoryMsg3  db 13,10,'           |                                                 |$'
VictoryMsg4  db 13,10,'           |                    Scores:- $'
VictoryMsg5  db '0                 |$'
VictoryMsg6  db 13,10,'           |                                                 |$'
VictoryMsg7  db 13,10,'           |                   Last Moves                    |$'
VictoryMsg8  db 13,10,'           |          $'
VictoryMsg9  db 13,10,'           |          $'
VictoryMsg10 db 13,10,'           |                                                 |$'
VictoryMsg11 db 13,10,'           |_________________________________________________|$'

; ================= Game Over Screen ==================

GameOverMsg1  db 13,10,'            _________________________________________________$'
GameOverMsg2  db 13,10,'           |                Game Over.........               |$'
GameOverMsg3  db 13,10,'           |                                                 |$'
GameOverMsg4  db 13,10,'           |                    Scores:- $'
GameOverMsg5  db '0                 |$'
GameOverMsg6  db 13,10,'           |                                                 |$'
GameOverMsg7  db 13,10,'           |                   Last Moves                    |$'
GameOverMsg8  db 13,10,'           |          $'
GameOverMsg9  db 13,10,'           |          $'
GameOverMsg10 db 13,10,'           |                                                 |$'
GameOverMsg11 db 13,10,'           |_________________________________________________|$'

PlayAgainMsg  db 13,10,13,10,'           Play again [Y/N] : $'
EndBorderMsg  db 13,10,'====================================================$'

PlaceShipsTitle1 db 13,10,'=== PLACING YOUR SHIPS ===$'
PlaceShipsTitle2 db 13,10,'Enter coordinates for your 10 ships:$'

NewLine db 13,10,'$'

GridLineStart db '          $'
GridLineEnd   db '$'

; ----------------- Game Data -----------------

rowLabels  db 'A','B','C','D','E','F','G'

userGrid   db 49 dup('F')
compGrid   db 49 dup('F')
compDisp   db 49 dup(' ')
compShots  db 49 dup(0)

userScore  db 10
compScore  db 10

curRow     db ?
curCol     db ?

movRows    db 50 dup(?)
movCols    db 50 dup(?)
movRes     db 50 dup(?)
movCount   db 0

seed       dw 0
rowBase    dw ?

lastUserRow db ' '
lastUserCol db ' '
lastUserRes db ' '
lastCompRow db ' '
lastCompCol db ' '
lastCompRes db ' '

; ----------------- Input Buffer -----------------
inputBuffer db 3 dup(0)
inputLength db 0

.CODE

; ------------------------------------------------
;  Helpers
; ------------------------------------------------

PrintString PROC NEAR
    mov ah,09h
    int 21h
    ret
PrintString ENDP

PrintChar PROC NEAR
    mov dl,al
    mov ah,02h
    int 21h
    ret
PrintChar ENDP

PrintNewLine PROC NEAR
    mov dx,OFFSET NewLine
    call PrintString
    ret
PrintNewLine ENDP

WaitKey PROC NEAR
    mov ah,08h
    int 21h
    ret
WaitKey ENDP

; clear screen & put cursor at top-left
ClearScreen PROC NEAR
    mov ax,0600h
    mov bh,07h
    mov cx,0000h
    mov dx,184Fh
    int 10h

    mov ah,02h
    mov bh,0
    mov dx,0000h
    int 10h
    ret
ClearScreen ENDP

PrintDecByte PROC NEAR
    push ax
    push bx
    push cx
    xor ah,ah
    mov bx,10
    xor cx,cx
pd1:
    xor dx,dx
    div bx
    push dx
    inc cx
    cmp ax,0
    jne pd1
pd2:
    pop dx
    add dl,'0'
    mov al,dl
    call PrintChar
    loop pd2
    pop cx
    pop bx
    pop ax
    ret
PrintDecByte ENDP

; Print colored character
PrintColoredChar PROC NEAR
    ; AL = character, BL = color (4=red, 2=green, 7=white)
    push ax
    push bx
    push cx
    
    mov ah,09h
    mov bh,0
    mov cx,1
    int 10h
    
    ; Move cursor forward
    mov ah,03h
    int 10h
    inc dl
    mov ah,02h
    int 10h
    
    pop cx
    pop bx
    pop ax
    ret
PrintColoredChar ENDP

; ------------------------------------------------
;  Enhanced Input Procedures with Backspace Support
; ------------------------------------------------

; Handle backspace key
HandleBackspace PROC NEAR
    push ax
    push bx
    push cx
    push dx
    
    ; Get current cursor position
    mov ah,03h
    mov bh,0
    int 10h
    
    ; Check if we're at the beginning of input line
    ; We need to prevent deleting the prompt text
    ; Let's assume prompt ends around column 25-30
    cmp dl,30          ; Adjust this value based on your prompt length
    jbe hb_done        ; Don't backspace if at beginning of input area
    
    ; Move cursor back
    dec dl
    mov ah,02h
    int 10h
    
    ; Print space to erase character
    mov al,' '
    call PrintChar
    
    ; Move cursor back again
    dec dl
    mov ah,02h
    int 10h
    
    ; Update input length
    cmp inputLength,0
    je hb_done
    dec inputLength
    
hb_done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret
HandleBackspace ENDP

; Read a character with backspace support
ReadCleanChar PROC NEAR
    push bx
    push cx
    push dx
    
rc_loop:
    mov ah,08h        ; Read character without echo
    int 21h
    
    cmp al,13         ; Enter key
    je rc_done
    cmp al,10         ; Line feed
    je rc_loop
    cmp al,' '        ; Space
    je rc_loop
    
    ; Check for backspace (ASCII 8)
    cmp al,8
    jne rc_echo
    
    ; Handle backspace
    call HandleBackspace
    jmp rc_loop
    
rc_echo:
    ; Echo the character
    mov dl,al
    mov ah,02h
    int 21h
    
rc_done:
    pop dx
    pop cx
    pop bx
    ret
ReadCleanChar ENDP

; Read row character with backspace support
ReadRowChar PROC NEAR
    push bx
    push cx
    push dx
    
rr_loop:
    mov ah,08h        ; Read without echo
    int 21h
    
    cmp al,13
    je rr_loop
    cmp al,10
    je rr_loop
    cmp al,' '
    je rr_loop
    
    ; Check backspace
    cmp al,8
    jne rr_check_valid
    
    ; Handle backspace for row input
    call HandleBackspace
    jmp rr_loop
    
rr_check_valid:
    ; Convert to uppercase if lowercase
    cmp al,'a'
    jb rr_upper_check
    cmp al,'z'
    ja rr_upper_check
    sub al,20h
    
rr_upper_check:
    cmp al,'A'
    jb rr_loop
    cmp al,'G'
    ja rr_loop
    
    ; Valid character - echo it
    mov dl,al
    mov ah,02h
    int 21h
    
    mov curRow,al
    
rr_done:
    pop dx
    pop cx
    pop bx
    ret
ReadRowChar ENDP

; Read column character with backspace support
ReadColChar PROC NEAR
    push bx
    push cx
    push dx
    
rc2_loop:
    mov ah,08h        ; Read without echo
    int 21h
    
    cmp al,13
    je rc2_loop
    cmp al,10
    je rc2_loop
    cmp al,' '
    je rc2_loop
    
    ; Check backspace
    cmp al,8
    jne rc2_check_valid
    
    ; Handle backspace for column input
    call HandleBackspace
    jmp rc2_loop
    
rc2_check_valid:
    cmp al,'1'
    jb rc2_loop
    cmp al,'7'
    ja rc2_loop
    
    ; Valid character - echo it
    mov dl,al
    mov ah,02h
    int 21h
    
    mov curCol,al
    
rc2_done:
    pop dx
    pop cx
    pop bx
    ret
ReadColChar ENDP

; ------------------------------------------------
;  Random
; ------------------------------------------------

InitRandom PROC NEAR
    mov ah,00h
    int 1Ah
    mov seed,dx
    ret
InitRandom ENDP

RandomIndex PROC NEAR
    push ax
    push dx
    push cx
    mov ax,seed
    mov cx,25173
    mul cx
    add ax,13849
    adc dx,0
    mov seed,ax
    xor dx,dx
    mov bx,49
    div bx
    mov bx,dx          ; 0..48
    pop cx
    pop dx
    pop ax
    ret
RandomIndex ENDP

; ------------------------------------------------
;  Setup
; ------------------------------------------------

ResetGame PROC NEAR
    mov cx,49
    mov si,OFFSET userGrid
    mov al,'F'
rg_u:
    mov [si],al
    inc si
    loop rg_u

    mov cx,49
    mov si,OFFSET compGrid
    mov al,'F'
rg_c:
    mov [si],al
    inc si
    loop rg_c

    mov cx,49
    mov si,OFFSET compDisp
    mov al,' '
rg_cd:
    mov [si],al
    inc si
    loop rg_cd

    mov cx,49
    mov si,OFFSET compShots
    mov al,0
rg_cs:
    mov [si],al
    inc si
    loop rg_cs

    mov userScore,10
    mov compScore,10
    mov movCount,0

    mov lastUserRow,' '
    mov lastUserCol,' '
    mov lastUserRes,' '
    mov lastCompRow,' '
    mov lastCompCol,' '
    mov lastCompRes,' '
    
    ; Reset input buffer
    mov inputBuffer[0],0
    mov inputBuffer[1],0
    mov inputBuffer[2],0
    mov inputLength,0
    ret
ResetGame ENDP

ShowWelcome PROC NEAR
    ; Center vertically - moved up
    mov cx,5
sw_top:
    call PrintNewLine
    loop sw_top

    mov dx,OFFSET WelcomeScr1
    call PrintString
    mov dx,OFFSET WelcomeScr2
    call PrintString
    mov dx,OFFSET WelcomeScr3
    call PrintString
    mov dx,OFFSET WelcomeScr4
    call PrintString
    mov dx,OFFSET WelcomeScr5
    call PrintString
    mov dx,OFFSET WelcomeScr6
    call PrintString
    mov dx,OFFSET WelcomeScr7
    call PrintString
    mov dx,OFFSET WelcomeScr8
    call PrintString
    mov dx,OFFSET WelcomeScr9
    call PrintString
    mov dx,OFFSET WelcomeScr10
    call PrintString
    mov dx,OFFSET WelcomeScr11
    call PrintString
    mov dx,OFFSET WelcomeScr12
    call PrintString
    mov dx,OFFSET WelcomeScr13
    call PrintString
    ret
ShowWelcome ENDP

WaitForP PROC NEAR
wf_loop:
    mov ah,08h
    int 21h
    cmp al,'P'
    je wf_done
    cmp al,'p'
    je wf_done
    jmp wf_loop
wf_done:
    ret
WaitForP ENDP

; ------------------------------------------------
;  Input coordinate
; ------------------------------------------------

; BX = index 0..48
ReadCoordinate PROC NEAR
rc_main:
    call ReadRowChar
    call ReadColChar

    mov al,curRow
    sub al,'A'
    mov ah,curCol
    sub ah,'1'

    cmp al,0
    jb rc_err
    cmp al,6
    ja rc_err
    cmp ah,0
    jb rc_err
    cmp ah,6
    ja rc_err

    mov bl,7
    xor ah,ah
    mul bl
    mov bx,ax
    mov al,curCol
    sub al,'1'
    cbw
    add bx,ax
    ret

rc_err:
    mov dx,OFFSET InvalidMsg
    call PrintString
    call PrintNewLine
    jmp rc_main
ReadCoordinate ENDP

; ------------------------------------------------
;  Place ships
; ------------------------------------------------

PlaceUserShips PROC NEAR
    mov dx,OFFSET PlaceShipsTitle1
    call PrintString
    mov dx,OFFSET PlaceShipsTitle2
    call PrintString
    call PrintNewLine
    
    mov cl,10
pu_loop:
    mov dx,OFFSET EnterShipsMsg
    call PrintString

    call ReadCoordinate

    mov si,OFFSET userGrid
    add si,bx
    mov al,[si]
    cmp al,'T'
    je pu_dup

    mov byte PTR [si],'T'
    dec cl
    jnz pu_loop
    jmp pu_done
pu_dup:
    mov dx,OFFSET DupShipMsg
    call PrintString
    jmp pu_loop
pu_done:
    ret
PlaceUserShips ENDP

PlaceCompShips PROC NEAR
    mov cl,10
pc_loop:
    call RandomIndex
    mov si,OFFSET compGrid
    add si,bx
    mov al,[si]
    cmp al,'T'
    je pc_loop
    mov byte PTR [si],'T'
    dec cl
    jnz pc_loop
    ret
PlaceCompShips ENDP

; ------------------------------------------------
;  Log moves (not displayed)
; ------------------------------------------------

LogMove PROC NEAR
    push bx
    mov bl,movCount
    cmp bl,50
    jae lm_end
    mov bh,0
    mov si,bx
    mov dl,curRow
    mov movRows[si],dl
    mov dl,curCol
    mov movCols[si],dl
    mov movRes[si],al
    inc movCount
lm_end:
    pop bx
    ret
LogMove ENDP

; ------------------------------------------------
;  Display Grid in End Screens - PERFECT ALIGNMENT  
; ------------------------------------------------

DisplayGrid PROC NEAR
    ; Display column numbers - PERFECTLY ALIGNED
    mov dx,OFFSET GridLineStart
    call PrintString
    
    ; Add EXACT spaces to align numbers with columns - ??????? ??????
    mov cx,35  ; 13 spaces for perfect alignment
dg_spaces1:
    mov al,' '
    call PrintChar
    loop dg_spaces1
    
    ; ??? ???? ??????? ?? 1 ??? 7 ??????? ??????
    mov al,'1'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    
    mov al,'2'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    
    mov al,'3'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    
    mov al,'4'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    
    mov al,'5'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    
    mov al,'6'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    
    mov al,'7'
    call PrintChar
    
    call PrintNewLine

    ; Display grid rows - Show USER GRID with hits in red, ships in green
    mov si,0
    
dg_row_loop:
    cmp si,7
    jl dg_continue
    jmp dg_done
    
dg_continue:
    ; Row label - PERFECTLY ALIGNED
    mov dx,OFFSET GridLineStart
    call PrintString
    
    ; Add EXACT spaces to align with column numbers - ??????? ??????
    mov cx,13  ; 13 spaces for perfect alignment
dg_spaces2:
    mov al,' '
    call PrintChar
    loop dg_spaces2
    
    ; Row letter
    mov bx,OFFSET rowLabels
    add bx,si
    mov al,[bx]
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    
    ; Grid cells - Show USER'S GRID to see which ships were hit
    mov di,0
    
dg_cell_loop:
    cmp di,7
    jl dg_continue2
    jmp dg_cell_done
    
dg_continue2:
    mov al,'['
    call PrintChar
    
    ; Calculate index
    mov ax,si
    mov bl,7
    mul bl
    mov bx,ax
    add bx,di
    
    ; Get cell value from USER GRID - show what happened to player's ships
    mov al,userGrid[bx]
    
    ; Color coding - Hit ships in RED, intact ships in GREEN
    cmp al,'H'      ; Hit ship - RED
    je dg_hit
    cmp al,'T'      ; Intact ship - GREEN  
    je dg_ship
    
    ; Empty cell - white
    mov al,'F'
    mov bl,7  ; white
    jmp dg_print
    
dg_ship:
    mov bl,2  ; GREEN for intact ships
    jmp dg_print
    
dg_hit:
    mov al,'T'  ; Show as T but in RED color for hit ships
    mov bl,4    ; RED for hit ships
    
dg_print:
    call PrintColoredChar
    mov al,']'
    call PrintChar
    mov al,' '
    call PrintChar
    
    inc di
    jmp dg_cell_loop
    
dg_cell_done:
    call PrintNewLine
    inc si
    jmp dg_row_loop
    
dg_done:
    ret
DisplayGrid ENDP

; ------------------------------------------------
;  Draw board
; ------------------------------------------------

DrawBoard PROC NEAR
    mov dx,OFFSET BoardHeader1
    call PrintString
    mov dx,OFFSET BoardHeader1a
    call PrintString
    mov dx,OFFSET BoardHeader2
    call PrintString
    mov dx,OFFSET BoardHeader2a
    call PrintString
    mov dx,OFFSET BoardHeader2b
    call PrintString

    mov si,0     ; row 0..6
db_row_loop:
    cmp si,7
    jl db_row_body
    jmp db_rows_done

db_row_body:
    mov ax,si
    mov dl,7
    mul dl
    mov rowBase,ax

    call PrintNewLine

    ; left label
    mov al,' '
    call PrintChar
    mov al,'|'
    call PrintChar
    mov al,' '
    call PrintChar
    mov bx,OFFSET rowLabels
    add bx,si
    mov al,[bx]
    call PrintChar
    mov al,' '
    call PrintChar

    ; player cells (user grid)
    mov di,0
db_p_loop:
    cmp di,7
    jge db_p_done
    mov al,' '
    call PrintChar
    mov al,'['
    call PrintChar
    mov ax,rowBase
    mov bx,ax
    add bx,di
    mov al,userGrid[bx]
    
    ; Check for colors
    cmp al,'H'      ; Hit - red
    jne p_check_t
    mov bl,4        ; red color
    call PrintColoredChar
    jmp p_after_print
p_check_t:
    cmp al,'T'      ; Ship - green  
    jne p_default
    mov bl,2        ; green color
    call PrintColoredChar
    jmp p_after_print
p_default:
    call PrintChar  ; default color
p_after_print:
    mov al,']'
    call PrintChar
    inc di
    jmp db_p_loop
db_p_done:

    ; gap between boards
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,'|'
    call PrintChar
    mov al,' '
    call PrintChar

    ; right label
    mov bx,OFFSET rowLabels
    add bx,si
    mov al,[bx]
    call PrintChar
    mov al,' '
    call PrintChar

    ; computer cells (display grid)
    mov di,0
db_c_loop:
    cmp di,7
    jge db_c_done
    mov al,' '
    call PrintChar
    mov al,'['
    call PrintChar
    mov ax,rowBase
    mov bx,ax
    add bx,di
    mov al,compDisp[bx]
    
    ; Check for colors
    cmp al,'T'      ; Hit ship - green
    jne c_check_x
    mov bl,2        ; green color
    call PrintColoredChar
    jmp c_after_print
c_check_x:
    cmp al,'X'      ; Miss - red
    jne c_default
    mov bl,4        ; red color
    call PrintColoredChar
    jmp c_after_print
c_default:
    call PrintChar  ; default color
c_after_print:
    mov al,']'
    call PrintChar
    inc di
    jmp db_c_loop
db_c_done:

    mov al,' '
    call PrintChar
    mov al,'|'
    call PrintChar
    inc si
    jmp db_row_loop

db_rows_done:

    mov dx,OFFSET ScoresLabel
    call PrintString
    mov al,userScore
    call PrintDecByte

    mov dx,OFFSET ScoresMid
    call PrintString
    mov al,compScore
    call PrintDecByte

    ; Last moves display
    call PrintNewLine
    mov al,' '
    call PrintChar
    mov al,'|'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,'Y'
    call PrintChar
    mov al,'o'
    call PrintChar
    mov al,'u'
    call PrintChar
    mov al,'r'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,'G'
    call PrintChar
    mov al,'u'
    call PrintChar
    mov al,'e'
    call PrintChar
    mov al,'s'
    call PrintChar
    mov al,'s'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,':'
    call PrintChar
    mov al,' '
    call PrintChar

    mov al,lastUserRow
    call PrintChar
    mov al,lastUserCol
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,'('
    call PrintChar
    mov al,lastUserRes
    call PrintChar
    mov al,')'
    call PrintChar

    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,'|'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar

    mov al,'C'
    call PrintChar
    mov al,'o'
    call PrintChar
    mov al,'m'
    call PrintChar
    mov al,'p'
    call PrintChar
    mov al,'u'
    call PrintChar
    mov al,'t'
    call PrintChar
    mov al,'e'
    call PrintChar
    mov al,'r'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,'G'
    call PrintChar
    mov al,'u'
    call PrintChar
    mov al,'e'
    call PrintChar
    mov al,'s'
    call PrintChar
    mov al,'s'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,':'
    call PrintChar
    mov al,' '
    call PrintChar

    mov al,lastCompRow
    call PrintChar
    mov al,lastCompCol
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,'('
    call PrintChar
    mov al,lastCompRes
    call PrintChar
    mov al,')'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,'|'
    call PrintChar

    mov dx,OFFSET BoardBottom
    call PrintString

    ret
DrawBoard ENDP

; ------------------------------------------------
;  Turns
; ------------------------------------------------

PlayerTurn PROC NEAR
    mov dx,OFFSET EnterCoordMsg
    call PrintString

    call ReadCoordinate

    mov al,curRow
    mov lastUserRow,al
    mov al,curCol
    mov lastUserCol,al

    mov si,OFFSET compGrid
    add si,bx
    mov al,[si]
    cmp al,'T'
    je pt_hit
    cmp al,'H'
    je pt_again

    ; Miss - show X in red
    mov si,OFFSET compDisp
    add si,bx
    mov byte PTR [si],'X'

    mov dx,OFFSET MissMsg
    call PrintString
    mov al,'X'
    mov lastUserRes,al
    call LogMove
    ret

pt_hit:
    mov byte PTR [si],'H'
    mov si,OFFSET compDisp
    add si,bx
    mov byte PTR [si],'T'  ; Show T for hit ship
    dec compScore
    mov dx,OFFSET HitMsg
    call PrintString
    mov al,'T'
    mov lastUserRes,al
    call LogMove
    ret

pt_again:
    mov dx,OFFSET MissMsg
    call PrintString
    mov al,'X'
    mov lastUserRes,al
    call LogMove
    ret
PlayerTurn ENDP

ComputerTurn PROC NEAR
ct_pick:
    call RandomIndex
    mov si,OFFSET compShots
    add si,bx
    mov al,[si]
    cmp al,0
    jne ct_pick
    mov byte PTR [si],1

    mov si,bx
    mov ax,si
    mov bl,7
    xor ah,ah
    div bl

    mov cl,al
    mov al,'A'
    add al,cl
    mov curRow,al
    mov al,'1'
    add al,ah
    mov curCol,al

    mov al,curRow
    mov lastCompRow,al
    mov al,curCol
    mov lastCompCol,al

    mov di,OFFSET userGrid
    add di,si
    mov al,[di]
    cmp al,'T'
    je ct_hit
    cmp al,'H'
    je ct_again

    mov dx,OFFSET CompMissMsg
    call PrintString
    mov al,'X'
    mov lastCompRes,al
    call LogMove
    ret

ct_hit:
    mov byte PTR [di],'H'
    dec userScore
    mov dx,OFFSET CompHitMsg
    call PrintString
    mov al,'T'
    mov lastCompRes,al
    call LogMove
    ret

ct_again:
    mov dx,OFFSET CompMissMsg
    call PrintString
    mov al,'X'
    mov lastCompRes,al
    call LogMove
    ret
ComputerTurn ENDP

; ------------------------------------------------
;  Updated Victory Screen with Last Moves
; ------------------------------------------------

ShowVictory PROC NEAR
    call ClearScreen
    ; Center the screen
    mov cx,2
sv_top:
    call PrintNewLine
    loop sv_top

    mov dx,OFFSET VictoryMsg1
    call PrintString
    mov dx,OFFSET VictoryMsg2
    call PrintString
    mov dx,OFFSET VictoryMsg3
    call PrintString
    
    ; Display scores
    mov dx,OFFSET VictoryMsg4
    call PrintString
    mov al,userScore
    call PrintDecByte
    mov al,'/'
    call PrintChar
    mov al,compScore
    call PrintDecByte
    mov dx,OFFSET VictoryMsg5+1
    call PrintString
    
    mov dx,OFFSET VictoryMsg6
    call PrintString
    
    ; Display last moves section
    mov dx,OFFSET VictoryMsg7  ; "Last Moves"
    call PrintString
    
    ; Your last move
    mov dx,OFFSET VictoryMsg8
    call PrintString
    mov al,'Y'
    call PrintChar
    mov al,'o'
    call PrintChar
    mov al,'u'
    call PrintChar
    mov al,':'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,lastUserRow
    call PrintChar
    mov al,lastUserCol
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,'('
    call PrintChar
    mov al,lastUserRes
    call PrintChar
    mov al,')'
    call PrintChar
    
    ; Computer's last move  
    mov dx,OFFSET VictoryMsg9
    call PrintString
    mov al,'C'
    call PrintChar
    mov al,'o'
    call PrintChar
    mov al,'m'
    call PrintChar
    mov al,'p'
    call PrintChar
    mov al,':'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,lastCompRow
    call PrintChar
    mov al,lastCompCol
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,'('
    call PrintChar
    mov al,lastCompRes
    call PrintChar
    mov al,')'
    call PrintChar
    
    ; Display the grid
    mov dx,OFFSET VictoryMsg10
    call PrintString
    call DisplayGrid

    mov dx,OFFSET VictoryMsg11
    call PrintString

    mov dx,OFFSET PlayAgainMsg
    call PrintString
    ret
ShowVictory ENDP

; ------------------------------------------------
;  Updated Game Over Screen with Last Moves
; ------------------------------------------------

ShowGameOver PROC NEAR
    call ClearScreen
    ; Center the screen
    mov cx,2
sg_top:
    call PrintNewLine
    loop sg_top

    mov dx,OFFSET GameOverMsg1
    call PrintString
    mov dx,OFFSET GameOverMsg2
    call PrintString
    mov dx,OFFSET GameOverMsg3
    call PrintString
    
    ; Display scores
    mov dx,OFFSET GameOverMsg4
    call PrintString
    mov al,userScore
    call PrintDecByte
    mov al,'/'
    call PrintChar
    mov al,compScore
    call PrintDecByte
    mov dx,OFFSET GameOverMsg5+1
    call PrintString
    
    mov dx,OFFSET GameOverMsg6
    call PrintString
    
    ; Display last moves section
    mov dx,OFFSET GameOverMsg7  ; "Last Moves"
    call PrintString
    
    ; Your last move
    mov dx,OFFSET GameOverMsg8
    call PrintString
    mov al,'Y'
    call PrintChar
    mov al,'o'
    call PrintChar
    mov al,'u'
    call PrintChar
    mov al,':'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,lastUserRow
    call PrintChar
    mov al,lastUserCol
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,'('
    call PrintChar
    mov al,lastUserRes
    call PrintChar
    mov al,')'
    call PrintChar
    
    ; Computer's last move
    mov dx,OFFSET GameOverMsg9
    call PrintString
    mov al,'C'
    call PrintChar
    mov al,'o'
    call PrintChar
    mov al,'m'
    call PrintChar
    mov al,'p'
    call PrintChar
    mov al,':'
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,lastCompRow
    call PrintChar
    mov al,lastCompCol
    call PrintChar
    mov al,' '
    call PrintChar
    mov al,'('
    call PrintChar
    mov al,lastCompRes
    call PrintChar
    mov al,')'
    call PrintChar
    
    ; Display the grid
    mov dx,OFFSET GameOverMsg10
    call PrintString
    call DisplayGrid

    mov dx,OFFSET GameOverMsg11
    call PrintString

    mov dx,OFFSET PlayAgainMsg
    call PrintString
    ret
ShowGameOver ENDP

AskReplay PROC NEAR
ar_loop:
    mov ah,08h
    int 21h
    cmp al,'Y'
    je ar_yes
    cmp al,'y'
    je ar_yes
    cmp al,'N'
    je ar_no
    cmp al,'n'
    je ar_no
    jmp ar_loop
ar_yes:
    mov dx,OFFSET EndBorderMsg
    call PrintString
    mov ax,1
    ret
ar_no:
    mov dx,OFFSET EndBorderMsg
    call PrintString
    mov ax,0
    ret
AskReplay ENDP

; ------------------------------------------------
;  MAIN
; ------------------------------------------------

MAIN PROC
    mov ax,@data
    mov ds,ax

    call InitRandom

GameStart:
    call ResetGame
    
    ; Show welcome screen moved up
    call ClearScreen
    call ShowWelcome
    call WaitForP

    ; Clear screen after pressing P
    call ClearScreen
    call PlaceUserShips
    call PlaceCompShips

GameLoop:
    call ClearScreen
    call DrawBoard

    call PlayerTurn
    mov al,compScore
    cmp al,0
    jne after_player
    call ShowVictory
    call AskReplay
    cmp ax,1
    je GameStart
    jmp ExitProg

after_player:
    call ComputerTurn
    mov dx,OFFSET PressAnyMsg
    call PrintString
    call WaitKey

    mov al,userScore
    cmp al,0
    jne continue_loop
    call ShowGameOver
    call AskReplay
    cmp ax,1
    je GameStart
    jmp ExitProg

continue_loop:
    jmp GameLoop

ExitProg:
    mov ax,4C00h
    int 21h
MAIN ENDP

END MAIN