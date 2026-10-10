; ==============================================================================
; File: test1.asm
; Project: Edwin's Computer Company - Computer Sales & Repair System
; Module: CT073-3-2 Computer System Low Level Techniques (Level 2, APU)
; Student: Chua Siong Zheng (TP076617)
; Target Architecture: x86 (32-bit Linux ELF)
; Assembler: NASM
; Linker: GNU ld (elf_i386)
;
; Core Assembly Constructs Demonstrated:
;   1. Arithmetic Operations:
;      - ADD: Summing cart subtotal (price * qty), adding repair slot fees (RM 100),
;             restoring stock on cart item removal, staff inventory restocking.
;      - SUB: Inventory deduction upon sale, reducing cart item quantities,
;             deducting removed costs from subtotal, staff damaged stock write-off,
;             change calculation at checkout (Change = Cash Tendered - Total Bill).
;   2. Loops:
;      - Iterating through 10 hardware items to print catalog and stock tables.
;      - Iterating through 4 service/repair slots to display availability.
;      - Traversing cart arrays to print cart summary and write official receipt.
;      - Resetting memory arrays and digit conversion loops.
;   3. Jumps:
;      - Conditional Branching: je, jne, jl, jg, jle, jge, ja, jb for menu choices,
;        PIN verification, stock checks, cash validation, and slot availability.
;      - Unconditional Branching: jmp for menu control loops.
;   4. Linux Kernel Syscalls (int 0x80):
;      - sys_read (3), sys_write (4), sys_close (6), sys_creat (8), sys_exit (1).
;      - Official transaction receipt generated and saved directly to 'receipt.txt'.
; ==============================================================================

