# Edwin's Computer Company: Sales & Service Kiosk

A console point-of-sale system written in **x86 assembly language** (NASM, 32-bit Linux).
Customers can buy computer hardware, book a repair slot, review and edit their cart, and pay in cash. The system prints a receipt with the change due.

Built for the **CT073-3-2 Computer System Low Level Techniques (CSLLT)** individual assignment at Asia Pacific University (APU).

---

## Language & Tools

| | |
|---|---|
| **Language** | x86 Assembly (Intel syntax) |
| **Assembler** | [NASM](https://www.nasm.us/) |
| **Linker** | GNU `ld` (binutils) |
| **Target** | 32-bit ELF executable for Linux (`elf32` / `elf_i386`) |
| **Platform** | Linux or Windows via WSL (Ubuntu) |

All input and output goes through Linux system calls (`int 0x80`):

| Syscall | Number (`eax`) | Used for |
|---|---|---|
| `sys_read` | 3 | Reading keyboard input |
| `sys_write` | 4 | Printing text and numbers |
| `sys_exit` | 1 | Shutting down the program |

---

## Features

### Customer login
- Enter a customer name to start a session.
- Names may contain **letters and spaces only**. Blank names, numbers and symbols are rejected.
- Enter `0` to shut down the system.

### Main menu
```
  [1] Browse & Buy Items
  [2] Book Service Slot
  [3] View Current Cart
  [4] Checkout
  [0] Logout
```

| Option | What it does |
|---|---|
| **1. Browse & Buy Items** | Shows 10 products with price and live stock. Choose an item code and quantity. Stock is checked so you cannot buy more than is available. |
| **2. Book Service Slot** | Shows 4 repair time slots and whether each is available. Booking a slot adds an RM 100 diagnostic fee. A slot that is already booked cannot be booked again. |
| **3. View Current Cart** | Lists every item and booked slot with line totals. You can remove part or all of an item (its stock is returned) or cancel a slot booking (it becomes available again). |
| **4. Checkout** | Enter the cash tendered. If it is less than the total you are asked again. The system calculates the change and prints a receipt. |
| **0. Logout** | Cancels the order. Any items in the cart go back into stock and booked slots are released. |

### Product catalogue

| Code | Product | Price (RM) | Starting stock |
|:---:|---|---:|:---:|
| 1 | Desktop Computer (Core i5) | 2,500 | 8 |
| 2 | Laptop (14 inch, Ryzen 5) | 3,000 | 6 |
| 3 | Gaming Laptop (RTX 3060) | 5,500 | 2 |
| 4 | Monitor (27 inch, 144Hz) | 800 | 11 |
| 5 | Wireless Keyboard & Mouse | 250 | 15 |
| 6 | Graphics Card (GTX 1650) | 700 | 3 |
| 7 | Solid State Drive (SSD 500GB) | 350 | 7 |
| 8 | RAM (16GB DDR4) | 300 | 10 |
| 9 | USB Flash Drive (64GB) | 50 | 13 |
| 10 | Gaming Headset | 350 | 13 |

### Service slots (RM 100 each)

| Slot | Time |
|:---:|---|
| 1 | 09:00 – 11:00 |
| 2 | 11:00 – 13:00 |
| 3 | 14:00 – 16:00 |
| 4 | 16:00 – 18:00 |

> All data is stored in memory while the program runs. Stock and slot bookings carry over between customers, but everything resets to the starting values when the program is closed.

---

## How to Run

### 1. Install the tools (one time only)

**On Windows**, install WSL with Ubuntu first. Open PowerShell as Administrator and run:

```bash
wsl --install -d Ubuntu
```

Restart your computer when it finishes, then open **Ubuntu** from the Start menu.

**In Ubuntu (or any Debian-based Linux)**, install NASM and the linker:

```bash
sudo apt update && sudo apt install -y nasm binutils
```

Check that both installed:

```bash
nasm -v && ld -v
```

### 2. Go to the project folder

```bash
cd ~/assignment
```

(Or `cd` into wherever you cloned or copied this repository.)

### 3. Assemble

Turns the source code into an object file:

```bash
nasm -f elf32 computer_shop.asm -o computer_shop.o
```

### 4. Link

Turns the object file into a program you can run:

```bash
ld -m elf_i386 computer_shop.o -o computer_shop
```

### 5. Run

```bash
./computer_shop
```

### All in one line

```bash
nasm -f elf32 computer_shop.asm -o computer_shop.o && ld -m elf_i386 computer_shop.o -o computer_shop && ./computer_shop
```

---

## Example Session

1. Enter a name, for example `Edwin`.
2. Choose `1`, then item `9` (USB Flash Drive), quantity `2`. The subtotal becomes **RM 100**.
3. Choose `2`, then slot `1`. The subtotal becomes **RM 200**.
4. Choose `4` to check out and enter `250` as the cash tendered.
5. The receipt is printed:

```
============================================================
                 EDWIN'S COMPUTER COMPANY
               OFFICIAL TRANSACTION RECEIPT
------------------------------------------------------------
Customer Name  : Edwin
------------------------------------------------------------
[Purchased Hardware & Booked Services]
 [1] USB Flash Drive (64GB)         x 2 ... RM 100
 [2] 09:00 - 11:00 (Slot 1) ... RM 100
------------------------------------------------------------
Grand Total Amount : RM 200
Cash Tendered      : RM 250
Change Due         : RM 50
============================================================
   Thank you for choosing Edwin's Computer Company!
============================================================
```

6. Press Enter. The system returns to the welcome screen for the next customer. Enter `0` to exit.

---

## Assembly Concepts Used

The assignment requires arithmetic, loops and jumps. This is where each appears in the code:

| Requirement | Where it is used | Example instructions |
|---|---|---|
| **ADD** | Adding item cost and service fees to the subtotal; returning stock when an item is removed or an order is cancelled | `add [cart_total], ebx`<br>`add [item_stocks + esi*4], eax` |
| **SUB** | Taking stock out when an item is bought; removing items from the cart; calculating change (`cash - total`) | `sub [item_stocks + esi*4], eax`<br>`sub eax, ebx` |
| **IMUL** | Line total = price × quantity | `imul ebx, eax` |
| **Loops** | Printing the catalogue, slots and cart; restoring stock; clearing the cart; reading input one character at a time | `inc esi` → `cmp esi, NUM_ITEMS` → `jl .display_catalog_loop` |
| **Conditional jumps** | Menu choices, name validation, stock check, slot availability, payment check | `je`, `jne`, `jl`, `jg`, `jge`, `jle`, `jb`, `ja`, `jz` |
| **Unconditional jumps** | Returning to the menu after each action | `jmp cust_order_menu_loop` |
| **Subroutines** | Reusable helpers called with `call` / `ret` | `print_string`, `print_number`, `read_line`, `read_number` |

### Memory layout

- **`.data`**: fixed text (menus, prompts, receipt layout), product names, prices, live stock levels and slot status.
- **`.bss`**: space reserved for the current session: customer name, cart quantities, booked slots, total, cash, change and input buffers.

---

## Project Structure

```
assignment/
├── computer_shop.asm              # Source code
├── computer_shop                  # Built program (after linking)
├── README.md                      # This file
└── 2. CSLLT Assignment_7678.pdf   # Assignment brief
```


---

## Author

**Edwin Chua** ([@Edwin-Chua](https://github.com/Edwin-Chua))

