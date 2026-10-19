; ==============================================================================
; File: computer_shop.asm
; Project: Edwin's Computer Company - Customer Sales & Repair Kiosk
; Module: CT073-3-2 Computer System Low Level Techniques (Level 2, APU)
; Student: Chua Siong Zheng (TP076617)
; Target Architecture: x86 (32-bit Linux ELF)
; Assembler: NASM
; Linker: GNU ld (elf_i386)
;
; Core Assembly Constructs Demonstrated:
;   1. Arithmetic Operations:
;      - ADD: Summing cart subtotal (price * qty), adding repair slot fees (RM 100),
;             restoring stock on cart item removal.
;      - SUB: Inventory deduction upon sale, reducing cart item quantities,
;             deducting removed costs from subtotal, calculating change due (Cash - Total).
;   2. Loops:
;      - Iterative loops for traversing hardware catalog and service slot schedules.
;      - Array processing loops for cart inspection and receipt line items.
;      - Cart restoration loops returning unpurchased items to stock upon customer logout.
;   3. Branching / Jumps:
;      - Conditional jumps: je, jne, jl, jg, jle, jge, ja, jb for menu routing,
;        name validation, stock availability checks, and payment verification.
;      - Unconditional jumps: jmp for control flow loops.
;   4. Linux Kernel Syscalls (int 0x80):
;      - sys_read (3), sys_write (4), sys_exit (1).
; ==============================================================================