section .data
    ; --------------------------------------------------------------------------
    ; System Headers & Banners
    ; --------------------------------------------------------------------------
    banner_main db 10, \
        "============================================================", 10, \
        "                 EDWIN'S COMPUTER COMPANY                   ", 10, \
        "               COMPUTER SALES & REPAIR SYSTEM               ", 10, \
        "============================================================", 10, \
        "  [1] New Customer Order (Counter Sales & Service Booking)", 10, \
        "  [2] Staff Back-Office Portal (Stock Adjustment & Slots)", 10, \
        "  [0] Exit / Shutdown System", 10, \
        "============================================================", 10, \
        "Enter selection (0-2): ", 0

    banner_cust db 10, \
        "============================================================", 10, \
        "              CUSTOMER SALES & SERVICE COUNTER              ", 10, \
        "============================================================", 10, \
        "  [1] Browse & Add Hardware Items", 10, \
        "  [2] Book Service / Repair Time Slot (RM 100)", 10, \
        "  [3] View Current Cart & Subtotal", 10, \
        "  [4] Modify / Remove Item from Cart (ADD / SUB)", 10, \
        "  [5] Checkout & Cash Payment (Print & Save Receipt)", 10, \
        "  [0] Cancel Transaction & Return to Main Menu", 10, \
        "============================================================", 10, \
        "Select Option (0-5): ", 0

    banner_staff db 10, \
        "============================================================", 10, \
        "       STAFF BACK-OFFICE PORTAL - EDWIN'S COMPUTER CO       ", 10, \
        "============================================================", 10, \
        "  [1] View Real-Time Inventory Stock Levels", 10, \
        "  [2] Restock Inventory (Shipment Delivery - ADD)", 10, \
        "  [3] Write-Off Defective/Damaged Stock (SUB)", 10, \
        "  [4] Service & Repair Slot Management (Re-open Slots)", 10, \
        "  [0] Return to Main Menu", 10, \
        "============================================================", 10, \
        "Select Option (0-4): ", 0

    ; Common Prompts and Messages
    prompt_pin          db "Enter 4-Digit Staff PIN: ", 0
    msg_pin_denied      db 10, "[!] Access Denied: Incorrect PIN code!", 10, 0
    msg_pin_granted     db 10, "[+] Access Granted. Welcome Staff Member.", 10, 0
    msg_invalid_choice  db 10, "[!] Invalid choice! Please enter a valid option.", 10, 0
    msg_press_enter     db 10, "Press [Enter] to continue...", 0
    msg_goodbye         db 10, "[*] Edwin's Computer Company system shutting down. Have a productive day!", 10, 10, 0


    ; Customer Identification Prompts
    prompt_cust_name    db 10, ">>> Enter Customer Name: ", 0
    prompt_cust_phone   db ">>> Enter Contact Number (11 digits): ", 0
    hdr_cust_info       db 10, "--- Active Customer Session ---", 10, 0
    lbl_cust_name       db "Customer Name  : ", 0
    lbl_cust_phone      db "Contact Number : ", 0
    msg_err_name        db 10, "[!] Please enter a valid name (letters only).", 10, 0
    msg_err_phone       db 10, "[!] Please enter a valid 11-digit phone number.", 10, 0


    ; --------------------------------------------------------------------------
    ; Hardware Products Catalog 
    ; --------------------------------------------------------------------------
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

    ; --------------------------------------------------------------------------
    ; Service & Repair Slots (4 Slots adapted from service_repair_timelines.txt)
    ; --------------------------------------------------------------------------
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

    ; --------------------------------------------------------------------------
    ; Cart & Checkout Messages
    ; --------------------------------------------------------------------------
    hdr_cart_view   db 10, \
        "----------------------------- YOUR CURRENT CART -----------------------------", 10, 0
    cart_empty_msg  db "  (Your cart is currently empty)", 10, 0
    lbl_cart_subtot db "-------------------------------------------------------------", 10, \
                       "Current Grand Subtotal: RM ", 0
    prompt_mod_item db 10, "Select Item Code to reduce/remove (1-10, or 0 to cancel): ", 0
    prompt_mod_qty  db "Enter Quantity to remove from cart: ", 0
    msg_item_not_in db 10, "[!] Error: This item is not in your active cart!", 10, 0
    msg_mod_success db 10, "[+] Item quantity removed. Subtotal & stock updated!", 10, 0

    prompt_cash     db 10, "Enter Cash Tendered by Customer (RM): ", 0
    msg_cash_low    db 10, "[!] Error: Cash tendered is LESS than total amount! Re-enter.", 10, 0
    msg_cancelling  db 10, "[*] Cancelling session. Items returned to inventory stock...", 10, 0

    ; --------------------------------------------------------------------------
    ; Receipt & File I/O Variables
    ; --------------------------------------------------------------------------
    receipt_filename db "receipt.txt", 0
    msg_file_saved   db 10, "[+] Official receipt successfully generated and exported to 'receipt.txt'!", 10, 0
    msg_file_err     db 10, "[!] Warning: Unable to write receipt file to disk.", 10, 0

    rcpt_border db "============================================================", 10, 0
    rcpt_title  db "                 EDWIN'S COMPUTER COMPANY                   ", 10, \
                   "               OFFICIAL TRANSACTION RECEIPT                 ", 10, 0
    rcpt_div    db "------------------------------------------------------------", 10, 0
    rcpt_srv_hdr db "[Booked Repair Services]", 10, 0
    rcpt_hw_hdr  db "[Purchased Hardware & Accessories]", 10, 0
    rcpt_tot_lbl db "Grand Total Amount : RM ", 0
    rcpt_csh_lbl db "Cash Tendered      : RM ", 0
    rcpt_chg_lbl db "Change Due         : RM ", 0
    rcpt_footer  db "   Thank you for choosing Edwin's Computer Company!         ", 10, 0

    ; Staff Back-Office Messages
    hdr_staff_stock   db 10, \
        "------------------------- CURRENT INVENTORY STOCK (RAM) -------------------------", 10, \
        "Code  Product Name                   Unit Price (RM)  Stock Level", 10, \
        "---------------------------------------------------------------------------------", 10, 0
    prompt_restock_id  db 10, "Select Item Code to Restock (1-10, or 0 to exit): ", 0
    prompt_restock_qty db "Enter Quantity to Add: ", 0
    msg_restock_ok     db 10, "[+] Inventory successfully increased! New stock: ", 0

    prompt_woff_id     db 10, "Select Item Code to Write-Off (1-10, or 0 to exit): ", 0
    prompt_woff_qty    db "Enter Quantity to Deduct: ", 0
    msg_woff_ok        db 10, "[+] Defective stock deducted! New stock: ", 0
    msg_woff_err       db 10, "[!] Error: Cannot write off more than existing stock!", 10, 0

    prompt_slot_reopen db 10, "Select Slot to Re-open / Clear (1-4, or 0 to exit): ", 0
    msg_slot_already   db 10, "[i] Slot is already Available.", 10, 0
    msg_slot_cleared   db 10, "[+] Slot reset to [ AVAILABLE ] successfully!", 10, 0
    str_low_stock      db "  <-- [LOW STOCK ALERT!]", 0

    ; Formatting strings
    colon_sp db ": ", 0
    space_rm db "  RM ", 0
    space_x  db "  x ", 0
    bracket_l db " [", 0
    bracket_r db "] ", 0
    code_prefix db " [0", 0
    code_prefix10 db " [", 0
    stock_lbl db " | Stock: ", 0
    dots      db " ... RM ", 0
    newline   db 10, 0

section .bss
    ; --------------------------------------------------------------------------
    ; Runtime Active Session Data (RAM Storage)
    ; --------------------------------------------------------------------------
    cust_name_buf  resb 64        ; Customer Name string
    cust_phone_buf resb 32        ; Customer Contact Number string

    cart_qty       resd 10        ; Quantity of each of the 10 hardware items in cart
    cart_slots     resd 4         ; Flag (0 or 1) for booked repair slots in active order
    cart_total     resd 1         ; Running total bill in RM
    cash_tendered  resd 1         ; Cash entered by customer in RM
    change_due     resd 1         ; Change calculated (Cash - Total) in RM

    ; System Input & Conversion Buffers
    input_buf      resb 64        ; Raw keyboard input buffer
    num_buf        resb 16        ; Buffer for integer-to-ASCII conversion
    file_fd        resd 1         ; File descriptor for receipt.txt

section .text
    global _start

; ==============================================================================
; Program Entry Point
; ==============================================================================
_start:
    ; Initialize cart and variables to clean starting state
    call reset_cart_session

