
.386
.model flat, stdcall
.stack 8192

includelib kernel32.lib
includelib user32.lib
includelib gdi32.lib

; Windows functions
ExitProcess PROTO, uExitCode:DWORD

GetModuleHandleA PROTO :DWORD
RegisterClassExA PROTO :DWORD
CreateWindowExA PROTO :DWORD,:DWORD,:DWORD,:DWORD,:SDWORD,:SDWORD,:SDWORD,:SDWORD,:DWORD,:DWORD,:DWORD,:DWORD
AdjustWindowRectEx PROTO :DWORD,:DWORD,:DWORD,:DWORD

ShowWindow PROTO :DWORD,:DWORD
UpdateWindow PROTO :DWORD
GetMessageA PROTO :DWORD,:DWORD,:DWORD,:DWORD
TranslateMessage PROTO :DWORD
DispatchMessageA PROTO :DWORD

DefWindowProcA PROTO :DWORD,:DWORD,:DWORD,:DWORD
PostQuitMessage PROTO :DWORD

LoadCursorA PROTO :DWORD,:DWORD
GetAsyncKeyState PROTO :SDWORD

SetTimer PROTO :DWORD,:DWORD,:DWORD,:DWORD
KillTimer PROTO :DWORD,:DWORD

InvalidateRect PROTO :DWORD,:DWORD,:DWORD

BeginPaint PROTO :DWORD,:DWORD
EndPaint PROTO :DWORD,:DWORD

CreateSolidBrush PROTO :DWORD
FillRect PROTO :DWORD,:DWORD,:DWORD
DeleteObject PROTO :DWORD

TextOutA PROTO :DWORD,:SDWORD,:SDWORD,:DWORD,:DWORD

WindowProc PROTO :DWORD,:DWORD,:DWORD,:DWORD


; Window class structure
MY_WNDCLASSEX STRUCT
    cbSize DWORD ?
    style DWORD ?
    lpfnWndProc DWORD ?
    cbClsExtra DWORD ?
    cbWndExtra DWORD ?
    hInstance DWORD ?
    hIcon DWORD ?
    hCursor DWORD ?
    hbrBackground DWORD ?
    lpszMenuName DWORD ?
    lpszClassName DWORD ?
    hIconSm DWORD ?
MY_WNDCLASSEX ENDS


; Windows message structure
MY_MSG STRUCT
    hwnd DWORD ?
    message DWORD ?
    wParam DWORD ?
    lParam DWORD ?
    time DWORD ?
    ptX DWORD ?
    ptY DWORD ?
MY_MSG ENDS


; Rectangle structure
MY_RECT STRUCT
    left DWORD ?
    top DWORD ?
    right DWORD ?
    bottom DWORD ?
MY_RECT ENDS


; Paint structure
MY_PAINTSTRUCT STRUCT
    hdc DWORD ?
    fErase DWORD ?
    rcLeft DWORD ?
    rcTop DWORD ?
    rcRight DWORD ?
    rcBottom DWORD ?
    fRestore DWORD ?
    fIncUpdate DWORD ?
    rgbReserved BYTE 32 DUP(?)
MY_PAINTSTRUCT ENDS


.data

    ; Window information
    windowClass BYTE "AssemblyGame", 0
    windowTitle BYTE "WASD Assembly Game", 0

    instructions BYTE "Move the green square using WASD", 0

    ; Window dimensions
    screenWidth DWORD 1280
    screenHeight DWORD 720

    windowWidth DWORD 0
    windowHeight DWORD 0

    ; Square information
    squareX DWORD 100
    squareY DWORD 100

    squareSize DWORD 50
    moveSpeed DWORD 6

    ; Windows variables
    hInstance DWORD 0
    hWindow DWORD 0

    wc MY_WNDCLASSEX <>
    msg MY_MSG <>
    windowRect MY_RECT <>
    ps MY_PAINTSTRUCT <>

    sandBrush DWORD 0

.code


; MAIN PROGRAM

main PROC

    ; Get the current program instance
    INVOKE GetModuleHandleA, 0
    MOV hInstance, EAX


    ; Set up the window class

    MOV wc.cbSize, SIZEOF MY_WNDCLASSEX
    MOV wc.style, 3
    MOV wc.lpfnWndProc, OFFSET WindowProc
    MOV wc.cbClsExtra, 0
    MOV wc.cbWndExtra, 0

    MOV EAX, hInstance
    MOV wc.hInstance, EAX

    MOV wc.hIcon, 0

    ; Load the normal Windows cursor
    INVOKE LoadCursorA, 0, 32512
    MOV wc.hCursor, EAX

    ; Sand coloured background
    INVOKE CreateSolidBrush, 00C2D9F2h
    MOV sandBrush, EAX
    MOV wc.hbrBackground, EAX

    MOV wc.lpszMenuName, 0
    MOV wc.lpszClassName, OFFSET windowClass
    MOV wc.hIconSm, 0


    ; Register the window
    INVOKE RegisterClassExA, ADDR wc


    ; Work out the window size
    ; This makes the INSIDE exactly 1280 x 720

    MOV windowRect.left, 0
    MOV windowRect.top, 0
    MOV EAX, screenWidth
    MOV windowRect.right, EAX
    MOV EAX, screenHeight
    MOV windowRect.bottom, EAX

    INVOKE AdjustWindowRectEx, ADDR windowRect, 00CF0000h, 0, 0

    MOV EAX, windowRect.right
    SUB EAX, windowRect.left
    MOV windowWidth, EAX

    MOV EAX, windowRect.bottom
    SUB EAX, windowRect.top
    MOV windowHeight, EAX


    ; Create the actual window

    INVOKE CreateWindowExA, 0, ADDR windowClass, ADDR windowTitle, 00CF0000h, 100, 100, windowWidth, windowHeight, 0, 0, hInstance, 0

    MOV hWindow, EAX


    ; Show the window

    INVOKE ShowWindow, hWindow, 5
    INVOKE UpdateWindow, hWindow


    ; Start the game timer
    ; 16 milliseconds is roughly 60 updates per second

    INVOKE SetTimer, hWindow, 1, 16, 0


    ; Main Windows message loop