section .data
    ; System Headers & Banners
    banner_welcome db 10, \
        "============================================================", 10, \
        "                 EDWIN'S COMPUTER COMPANY                   ", 10, \
        "           CUSTOMER SALES & SERVICE ORDER KIOSK             ", 10, \
        "============================================================", 10, 0

    banner_menu db 10, \
        "============================================================", 10, \
        "              CUSTOMER ORDER & SERVICE MENU                 ", 10, \
        "============================================================", 10, \
        "  [1] Browse & Buy Items", 10, \
        "  [2] Book Service Slot", 10, \
        "  [3] View Current Cart", 10, \
        "  [4] Checkout", 10, \
        "  [0] Logout", 10, \
        "============================================================", 10, \
        "Select Option (0-4): ", 0

    ; Identification & Feedback Prompts
    prompt_cust_name    db 10, ">>> Enter Your Name (or '0' to Exit): ", 0
    hdr_cust_info       db 10, "--- Active Customer Session ---", 10, 0
    lbl_cust_name       db "Customer Name  : ", 0
    msg_err_name        db 10, "[!] Error: Name must contain letters only and cannot be blank.", 10, 0
    msg_invalid_choice  db 10, "[!] Invalid choice! Please select a valid option.", 10, 0
    msg_press_enter     db 10, "Press [Enter] to continue...", 0
    msg_goodbye         db 10, "[*] Thank you for visiting Edwin's Computer Company. Goodbye!", 10, 10, 0
    msg_reset_ok        db 10, "[*] Customer logged out. Ready for the next customer.", 10, 0
    msg_cancelling      db 10, "[*] Order cancelled. Reserved items returned to store inventory.", 10, 0

    ; Hardware Products Catalog (10 Items)
    NUM_ITEMS equ 10
    item_name_0  db "Desktop Computer (Core i5)   ", 0
    item_name_1  db "Laptop (14 inch, Ryzen 5)    ", 0
    item_name_2  db "Gaming Laptop (RTX 3060)     ", 0
    item_name_3  db "Monitor (27 inch, 144Hz)     ", 0
    item_name_4  db "Wireless Keyboard & Mouse    ", 0
    item_name_5  db "Graphics Card (GTX 1650)     ", 0
    item_name_6  db "Solid State Drive (SSD 500GB)", 0
    item_name_7  db "RAM (16GB DDR4)              ", 0
    item_name_8  db "USB Flash Drive (64GB)       ", 0
    item_name_9  db "Gaming Headset               ", 0

    item_names dd item_name_0, item_name_1, item_name_2, item_name_3, item_name_4, \
                  item_name_5, item_name_6, item_name_7, item_name_8, item_name_9

    item_prices dd 2500, 3000, 5500, 800, 250, 700, 350, 300, 50, 350
    item_stocks dd 8, 6, 2, 11, 15, 3, 7, 10, 13, 13

    hdr_catalog db 10, \
        "-------------------------------- HARDWARE CATALOG --------------------------------", 10, \
        "Code  Product Name                   Unit Price (RM)  Stock Available", 10, \
        "----------------------------------------------------------------------------------", 10, 0

    prompt_item_select  db 10, "Enter Item Code (1-10, or 0 to finish): ", 0
    prompt_item_qty     db "Enter Quantity to purchase: ", 0
    msg_stock_err       db 10, "[!] Error: Requested quantity exceeds available stock!", 10, 0
    msg_item_added      db 10, "[+] Item successfully added to cart!", 10, 0

    ; Service & Repair Slots (4 Slots available, RM 100 flat fee)
    NUM_SLOTS   equ 4
    SERVICE_FEE equ 100
    slot_time_0 db "09:00 - 11:00 (Slot 1)", 0
    slot_time_1 db "11:00 - 13:00 (Slot 2)", 0
    slot_time_2 db "14:00 - 16:00 (Slot 3)", 0
    slot_time_3 db "16:00 - 18:00 (Slot 4)", 0

    slot_names dd slot_time_0, slot_time_1, slot_time_2, slot_time_3
    slot_status dd 0, 0, 0, 0     ; 0 = Available, 1 = Booked

    hdr_slots db 10, \
        "----------------------- SERVICE & REPAIR TIMELINES -----------------------", 10, \
        "Slot  Time Schedule            Diagnostic Fee   Status", 10, \
        "--------------------------------------------------------------------------", 10, 0

    str_available db "AVAILABLE", 0
    str_booked    db "BOOKED   ", 0
    prompt_slot_select db 10, "Select Slot to Book (1-4, or 0 to cancel): ", 0
    msg_slot_taken     db 10, "[!] Error: This slot is already booked! Please choose another.", 10, 0
    msg_slot_booked    db 10, "[+] Repair service slot successfully booked!", 10, 0

    ; Cart & Checkout Messages
    hdr_cart_view   db 10, \
        "----------------------------- YOUR CURRENT CART -----------------------------", 10, 0
    cart_empty_msg  db "  (Your cart is currently empty)", 10, 0
    lbl_cart_subtot db "-------------------------------------------------------------", 10, \
                       "Current Grand Subtotal: RM ", 0

    prompt_mod_item  db 10, "Select Item number to remove (or 0 to keep cart): ", 0
    prompt_mod_qty   db "Enter Quantity to remove from cart: ", 0
    msg_mod_success  db 10, "[+] Item quantity removed. Subtotal & stock updated!", 10, 0
    msg_slot_removed db 10, "[+] Service slot booking cancelled. Subtotal updated!", 10, 0
    prompt_cash      db 10, "Enter Cash Tendered by Customer (RM): ", 0
    msg_cash_low     db 10, "[!] Error: Cash tendered is LESS than total amount! Re-enter.", 10, 0

    ; Terminal Receipt Layout
    rcpt_border  db "============================================================", 10, 0
    rcpt_title   db "                 EDWIN'S COMPUTER COMPANY                   ", 10, \
                    "               OFFICIAL TRANSACTION RECEIPT                 ", 10, 0
    rcpt_div     db "------------------------------------------------------------", 10, 0
    rcpt_items_hdr db "[Purchased Hardware & Booked Services]", 10, 0
    rcpt_tot_lbl db "Grand Total Amount : RM ", 0
    rcpt_csh_lbl db "Cash Tendered      : RM ", 0
    rcpt_chg_lbl db "Change Due         : RM ", 0
    rcpt_footer  db "   Thank you for choosing Edwin's Computer Company!         ", 10, 0

    ; Formatting strings
    space_rm      db "  RM ", 0
    space_x       db "  x ", 0
    bracket_l     db " [", 0
    bracket_r     db "] ", 0
    stock_lbl     db " | Stock: ", 0
    dots          db " ... RM ", 0
    newline       db 10, 0

section .bss
    cust_name_buf  resb 64        ; Active customer name
    cart_qty       resd 10        ; Quantity of each hardware item in cart
    cart_slots     resd 4         ; Flag (0 or 1) for booked slots in cart
    cart_total     resd 1         ; Running total bill in RM
    cash_tendered  resd 1         ; Cash tendered in RM
    change_due     resd 1         ; Calculated change in RM
    input_buf      resb 64        ; Raw keyboard input buffer
    num_buf        resb 16        ; Integer-to-ASCII conversion buffer