main_menu_loop:
    mov eax, banner_main
    call print_string

    call read_input
    mov al, [input_buf]

    cmp al, '1'
    je handle_customer_portal

    cmp al, '2'
    je handle_staff_portal

    cmp al, '0'
    je handle_system_exit

    mov eax, msg_invalid_choice
    call print_string
    jmp main_menu_loop

; ==============================================================================
; PORTAL 1: Customer Counter Flow (Walk-In Customer)
; ==============================================================================
handle_customer_portal:
    ; Reset active cart session for the incoming customer
    call reset_cart_session

.name_input_loop:
    ; Prompt for Customer Name
    mov eax, prompt_cust_name
    call print_string
    mov edi, cust_name_buf
    mov ecx, 63
    call read_line_string

    ; Check if string is empty
    mov esi, cust_name_buf
    cmp byte [esi], 0
    je .name_invalid

    ; Loop through characters: must be letters or spaces only, with at least 1 letter
    xor edx, edx                    ; EDX = count of alphabetic letters
.chk_name_char:
    movzx eax, byte [esi]
    test al, al
    jz .done_chk_name

    cmp al, ' '                     ; Space allowed
    je .next_name_char

    ; Check 'A' - 'Z'
    cmp al, 'A'
    jb .name_chk_lower
    cmp al, 'Z'
    jbe .name_is_letter

.name_chk_lower:
    ; Check 'a' - 'z'
    cmp al, 'a'
    jb .name_invalid
    cmp al, 'z'
    ja .name_invalid

.name_is_letter:
    inc edx                         ; Count valid letter

.next_name_char:
    inc esi
    jmp .chk_name_char

.done_chk_name:
    test edx, edx                   ; Must contain at least 1 letter
    jz .name_invalid
    jmp .phone_input_loop

.name_invalid:
    mov eax, msg_err_name
    call print_string
    jmp .name_input_loop

.phone_input_loop:
    ; Prompt for Customer Contact Number
    mov eax, prompt_cust_phone
    call print_string
    mov edi, cust_phone_buf
    mov ecx, 31
    call read_line_string

    ; Check digits only and length == 11
    mov esi, cust_phone_buf
    xor ecx, ecx                    ; ECX = digit count

.chk_phone_char:
    movzx eax, byte [esi]
    test al, al
    jz .done_chk_phone

    cmp al, '0'
    jb .phone_invalid
    cmp al, '9'
    ja .phone_invalid

    inc ecx
    inc esi
    jmp .chk_phone_char

.done_chk_phone:
    cmp ecx, 11
    jne .phone_invalid
    jmp cust_order_menu_loop

.phone_invalid:
    mov eax, msg_err_phone
    call print_string
    jmp .phone_input_loop


cust_order_menu_loop:
    ; Print customer header & active running subtotal
    mov eax, banner_cust
    call print_string

    ; Display Active Session Summary
    mov eax, hdr_cust_info
    call print_string
    mov eax, lbl_cust_name
    call print_string
    mov eax, cust_name_buf
    call print_string
    mov eax, newline
    call print_string

    mov eax, lbl_cust_phone
    call print_string
    mov eax, cust_phone_buf
    call print_string
    mov eax, newline
    call print_string

    mov eax, lbl_cart_subtot
    call print_string
    mov eax, [cart_total]
    call print_number
    mov eax, newline
    call print_string

    ; Read counter menu choice
    call read_input
    mov al, [input_buf]

    cmp al, '1'
    je cust_buy_hardware

    cmp al, '2'
    je cust_book_service

    cmp al, '3'
    je cust_view_cart

    cmp al, '4'
    je cust_modify_cart

    cmp al, '5'
    je cust_checkout

    cmp al, '0'
    je cust_cancel_order

    mov eax, msg_invalid_choice
    call print_string
    jmp cust_order_menu_loop

; ------------------------------------------------------------------------------
; Feature 1.1: Browse & Add Hardware Items (Iterative Loop over 10 items)
; ------------------------------------------------------------------------------
cust_buy_hardware:
    mov eax, hdr_catalog
    call print_string

    ; Iterative Loop to display all 10 items from array
    xor esi, esi                    ; ESI = item index (0 to 9)
.display_cat_loop:
    ; Print Code format [01] to [10]
    cmp esi, 9
    jae .fmt_ten
    mov eax, code_prefix
    call print_string
    mov eax, esi
    inc eax
    call print_number
    mov eax, bracket_r
    call print_string
    jmp .print_name
.fmt_ten:
    mov eax, code_prefix10
    call print_string
    mov eax, esi
    inc eax
    call print_number
    mov eax, bracket_r
    call print_string

.print_name:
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
    jl .display_cat_loop            ; LOOP construct traversing catalog

    ; Prompt for item selection
    mov eax, prompt_item_select
    call print_string
    call read_number
    test eax, eax
    jz cust_order_menu_loop         ; 0 to exit back to menu

    cmp eax, 1
    jl .inv_item
    cmp eax, NUM_ITEMS
    jg .inv_item

    ; Valid item selected
    dec eax
    mov esi, eax                    ; ESI = 0-based item index

    ; Prompt for desired quantity
    mov eax, prompt_item_qty
    call print_string
    call read_number
    test eax, eax
    jle .inv_item

    ; Check stock availability: Quantity <= Available Stock
    mov ebx, [item_stocks + esi*4]
    cmp eax, ebx
    jg .out_of_stock

    ; --- Fundamental Arithmetic Operations ---
    ; 1. SUB Operation: Deduct purchased quantity from inventory stock in RAM
    sub [item_stocks + esi*4], eax

    ; 2. ADD Operation: Add purchased quantity to active cart
    add [cart_qty + esi*4], eax

    ; 3. ADD Operation: Multiply (Price * Qty) and ADD to running total
    mov ebx, [item_prices + esi*4]
    imul ebx, eax                   ; EBX = item subtotal
    add [cart_total], ebx           ; ADD to grand subtotal

    mov eax, msg_item_added
    call print_string
    jmp .wait_and_return