messageLoop:

    INVOKE GetMessageA, ADDR msg, 0, 0, 0

    CMP EAX, 0
    JLE appExit

    INVOKE TranslateMessage, ADDR msg
    INVOKE DispatchMessageA, ADDR msg

    JMP messageLoop


appExit:

    INVOKE ExitProcess, 0

main ENDP



; WINDOW PROCEDURE
; Handles keyboard input, drawing and closing the window.

WindowProc PROC hWnd:DWORD, uMsg:DWORD, wParam:DWORD, lParam:DWORD

    LOCAL paintDC:DWORD
    LOCAL rect:MY_RECT
    LOCAL brush:DWORD


    ; WM_TIMER
    ; Update the player movement

    CMP uMsg, 0113h
    JE updateGame


    ; WM_PAINT
    ; Draw the game

    CMP uMsg, 000Fh
    JE paintWindow


    ; WM_DESTROY
    ; Window is closing

    CMP uMsg, 0002h
    JE closeWindow


    ; Let Windows handle other messages

    INVOKE DefWindowProcA, hWnd, uMsg, wParam, lParam
    RET


; PLAYER MOVEMENT

updateGame:

    ; W - Move up

    INVOKE GetAsyncKeyState, 87

    TEST AX, 8000h
    JZ checkA

    ; Don't allow the square to go above 0
    CMP squareY, 0
    JE checkA

    ; Move upwards
    MOV EAX, moveSpeed
    CMP squareY, EAX
    JLE moveTop

    SUB squareY, EAX
    JMP checkA

moveTop:

    MOV squareY, 0


checkA:

    ; A - Move left

    INVOKE GetAsyncKeyState, 65

    TEST AX, 8000h
    JZ checkS

    MOV EAX, moveSpeed
    CMP squareX, EAX
    JLE moveLeft

    SUB squareX, EAX
    JMP checkS

moveLeft:

    MOV squareX, 0


checkS:

    ; S - Move down

    INVOKE GetAsyncKeyState, 83

    TEST AX, 8000h
    JZ checkD

    MOV EAX, squareY
    ADD EAX, squareSize
    ADD EAX, moveSpeed

    CMP EAX, screenHeight
    JGE moveBottom

    MOV EAX, moveSpeed
    ADD squareY, EAX
    JMP checkD

moveBottom:

    MOV EAX, screenHeight
    SUB EAX, squareSize
    MOV squareY, EAX


checkD:

    ; D - Move right

    INVOKE GetAsyncKeyState, 68

    TEST AX, 8000h
    JZ finishMovement

    MOV EAX, squareX
    ADD EAX, squareSize
    ADD EAX, moveSpeed

    CMP EAX, screenWidth
    JGE moveRight

    MOV EAX, moveSpeed
    ADD squareX, EAX
    JMP finishMovement

moveRight:

    MOV EAX, screenWidth
    SUB EAX, squareSize
    MOV squareX, EAX


finishMovement:

    ; Redraw the window after movement

    INVOKE InvalidateRect, hWnd, 0, 1

    XOR EAX, EAX
    RET



; DRAW THE GAME

paintWindow:

    ; Start drawing

    INVOKE BeginPaint, hWnd, ADDR ps
    MOV paintDC, EAX


    ; Draw the instructions

    INVOKE TextOutA, paintDC, 20, 20, ADDR instructions, SIZEOF instructions - 1


    ; Work out the square's position

    MOV EAX, squareX
    MOV rect.left, EAX

    MOV EAX, squareY
    MOV rect.top, EAX

    MOV EAX, squareX
    ADD EAX, squareSize
    MOV rect.right, EAX

    MOV EAX, squareY
    ADD EAX, squareSize
    MOV rect.bottom, EAX


    ; Create a green brush
    ; COLORREF green = 0000FF00h

    INVOKE CreateSolidBrush, 0000FF00h
    MOV brush, EAX


    ; Draw the green square

    INVOKE FillRect, paintDC, ADDR rect, brush


    ; Clean up the brush

    INVOKE DeleteObject, brush


    ; Finish drawing

    INVOKE EndPaint, hWnd, ADDR ps

    XOR EAX, EAX
    RET



; CLOSE THE GAME

closeWindow:

    INVOKE KillTimer, hWnd, 1

    INVOKE PostQuitMessage, 0

    XOR EAX, EAX
    RET

WindowProc ENDP


END main