section .text
    global _start

; ==============================================================================
; Program Entry Point
; ==============================================================================
_start:
    call clear_cart_session

customer_intake_loop:
    mov eax, banner_welcome
    call print_string

.ask_customer_name:
    mov eax, prompt_cust_name
    call print_string

    mov edi, cust_name_buf
    mov ecx, 63
    call read_line

    ; Exit system if customer enters '0'
    cmp byte [cust_name_buf], '0'
    jne .check_name_not_empty
    cmp byte [cust_name_buf + 1], 0
    je system_exit

.check_name_not_empty:
    mov esi, cust_name_buf
    cmp byte [esi], 0
    je .name_is_invalid_error

    ; Validate characters: letters and spaces only
    xor edx, edx                    ; Count of letters
.validate_name_characters_loop:
    mov al, [esi]
    test al, al
    jz .name_validation_complete
    cmp al, ' '
    je .check_next_name_char
    cmp al, 'A'
    jb .check_lowercase_letter
    cmp al, 'Z'
    jbe .valid_letter_found
.check_lowercase_letter:
    cmp al, 'a'
    jb .name_is_invalid_error
    cmp al, 'z'
    ja .name_is_invalid_error
.valid_letter_found:
    inc edx
.check_next_name_char:
    inc esi
    jmp .validate_name_characters_loop

.name_validation_complete:
    test edx, edx                   ; Must contain at least 1 valid letter
    jz .name_is_invalid_error
    jmp cust_order_menu_loop

.name_is_invalid_error:
    mov eax, msg_err_name
    call print_string
    jmp .ask_customer_name

; ==============================================================================
; Customer Main Menu Loop
; ==============================================================================
cust_order_menu_loop:
    mov eax, banner_menu
    call print_string

    mov eax, hdr_cust_info
    call print_string
    mov eax, lbl_cust_name
    call print_string
    mov eax, cust_name_buf
    call print_string
    mov eax, newline
    call print_string

    mov eax, lbl_cart_subtot
    call print_string
    mov eax, [cart_total]
    call print_number
    mov eax, newline
    call print_string

    call read_input
    mov al, [input_buf]

    cmp al, '1'
    je cust_buy_hardware
    cmp al, '2'
    je cust_book_service
    cmp al, '3'
    je cust_view_cart
    cmp al, '4'
    je cust_checkout
    cmp al, '0'
    je cust_logout_reset

    mov eax, msg_invalid_choice
    call print_string
    jmp cust_order_menu_loop

; ==============================================================================
; Feature 1: Browse & Buy Items (Iterative Catalog Loop)
; Demonstrates: LOOP construct, ADD (subtotal/cart), SUB (stock)
; ==============================================================================
cust_buy_hardware:
    mov eax, hdr_catalog
    call print_string

    xor esi, esi                    ; 0-based index
.display_catalog_loop:
    call print_code_tag

    mov eax, [item_names + esi*4]
    call print_string
    mov eax, space_rm
    call print_string
    mov eax, [item_prices + esi*4]
    call print_number
    mov eax, stock_lbl
    call print_string
    mov eax, [item_stocks + esi*4]
    call print_number
    mov eax, newline
    call print_string

    inc esi
    cmp esi, NUM_ITEMS
    jl .display_catalog_loop

    mov eax, prompt_item_select
    call print_string
    call read_number
    test eax, eax
    jz cust_order_menu_loop

    cmp eax, 1
    jl .invalid_hardware_choice
    cmp eax, NUM_ITEMS
    jg .invalid_hardware_choice

    dec eax
    mov esi, eax                    ; Selected item index (0-9)

    mov eax, prompt_item_qty
    call print_string
    call read_number
    test eax, eax
    jle .invalid_hardware_choice

    mov ebx, [item_stocks + esi*4]
    cmp eax, ebx
    jg .requested_quantity_exceeds_stock

    ; --- Fundamental Arithmetic Operations ---
    ; 1. SUB Operation: Deduct purchased quantity from store stock in RAM
    sub [item_stocks + esi*4], eax

    ; 2. ADD Operation: Add purchased quantity to active cart
    add [cart_qty + esi*4], eax

    ; 3. ADD Operation: Multiply (Price * Qty) and ADD to running grand subtotal
    mov ebx, [item_prices + esi*4]
    imul ebx, eax                   ; Line total
    add [cart_total], ebx           ; ADD to cart_total

    mov eax, msg_item_added
    call print_string
    jmp .finish_and_return_from_hardware