.out_of_stock:
    mov eax, msg_stock_err
    call print_string
    jmp .wait_and_return

.inv_item:
    mov eax, msg_invalid_choice
    call print_string

.wait_and_return:
    call pause_enter
    jmp cust_order_menu_loop

; ------------------------------------------------------------------------------
; Feature 1.2: Book Service / Repair Time Slot
; ------------------------------------------------------------------------------
cust_book_service:
    mov eax, hdr_slots
    call print_string

    ; Iterative Loop displaying 4 slots and real-time status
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

    ; Check status: 0 = Available, 1 = Booked
    cmp dword [slot_status + esi*4], 0
    jne .show_booked
    mov eax, str_available
    call print_string
    jmp .close_bracket
.show_booked:
    mov eax, str_booked
    call print_string

.close_bracket:
    mov eax, bracket_r
    call print_string
    mov eax, newline
    call print_string

    inc esi
    cmp esi, NUM_SLOTS
    jl .display_slots_loop

    ; Prompt for slot selection
    mov eax, prompt_slot_select
    call print_string
    call read_number
    test eax, eax
    jz cust_order_menu_loop

    cmp eax, 1
    jl .inv_slot
    cmp eax, NUM_SLOTS
    jg .inv_slot

    dec eax
    mov esi, eax                    ; ESI = slot index (0 to 3)

    ; Check if slot is already booked
    cmp dword [slot_status + esi*4], 1
    je .slot_busy

    ; Book the slot:
    mov dword [slot_status + esi*4], 1  ; Mark booked in store schedule
    mov dword [cart_slots + esi*4], 1   ; Mark booked in customer's order

    ; ADD Operation: Add fixed diagnostic fee to subtotal
    add dword [cart_total], SERVICE_FEE

    mov eax, msg_slot_booked
    call print_string
    jmp .wait_and_return_slot

.slot_busy:
    mov eax, msg_slot_taken
    call print_string
    jmp .wait_and_return_slot

.inv_slot:
    mov eax, msg_invalid_choice
    call print_string

.wait_and_return_slot:
    call pause_enter
    jmp cust_order_menu_loop

; ------------------------------------------------------------------------------
; Feature 1.3: View Current Cart & Subtotal
; ------------------------------------------------------------------------------
cust_view_cart:
    mov eax, hdr_cart_view
    call print_string

    cmp dword [cart_total], 0
    ja .has_items
    mov eax, cart_empty_msg
    call print_string
    jmp .done_cart_view

.has_items:
    ; Loop 1: Display purchased hardware items
    xor esi, esi
.view_hw_loop:
    mov ecx, [cart_qty + esi*4]
    test ecx, ecx
    jz .skip_hw_item

    mov eax, bracket_l
    call print_string
    mov eax, esi
    inc eax
    call print_number
    mov eax, bracket_r
    call print_string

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

.skip_hw_item:
    inc esi
    cmp esi, NUM_ITEMS
    jl .view_hw_loop

    ; Loop 2: Display booked repair slots
    xor esi, esi
.view_slot_loop:
    cmp dword [cart_slots + esi*4], 1
    jne .skip_slot_item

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

    mov eax, newline
    call print_string

.skip_slot_item:
    inc esi
    cmp esi, NUM_SLOTS
    jl .view_slot_loop

.done_cart_view:
    mov eax, lbl_cart_subtot
    call print_string
    mov eax, [cart_total]
    call print_number
    mov eax, newline
    call print_string

    call pause_enter
    jmp cust_order_menu_loop

; ------------------------------------------------------------------------------
; Feature 1.4: Modify / Remove Item from Cart (ADD / SUB)
; ------------------------------------------------------------------------------
cust_modify_cart:
    cmp dword [cart_total], 0
    ja .proceed_mod
    mov eax, hdr_cart_view
    call print_string
    mov eax, cart_empty_msg
    call print_string
    call pause_enter
    jmp cust_order_menu_loop

.proceed_mod:
    ; Display current cart items first
    mov eax, hdr_cart_view
    call print_string
    xor esi, esi
.mod_display_loop:
    mov ecx, [cart_qty + esi*4]
    test ecx, ecx
    jz .next_mod_disp

    mov eax, bracket_l
    call print_string
    mov eax, esi
    inc eax
    call print_number
    mov eax, bracket_r
    call print_string
    mov eax, [item_names + esi*4]
    call print_string
    mov eax, space_x
    call print_string
    mov eax, [cart_qty + esi*4]
    call print_number
    mov eax, newline
    call print_string

