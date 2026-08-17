org 0x7c00
bits 16

%define ENDL 0x0D, 0x0A


jmp short start 
nop
bdb_oem: db 'MSWIN4.1'
bdb_bytes_per_sector: dw 512
bdb_sectors_per_cluster: db 1
bdb_reserved_sectors: dw 1
bdb_num_fats: db 2
bdb_dir_entries: dw 0E0h
bdb_total_sectors_short: dw 2880
bdb_media_descriptor: db 0F0h
bdb_sectors_per_fat: dw 9
bdb_sectors_per_track: dw 18
bdb_num_heads: dw 2
bdb_hidden_sectors: dd 0
bdb_total_sectors_long: dd 0

ebr_drive_number: db 0
ebr_reserved: db 0
ebr_signature: db 0x29
ebr_volume_id: dd 0
ebr_volume_label: db 'NO NAME    '
ebr_file_system_type: db 'FAT12   '
start:
    jmp main
puts:
    push si
    push ax
    push bx

.loop:
    lodsb
    or al, al
    jz .done
    mov ah, 0x0E
    mov bh, 0
    int 0x10
    jmp .loop
.done:
    pop bx
    pop ax
    pop si
    ret

main:
    mov ax, 0
    mov ds, ax
    mov es, ax

    mov ss, ax
    mov sp, 0x7c00
    push es
    push word .after
    retf
.after:
    mov [ebr_drive_number],dl
    mov ax,1
    mov cl,1
    mov bx,7E00h
    call disk_read

    mov si, msg_hello
    call puts
    cli
    hlt

    

floppy_error:
    mov si,msg_read_fail
    call puts
    jmp wait_key_and_reboot
wait_key_and_reboot:
    mov ah,0
    int 16h ;wait for key press
    jmp 0FFFeh:0
.halt:
    cli
    hlt


;
; Disk Routines
;
; converts an LBA address to CHS address
; Parameters:
; - ax = LBA address
; Returns:
; - cx[0-5] sector number
; - cx[6-15] cylinder
; - dh heads
lba_to_chs:
    push ax
    push dx
    xor dx,dx
    
    div word [bdb_sectors_per_track]
    inc dx
    mov cx,dx
    xor dx,dx
    div word [bdb_num_heads]
    mov dh,dl
    mov ch,al
    shl ah,6
    or cl,ah
    
    pop dx
    pop ax
    ret 

;
; Reads sectors from a disk
; Parameters:
; - ax =LBA address
; - cl = number of sectors to read
; - dl = drive number
; - es:bx = memory address where to store read data
disk_read:
    push ax
    push bx
    push cx
    push dx
    push di
    mov di,3
    push cx
    call lba_to_chs
    pop ax
    
    
    mov ah,02h
    mov dl, [ebr_drive_number]
    
    
    
    

   
.retry:
    pusha
    stc
    int 13h
    jnc .done
    
    popa
    call disk_reset
    dec di
    test di,di
    jnz .retry
.done:
    popa
    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    ret
.fail:
    jmp floppy_error

;
; Resets disk controller
; Parameters:
;   di= drive number
disk_reset:
    pusha
    mov ah,0
    stc
    int 13h
    jc floppy_error
    popa
    ret

msg_hello: db 'hello, world!',ENDL,0
msg_read_fail: db 'failed to read from disk',ENDL,0
times 510-($-$$) db 0
dw 0AA55h