.requested_quantity_exceeds_stock:
    mov eax, msg_stock_err
    call print_string
    jmp .finish_and_return_from_hardware

.invalid_hardware_choice:
    mov eax, msg_invalid_choice
    call print_string

.finish_and_return_from_hardware:
    call pause_enter
    jmp cust_order_menu_loop

; ==============================================================================
; Feature 2: Book Service / Repair Time Slot
; Demonstrates: Array traversal loop, ADD (diagnostic fee)
; ==============================================================================
cust_book_service:
    mov eax, hdr_slots
    call print_string

    xor esi, esi
.display_slots_loop:
    mov eax, bracket_l
    call print_string
    mov eax, esi
    inc eax
    call print_number
    mov eax, bracket_r
    call print_string

    mov eax, [slot_names + esi*4]
    call print_string
    mov eax, dots
    call print_string
    mov eax, SERVICE_FEE
    call print_number
    mov eax, bracket_l
    call print_string

    cmp dword [slot_status + esi*4], 0
    jne .slot_status_is_booked
    mov eax, str_available
    call print_string
    jmp .finish_slot_line_display

.slot_status_is_booked:
    mov eax, str_booked
    call print_string

.finish_slot_line_display:
    mov eax, bracket_r
    call print_string
    mov eax, newline
    call print_string

    inc esi
    cmp esi, NUM_SLOTS
    jl .display_slots_loop

    mov eax, prompt_slot_select
    call print_string
    call read_number
    test eax, eax
    jz cust_order_menu_loop

    cmp eax, 1
    jl .invalid_slot_choice
    cmp eax, NUM_SLOTS
    jg .invalid_slot_choice

    dec eax
    mov esi, eax                    ; Slot index (0-3)

    cmp dword [slot_status + esi*4], 1
    je .slot_already_booked_error

    ; Book slot and add fee
    mov dword [slot_status + esi*4], 1
    mov dword [cart_slots + esi*4], 1

    ; ADD Operation: Add fixed diagnostic fee (RM 100) to subtotal
    add dword [cart_total], SERVICE_FEE

    mov eax, msg_slot_booked
    call print_string
    jmp .finish_and_return_from_service

.slot_already_booked_error:
    mov eax, msg_slot_taken
    call print_string
    jmp .finish_and_return_from_service

.invalid_slot_choice:
    mov eax, msg_invalid_choice
    call print_string

.finish_and_return_from_service:
    call pause_enter
    jmp cust_order_menu_loop

; ==============================================================================
; Feature 3: View Current Cart (View & Remove Items)
; Demonstrates: Sequential cart display, SUB (cart/subtotal/slot), ADD (stock restore)
; ==============================================================================
cust_view_cart:
    mov eax, hdr_cart_view
    call print_string

    cmp dword [cart_total], 0
    ja .cart_has_items_to_display

    ; Cart is empty
    mov eax, cart_empty_msg
    call print_string
    call pause_enter
    jmp cust_order_menu_loop

.cart_has_items_to_display:
    call display_cart_items

    mov eax, lbl_cart_subtot
    call print_string
    mov eax, [cart_total]
    call print_number
    mov eax, newline
    call print_string

    ; Prompt customer to remove an item or return with 0
    mov eax, prompt_mod_item
    call print_string
    call read_number
    test eax, eax
    jz cust_order_menu_loop             ; 0 to return to menu with cart intact

    cmp eax, 1
    jl .invalid_cart_item_choice

    mov edx, eax                        ; EDX = Countdown target to find item

    ; --- 1. Search hardware items in cart ---
    xor esi, esi
.find_hardware_cart_loop:
    mov ecx, [cart_qty + esi*4]
    test ecx, ecx
    jz .skip_find_hardware
    dec edx
    jz .found_hardware_cart_item        ; Match found! ESI = hardware item index (0-9)
.skip_find_hardware:
    inc esi
    cmp esi, NUM_ITEMS
    jl .find_hardware_cart_loop

    ; --- 2. Search booked service slots in cart ---
    xor esi, esi