.next_mod_disp:
    inc esi
    cmp esi, NUM_ITEMS
    jl .mod_display_loop

    ; Prompt which item code to modify
    mov eax, prompt_mod_item
    call print_string
    call read_number
    test eax, eax
    jz cust_order_menu_loop

    cmp eax, 1
    jl .mod_inv
    cmp eax, NUM_ITEMS
    jg .mod_inv

    dec eax
    mov esi, eax                    ; ESI = item index

    ; Verify item is in cart
    mov ebx, [cart_qty + esi*4]
    test ebx, ebx
    jz .mod_not_in_cart

    ; Prompt for quantity to deduct
    mov eax, prompt_mod_qty
    call print_string
    call read_number
    test eax, eax
    jle .mod_inv

    ; Cannot remove more than what is currently in cart
    cmp eax, [cart_qty + esi*4]
    jg .mod_inv

    ; --- Fundamental Arithmetic Operations on Cart Modification ---
    ; 1. SUB Operation: Deduct removed quantity from cart
    sub [cart_qty + esi*4], eax

    ; 2. ADD Operation: Restore stock back into shop inventory RAM
    add [item_stocks + esi*4], eax

    ; 3. SUB Operation: Calculate cost removed (Price * Qty) and deduct from subtotal
    mov edx, [item_prices + esi*4]
    imul edx, eax                   ; EDX = amount to deduct
    sub [cart_total], edx           ; SUB from grand total

    mov eax, msg_mod_success
    call print_string
    jmp .wait_and_ret_mod

.mod_not_in_cart:
    mov eax, msg_item_not_in
    call print_string
    jmp .wait_and_ret_mod

.mod_inv:
    mov eax, msg_invalid_choice
    call print_string

.wait_and_ret_mod:
    call pause_enter
    jmp cust_order_menu_loop

; ------------------------------------------------------------------------------
; Feature 1.5: Checkout, Cash Payment & Receipt File Export
; ------------------------------------------------------------------------------
cust_checkout:
    cmp dword [cart_total], 0
    ja .proceed_checkout
    mov eax, hdr_cart_view
    call print_string
    mov eax, cart_empty_msg
    call print_string
    call pause_enter
    jmp cust_order_menu_loop

.proceed_checkout:
    ; Display Customer Bill Header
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
    mov eax, lbl_cust_phone
    call print_string
    mov eax, cust_phone_buf
    call print_string
    mov eax, newline
    call print_string
    mov eax, rcpt_tot_lbl
    call print_string
    mov eax, [cart_total]
    call print_number
    mov eax, newline
    call print_string

.cash_input_loop:
    mov eax, prompt_cash
    call print_string
    call read_number
    mov [cash_tendered], eax

    ; Payment Validation: Cash Tendered >= Total Bill
    mov ebx, [cart_total]
    cmp eax, ebx
    jge .cash_ok

    ; Insufficient funds -> loop retry
    mov eax, msg_cash_low
    call print_string
    jmp .cash_input_loop

.cash_ok:
    ; SUB Operation: Calculate Change Due = Cash Tendered - Total Bill
    sub eax, ebx
    mov [change_due], eax

    ; Print Complete Receipt to Screen
    call print_onscreen_receipt

    ; Export Official Receipt to 'receipt.txt' via Linux Syscalls
    call export_receipt_to_file

    ; Reset active cart session (inventory stock remains updated in RAM)
    call reset_cart_session

    call pause_enter
    jmp main_menu_loop

; ------------------------------------------------------------------------------
; Feature 1.0: Cancel Order (Restores all reserved stock & slots)
; ------------------------------------------------------------------------------
cust_cancel_order:
    mov eax, msg_cancelling
    call print_string

    ; Restore any hardware stock reserved in cart
    xor esi, esi
.restore_stock_loop:
    mov eax, [cart_qty + esi*4]
    test eax, eax
    jz .skip_restore
    add [item_stocks + esi*4], eax  ; ADD stock back
.skip_restore:
    inc esi
    cmp esi, NUM_ITEMS
    jl .restore_stock_loop

    ; Restore any booked repair slots
    xor esi, esi
.restore_slot_loop:
    cmp dword [cart_slots + esi*4], 1
    jne .skip_slot_restore
    mov dword [slot_status + esi*4], 0 ; Reset slot to Available
.skip_slot_restore:
    inc esi
    cmp esi, NUM_SLOTS
    jl .restore_slot_loop

    call reset_cart_session
    call pause_enter
    jmp main_menu_loop

; ==============================================================================
; PORTAL 2: Staff Back-Office Inventory Portal (Protected by PIN)
; ==============================================================================
handle_staff_portal:
    ; Prompt for Staff Security PIN (PIN: "1234")
    mov eax, prompt_pin
    call print_string
    call read_input

    ; Validate 4-digit PIN
    cmp byte [input_buf], '1'
    jne .staff_auth_fail
    cmp byte [input_buf + 1], '2'
    jne .staff_auth_fail
    cmp byte [input_buf + 2], '3'
    jne .staff_auth_fail
    cmp byte [input_buf + 3], '4'
    jne .staff_auth_fail

    mov eax, msg_pin_granted
    call print_string
    jmp staff_portal_menu_loop

.staff_auth_fail:
    mov eax, msg_pin_denied
    call print_string
    call pause_enter
    jmp main_menu_loop

staff_portal_menu_loop:
    mov eax, banner_staff
    call print_string

    call read_input
    mov al, [input_buf]

    cmp al, '1'
    je staff_view_stock

    cmp al, '2'
    je staff_restock_items

    cmp al, '3'
    je staff_writeoff_items

    cmp al, '4'
    je staff_manage_slots

    cmp al, '0'
    je main_menu_loop

    mov eax, msg_invalid_choice
    call print_string
    jmp staff_portal_menu_loop

; ------------------------------------------------------------------------------
; Feature 2.1: View Real-Time Inventory Stock Levels (Table Loop)
; ------------------------------------------------------------------------------
staff_view_stock:
    mov eax, hdr_staff_stock
    call print_string

    xor esi, esi
.staff_stock_loop:
    cmp esi, 9
    jae .st_code_ten
    mov eax, code_prefix
    call print_string
    mov eax, esi
    inc eax
    call print_number
    mov eax, bracket_r
    call print_string
    jmp .st_pname
.st_code_ten:
    mov eax, code_prefix10
    call print_string
    mov eax, esi
    inc eax
    call print_number
    mov eax, bracket_r
    call print_string

.st_pname:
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

    ; Check if stock is low (< 3)
    cmp dword [item_stocks + esi*4], 3
    jge .no_low_alert
    mov eax, str_low_stock
    call print_string

.no_low_alert:
    mov eax, newline
    call print_string

    inc esi
    cmp esi, NUM_ITEMS
    jl .staff_stock_loop

    call pause_enter
    jmp staff_portal_menu_loop

; ------------------------------------------------------------------------------
; Feature 2.2: Restock Inventory (Shipment Delivery - ADD)
; ------------------------------------------------------------------------------
staff_restock_items:
    mov eax, prompt_restock_id
    call print_string
    call read_number
    test eax, eax
    jz staff_portal_menu_loop

    cmp eax, 1
    jl .restock_inv
    cmp eax, NUM_ITEMS
    jg .restock_inv

    dec eax
    mov esi, eax                    ; ESI = item index

    mov eax, prompt_restock_qty
    call print_string
    call read_number
    test eax, eax
    jle .restock_inv

    ; ADD Operation: Increase store inventory stock in RAM
    add [item_stocks + esi*4], eax

    mov eax, msg_restock_ok
    call print_string
    mov eax, [item_stocks + esi*4]
    call print_number
    mov eax, newline
    call print_string
    jmp .wait_ret_restock

.restock_inv:
    mov eax, msg_invalid_choice
    call print_string

.wait_ret_restock:
    call pause_enter
    jmp staff_portal_menu_loop

; ------------------------------------------------------------------------------
; Feature 2.3: Write-Off Defective/Damaged Stock (SUB)
; ------------------------------------------------------------------------------
staff_writeoff_items:
    mov eax, prompt_woff_id
    call print_string
    call read_number
    test eax, eax
    jz staff_portal_menu_loop

    cmp eax, 1
    jl .woff_inv
    cmp eax, NUM_ITEMS
    jg .woff_inv

    dec eax
    mov esi, eax

    mov eax, prompt_woff_qty
    call print_string
    call read_number
    test eax, eax
    jle .woff_inv

    ; Verify staff does not write-off more than existing stock
    cmp eax, [item_stocks + esi*4]
    jg .woff_excess

    ; SUB Operation: Deduct damaged stock from store inventory RAM
    sub [item_stocks + esi*4], eax

    mov eax, msg_woff_ok
    call print_string
    mov eax, [item_stocks + esi*4]
    call print_number
    mov eax, newline
    call print_string
    jmp .wait_ret_woff

.woff_excess:
    mov eax, msg_woff_err
    call print_string
    jmp .wait_ret_woff

.woff_inv:
    mov eax, msg_invalid_choice
    call print_string

.wait_ret_woff:
    call pause_enter
    jmp staff_portal_menu_loop

; ------------------------------------------------------------------------------
; Feature 2.4: Service & Repair Slot Management (Re-open / Clear Slots)
; ------------------------------------------------------------------------------
staff_manage_slots:
    mov eax, hdr_slots
    call print_string

    xor esi, esi
.staff_slot_loop:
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
    jne .st_booked
    mov eax, str_available
    call print_string
    jmp .st_close
.st_booked:
    mov eax, str_booked
    call print_string

.st_close:
    mov eax, bracket_r
    call print_string
    mov eax, newline
    call print_string

    inc esi
    cmp esi, NUM_SLOTS
    jl .staff_slot_loop

    ; Prompt to clear / re-open a slot
    mov eax, prompt_slot_reopen
    call print_string
    call read_number
    test eax, eax
    jz staff_portal_menu_loop

    cmp eax, 1
    jl .st_slot_inv
    cmp eax, NUM_SLOTS
    jg .st_slot_inv

    dec eax
    mov esi, eax

    cmp dword [slot_status + esi*4], 0
    je .st_already_open

    ; Reset slot to Available (0)
    mov dword [slot_status + esi*4], 0
    mov eax, msg_slot_cleared
    call print_string
    jmp .st_slot_done

.st_already_open:
    mov eax, msg_slot_already
    call print_string
    jmp .st_slot_done