.find_service_slot_loop:
    cmp dword [cart_slots + esi*4], 1
    jne .skip_find_slot
    dec edx
    jz .found_service_slot_item         ; Match found! ESI = service slot index (0-3)
.skip_find_slot:
    inc esi
    cmp esi, NUM_SLOTS
    jl .find_service_slot_loop

    ; Item number was higher than total items in cart
    jmp .invalid_cart_item_choice

.found_hardware_cart_item:
    ; Hardware item found at index ESI
    mov eax, prompt_mod_qty
    call print_string
    call read_number
    test eax, eax
    jle .invalid_cart_item_choice

    cmp eax, [cart_qty + esi*4]
    jg .invalid_cart_item_choice

    ; 1. SUB Operation: Deduct quantity from customer's cart
    sub [cart_qty + esi*4], eax

    ; 2. ADD Operation: Restore stock back into shop inventory RAM
    add [item_stocks + esi*4], eax

    ; 3. SUB Operation: Deduct removed amount (Price * Qty) from grand subtotal
    mov edx, [item_prices + esi*4]
    imul edx, eax
    sub [cart_total], edx

    mov eax, msg_mod_success
    call print_string
    jmp .finish_cart_view

.found_service_slot_item:
    ; Booked service slot found at index ESI
    ; 1. Remove slot from customer's cart
    mov dword [cart_slots + esi*4], 0

    ; 2. Release slot back to AVAILABLE on store schedule
    mov dword [slot_status + esi*4], 0

    ; 3. SUB Operation: Deduct diagnostic fee (RM 100) from grand subtotal
    sub dword [cart_total], SERVICE_FEE

    mov eax, msg_slot_removed
    call print_string
    jmp .finish_cart_view

.invalid_cart_item_choice:
    mov eax, msg_invalid_choice
    call print_string

.finish_cart_view:
    call pause_enter
    jmp cust_order_menu_loop

; ==============================================================================
; Feature 4: Checkout & Cash Payment (On-Screen Terminal Receipt)
; Demonstrates: Payment validation, SUB (change = cash - total), receipt print
; ==============================================================================
cust_checkout:
    cmp dword [cart_total], 0
    ja .proceed_with_checkout
    mov eax, hdr_cart_view
    call print_string
    mov eax, cart_empty_msg
    call print_string
    call pause_enter
    jmp cust_order_menu_loop

.proceed_with_checkout:
    mov eax, rcpt_border
    call print_string
    mov eax, rcpt_title
    call print_string
    mov eax, rcpt_div
    call print_string
    mov eax, lbl_cust_name
    call print_string
    mov eax, cust_name_buf
    call print_string
    mov eax, newline
    call print_string
    mov eax, rcpt_tot_lbl
    call print_string
    mov eax, [cart_total]
    call print_number
    mov eax, newline
    call print_string

.cash_payment_input_loop:
    mov eax, prompt_cash
    call print_string
    call read_number
    mov [cash_tendered], eax

    mov ebx, [cart_total]
    cmp eax, ebx
    jge .cash_payment_accepted

    mov eax, msg_cash_low
    call print_string
    jmp .cash_payment_input_loop

.cash_payment_accepted:
    ; SUB Operation: Calculate Change Due = Cash Tendered - Total Bill
    sub eax, ebx
    mov [change_due], eax

    ; Print Complete Receipt directly to Terminal
    call print_onscreen_receipt

    ; Clear active cart session for next customer (Option B: stock remains deducted)
    call clear_cart_session

    call pause_enter
    jmp customer_intake_loop

; ==============================================================================
; Feature 0: Customer Logout & Order Cancellation
; Demonstrates: ADD (restore reserved cart items to stock if unpurchased)
; ==============================================================================
cust_logout_reset:
    cmp dword [cart_total], 0
    je .no_cart_items_to_restore

    ; Restore any unpurchased hardware stock held in cart
    xor esi, esi
.restore_cart_stock_loop:
    mov eax, [cart_qty + esi*4]
    test eax, eax
    jz .skip_empty_cart_item
    add [item_stocks + esi*4], eax          ; ADD Operation: return to stock
.skip_empty_cart_item:
    inc esi
    cmp esi, NUM_ITEMS
    jl .restore_cart_stock_loop

    ; Release any booked repair slots
    xor esi, esi
.release_booked_slots_loop:
    cmp dword [cart_slots + esi*4], 1
    jne .skip_unbooked_slot
    mov dword [slot_status + esi*4], 0      ; Mark slot Available
.skip_unbooked_slot:
    inc esi
    cmp esi, NUM_SLOTS
    jl .release_booked_slots_loop

    mov eax, msg_cancelling
    call print_string
    jmp .complete_customer_logout

.no_cart_items_to_restore:
    mov eax, msg_reset_ok
    call print_string

.complete_customer_logout:
    call clear_cart_session
    call pause_enter
    jmp customer_intake_loop

; ==============================================================================
; System Shutdown / Exit
; ==============================================================================
system_exit:
    mov eax, msg_goodbye
    call print_string
    mov eax, 1                      ; sys_exit
    xor ebx, ebx
    int 0x80

; ==============================================================================
; Helper Subroutines: Display Cart Items & Receipt
; ==============================================================================

; --- Print active hardware items & booked repair slots (Sequential Line Numbering 1, 2, 3...) ---
display_cart_items:
    pushad
    mov edi, 1                          ; EDI = Sequential Cart Line Number (1, 2, 3...)

    ; 1. Display Hardware Items in Cart
    xor esi, esi
.display_hardware_cart_loop:
    mov ecx, [cart_qty + esi*4]
    test ecx, ecx
    jz .skip_empty_hardware_cart_slot

    ; Print sequential tag " [1] ", " [2] ", etc.
    mov eax, bracket_l
    call print_string
    mov eax, edi
    call print_number
    mov eax, bracket_r
    call print_string
    inc edi

    mov eax, [item_names + esi*4]
    call print_string
    mov eax, space_x
    call print_string
    mov eax, [cart_qty + esi*4]
    call print_number
    mov eax, dots
    call print_string
    mov eax, [item_prices + esi*4]
    imul eax, [cart_qty + esi*4]
    call print_number
    mov eax, newline
    call print_string

.skip_empty_hardware_cart_slot:
    inc esi
    cmp esi, NUM_ITEMS
    jl .display_hardware_cart_loop

    ; 2. Display Booked Repair Slots in Cart
    xor esi, esi
.display_booked_slots_loop:
    cmp dword [cart_slots + esi*4], 1
    jne .skip_unbooked_slot_display

    ; Print sequential tag " [X] "
    mov eax, bracket_l
    call print_string
    mov eax, edi
    call print_number
    mov eax, bracket_r
    call print_string
    inc edi

    mov eax, [slot_names + esi*4]
    call print_string
    mov eax, dots
    call print_string
    mov eax, SERVICE_FEE
    call print_number
    mov eax, newline
    call print_string

.skip_unbooked_slot_display:
    inc esi
    cmp esi, NUM_SLOTS
    jl .display_booked_slots_loop
    popad
    ret

; --- Print Formatted Receipt to Console ---
print_onscreen_receipt:
    pushad
    mov eax, rcpt_border
    call print_string
    mov eax, rcpt_title
    call print_string
    mov eax, rcpt_div
    call print_string

    mov eax, lbl_cust_name
    call print_string
    mov eax, cust_name_buf
    call print_string
    mov eax, newline
    call print_string
    mov eax, rcpt_div
    call print_string

    mov eax, rcpt_items_hdr
    call print_string
    call display_cart_items

    mov eax, rcpt_div
    call print_string
    mov eax, rcpt_tot_lbl
    call print_string
    mov eax, [cart_total]
    call print_number
    mov eax, newline
    call print_string

    mov eax, rcpt_csh_lbl
    call print_string
    mov eax, [cash_tendered]
    call print_number
    mov eax, newline
    call print_string

    mov eax, rcpt_chg_lbl
    call print_string
    mov eax, [change_due]
    call print_number
    mov eax, newline
    call print_string

    mov eax, rcpt_border
    call print_string
    mov eax, rcpt_footer
    call print_string
    mov eax, rcpt_border
    call print_string
    popad
    ret

; --- Print Code Tag [1] to [10] for index in ESI ---
print_code_tag:
    push eax
    mov eax, bracket_l              ; " ["
    call print_string
    mov eax, esi
    inc eax
    call print_number
    mov eax, bracket_r              ; "] "
    call print_string
    pop eax
    ret