.st_slot_inv:
    mov eax, msg_invalid_choice
    call print_string

.st_slot_done:
    call pause_enter
    jmp staff_portal_menu_loop

; ==============================================================================
; System Exit
; ==============================================================================
handle_system_exit:
    mov eax, msg_goodbye
    call print_string

    ; sys_exit syscall
    mov eax, 1                      ; sys_exit
    xor ebx, ebx                    ; status 0
    int 0x80

; ==============================================================================
; Helper Subroutines & Screen Receipt
; ==============================================================================

; --- Print Complete Formatted Receipt to Console ---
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

    mov eax, lbl_cust_phone
    call print_string
    mov eax, cust_phone_buf
    call print_string
    mov eax, newline
    call print_string
    mov eax, rcpt_div
    call print_string

    ; Print Purchased Hardware items
    mov eax, rcpt_hw_hdr
    call print_string
    xor esi, esi
.rcpt_hw_loop:
    mov ecx, [cart_qty + esi*4]
    test ecx, ecx
    jz .skip_rcpt_hw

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

.skip_rcpt_hw:
    inc esi
    cmp esi, NUM_ITEMS
    jl .rcpt_hw_loop

    ; Print Booked Service Slots
    mov eax, rcpt_srv_hdr
    call print_string
    xor esi, esi
.rcpt_srv_loop:
    cmp dword [cart_slots + esi*4], 1
    jne .skip_rcpt_srv

    mov eax, [slot_names + esi*4]
    call print_string
    mov eax, dots
    call print_string
    mov eax, SERVICE_FEE
    call print_number
    mov eax, newline
    call print_string

.skip_rcpt_srv:
    inc esi
    cmp esi, NUM_SLOTS
    jl .rcpt_srv_loop

    ; Print Financial Breakdown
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

; ==============================================================================
; Linux Kernel File I/O Routine: Export 'receipt.txt'
; Uses sys_creat (8), sys_write (4), sys_close (6)
; ==============================================================================
export_receipt_to_file:
    pushad

    ; sys_creat syscall (eax=8, ebx=filename, ecx=permissions 0644o)
    mov eax, 8
    mov ebx, receipt_filename
    mov ecx, 420                    ; 420 decimal = 0644 octal (rw-r--r--)
    int 0x80

    test eax, eax
    js .err_file_creat              ; If negative, creation failed
    mov [file_fd], eax              ; Save file descriptor

    ; --- Write Header ---
    mov eax, rcpt_border
    call write_str_to_file
    mov eax, rcpt_title
    call write_str_to_file
    mov eax, rcpt_div
    call write_str_to_file

    ; --- Write Customer Info ---
    mov eax, lbl_cust_name
    call write_str_to_file
    mov eax, cust_name_buf
    call write_str_to_file
    mov eax, newline
    call write_str_to_file

    mov eax, lbl_cust_phone
    call write_str_to_file
    mov eax, cust_phone_buf
    call write_str_to_file
    mov eax, newline
    call write_str_to_file
    mov eax, rcpt_div
    call write_str_to_file

    ; --- Write Hardware Line Items ---
    mov eax, rcpt_hw_hdr
    call write_str_to_file
    xor esi, esi
.f_hw_loop:
    mov ecx, [cart_qty + esi*4]
    test ecx, ecx
    jz .f_skip_hw

    mov eax, [item_names + esi*4]
    call write_str_to_file
    mov eax, space_x
    call write_str_to_file
    mov eax, [cart_qty + esi*4]
    call write_num_to_file
    mov eax, dots
    call write_str_to_file
    mov eax, [item_prices + esi*4]
    imul eax, [cart_qty + esi*4]
    call write_num_to_file
    mov eax, newline
    call write_str_to_file

.f_skip_hw:
    inc esi
    cmp esi, NUM_ITEMS
    jl .f_hw_loop

    ; --- Write Booked Services ---
    mov eax, rcpt_srv_hdr
    call write_str_to_file
    xor esi, esi
.f_srv_loop:
    cmp dword [cart_slots + esi*4], 1
    jne .f_skip_srv

    mov eax, [slot_names + esi*4]
    call write_str_to_file
    mov eax, dots
    call write_str_to_file
    mov eax, SERVICE_FEE
    call write_num_to_file
    mov eax, newline
    call write_str_to_file

.f_skip_srv:
    inc esi
    cmp esi, NUM_SLOTS
    jl .f_srv_loop

    ; --- Write Totals and Change ---
    mov eax, rcpt_div
    call write_str_to_file
    mov eax, rcpt_tot_lbl
    call write_str_to_file
    mov eax, [cart_total]
    call write_num_to_file
    mov eax, newline
    call write_str_to_file

    mov eax, rcpt_csh_lbl
    call write_str_to_file
    mov eax, [cash_tendered]
    call write_num_to_file
    mov eax, newline
    call write_str_to_file

    mov eax, rcpt_chg_lbl
    call write_str_to_file
    mov eax, [change_due]
    call write_num_to_file
    mov eax, newline
    call write_str_to_file

    mov eax, rcpt_border
    call write_str_to_file
    mov eax, rcpt_footer
    call write_str_to_file
    mov eax, rcpt_border
    call write_str_to_file

    ; sys_close syscall (eax=6, ebx=fd)
    mov eax, 6
    mov ebx, [file_fd]
    int 0x80

    mov eax, msg_file_saved
    call print_string
    popad
    ret

.err_file_creat:
    mov eax, msg_file_err
    call print_string
    popad
    ret

; --- Write Null-Terminated String in EAX to file_fd ---
write_str_to_file:
    pushad
    mov ecx, eax                    ; string pointer
    xor edx, edx                    ; length counter
.count_flen:
    cmp byte [ecx + edx], 0
    je .do_fwrite
    inc edx
    jmp .count_flen
.do_fwrite:
    test edx, edx
    jz .done_fstr
    mov eax, 4                      ; sys_write
    mov ebx, [file_fd]              ; target file descriptor
    int 0x80
.done_fstr:
    popad
    ret

; --- Write 32-bit Integer in EAX to file_fd ---
write_num_to_file:
    pushad
    mov ecx, num_buf + 15
    mov byte [ecx], 0
    mov ebx, 10

    test eax, eax
    jnz .f_conv_digits

    dec ecx
    mov byte [ecx], '0'
    jmp .do_fnum_write

.f_conv_digits:
    dec ecx
    xor edx, edx
    div ebx
    add dl, '0'
    mov [ecx], dl
    test eax, eax
    jnz .f_conv_digits

.do_fnum_write:
    mov eax, num_buf + 15
    sub eax, ecx
    mov edx, eax                    ; length
    mov eax, 4                      ; sys_write
    mov ebx, [file_fd]              ; file descriptor
    int 0x80
    popad
    ret

; ==============================================================================
; Utility Subroutines
; ==============================================================================

; --- Reset Active Customer Cart Session ---
reset_cart_session:
    pushad
    xor esi, esi
.clr_cart_loop:
    mov dword [cart_qty + esi*4], 0
    inc esi
    cmp esi, NUM_ITEMS
    jl .clr_cart_loop

    xor esi, esi
.clr_slots_loop:
    mov dword [cart_slots + esi*4], 0
    inc esi
    cmp esi, NUM_SLOTS
    jl .clr_slots_loop

    mov dword [cart_total], 0
    mov dword [cash_tendered], 0
    mov dword [change_due], 0
    popad
    ret

; --- Print Null-Terminated String in EAX to stdout ---
print_string:
    pushad
    mov ecx, eax
    xor edx, edx
.count_len:
    cmp byte [ecx + edx], 0
    je .do_write
    inc edx
    jmp .count_len
.do_write:
    test edx, edx
    jz .done_str
    mov eax, 4                      ; sys_write
    mov ebx, 1                      ; stdout
    int 0x80
.done_str:
    popad
    ret

; --- Print 32-bit Integer in EAX to stdout ---
print_number:
    pushad
    mov ecx, num_buf + 15
    mov byte [ecx], 0
    mov ebx, 10

    test eax, eax
    jnz .convert_digits

    dec ecx
    mov byte [ecx], '0'
    jmp .write_number

.convert_digits:
    dec ecx
    xor edx, edx
    div ebx
    add dl, '0'
    mov [ecx], dl
    test eax, eax
    jnz .convert_digits

.write_number:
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
    push eax
    push ebx
    push ecx
    push edx
    push esi
    mov esi, edi
    dec ecx                         ; Reserve 1 byte for null terminator
    xor edx, edx                    ; Character counter

.rl_loop:
    cmp edx, ecx
    jge .rl_drain

    push ecx
    push edx
    mov eax, 3                      ; sys_read
    mov ebx, 0                      ; stdin
    lea ecx, [esi + edx]            ; store directly at current position
    mov edx, 1                      ; read 1 byte
    int 0x80
    pop edx
    pop ecx

    test eax, eax
    jle .rl_eof                     ; EOF or error

    mov al, [esi + edx]
    cmp al, 10                      ; \n newline
    je .rl_done
    cmp al, 13                      ; \r carriage return
    je .rl_done
    inc edx
    jmp .rl_loop

.rl_drain:
    push edx
    sub esp, 4
    mov eax, 3
    mov ebx, 0
    mov ecx, esp
    mov edx, 1
    int 0x80
    mov al, [esp]
    add esp, 4
    pop edx
    test eax, eax
    jle .rl_done
    cmp al, 10
    je .rl_done
    jmp .rl_drain

.rl_eof:
.rl_done:
    mov byte [esi + edx], 0         ; Null-terminate string
    pop esi
    pop edx
    pop ecx
    pop ebx
    pop eax
    ret

; --- Read Line into input_buf (sys_read) ---
read_input:
    push edi
    push ecx
    mov edi, input_buf
    mov ecx, 63
    call read_line
    pop ecx
    pop edi
    ret

; --- Read String with Length Limit (delegates to read_line) ---
; EDI = destination buffer, ECX = max capacity
read_line_string:
    call read_line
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

.parse_loop:
    movzx edx, byte [esi]
    cmp dl, 0
    je .done_parse
    cmp dl, '0'
    jb .skip_char
    cmp dl, '9'
    ja .skip_char

    sub dl, '0'
    imul eax, 10
    add eax, edx

.skip_char:
    inc esi
    jmp .parse_loop

.done_parse:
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