; --- Clear Only Active Cart Session (Inventory stock and slots remain unchanged) ---
clear_cart_session:
    pushad
    xor esi, esi
.clear_cart_items_loop:
    mov dword [cart_qty + esi*4], 0
    inc esi
    cmp esi, NUM_ITEMS
    jl .clear_cart_items_loop

    xor esi, esi
.clear_cart_slots_loop:
    mov dword [cart_slots + esi*4], 0
    inc esi
    cmp esi, NUM_SLOTS
    jl .clear_cart_slots_loop

    mov dword [cart_total], 0
    mov dword [cash_tendered], 0
    mov dword [change_due], 0
    mov byte [cust_name_buf], 0
    popad
    ret

; ==============================================================================
; Utility Subroutines (I/O & String Conversions)
; ==============================================================================

; --- Print Null-Terminated String in EAX to stdout ---
print_string:
    pushad
    mov ecx, eax
    xor edx, edx
.measure_string_length:
    cmp byte [ecx + edx], 0
    je .perform_write_syscall
    inc edx
    jmp .measure_string_length
.perform_write_syscall:
    test edx, edx
    jz .finish_string_print
    mov eax, 4                      ; sys_write
    mov ebx, 1                      ; stdout
    int 0x80
.finish_string_print:
    popad
    ret

; --- Print 32-bit Integer in EAX to stdout ---
print_number:
    pushad
    mov ecx, num_buf + 15
    mov byte [ecx], 0
    mov ebx, 10

    test eax, eax
    jnz .convert_integer_to_digits

    dec ecx
    mov byte [ecx], '0'
    jmp .write_digits_to_stdout

.convert_integer_to_digits:
    dec ecx
    xor edx, edx
    div ebx
    add dl, '0'
    mov [ecx], dl
    test eax, eax
    jnz .convert_integer_to_digits

.write_digits_to_stdout:
    mov eax, num_buf + 15
    sub eax, ecx
    mov edx, eax
    mov eax, 4                      ; sys_write
    mov ebx, 1                      ; stdout
    int 0x80
    popad
    ret

; --- Read Line (sys_read 1 byte at a time until newline) ---
; EDI = destination buffer, ECX = max capacity
read_line:
    push ebx
    push ecx
    push edx
    push esi
    mov esi, edi
    dec ecx
    xor edx, edx

.read_characters_loop:
    cmp edx, ecx
    jge .null_terminate_and_return

    push ecx
    push edx
    mov eax, 3                      ; sys_read
    mov ebx, 0                      ; stdin
    lea ecx, [esi + edx]
    mov edx, 1
    int 0x80
    pop edx
    pop ecx

    test eax, eax
    jle .handle_stdin_eof

    mov al, [esi + edx]
    cmp al, 13                      ; carriage return (CR)
    je .read_characters_loop        ; Skip CR without advancing EDX
    cmp al, 10                      ; newline (LF)
    je .null_terminate_and_return
    inc edx
    jmp .read_characters_loop

.handle_stdin_eof:
    test edx, edx
    jnz .null_terminate_and_return
    mov eax, 1                      ; sys_exit on pipe EOF
    xor ebx, ebx
    int 0x80

.null_terminate_and_return:
    mov byte [esi + edx], 0
    pop esi
    pop edx
    pop ecx
    pop ebx
    ret

; --- Read Line into input_buf ---
read_input:
    push edi
    push ecx
    mov edi, input_buf
    mov ecx, 63
    call read_line
    pop ecx
    pop edi
    ret

; --- Read Positive Integer from Stdin into EAX ---
read_number:
    push ebx
    push ecx
    push edx
    push esi
    call read_input
    xor eax, eax
    mov esi, input_buf

.parse_digits_loop:
    movzx edx, byte [esi]
    cmp dl, 0
    je .finish_number_parsing
    cmp dl, '0'
    jb .skip_non_digit_character
    cmp dl, '9'
    ja .skip_non_digit_character

    sub dl, '0'
    imul eax, 10
    add eax, edx

.skip_non_digit_character:
    inc esi
    jmp .parse_digits_loop

.finish_number_parsing:
    pop esi
    pop edx
    pop ecx
    pop ebx
    ret

; --- Pause and wait for Enter ---
pause_enter:
    push eax
    mov eax, msg_press_enter
    call print_string
    call read_input
    pop eax
    ret
