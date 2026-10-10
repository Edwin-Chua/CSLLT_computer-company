# CSLLT Individual Assignment (60%): Project & Architecture Summary

**Module:** CT073-3-2 Computer System Low Level Techniques (Level 2)  
**Institution:** Asia Pacific University of Technology & Innovation (APU)  
**Student:** Chua Siong Zheng (TP076617)  
**Enterprise Context:** Edwin's Computer Company  
**Project Title:** Computer Sales & Repair System (Counter & Inventory Terminal)  

---

## 1. Assignment Objectives & Requirements

### 1.1 Core Task
Design and develop a robust, working system prototype in **x86 Assembly Language (NASM syntax, 32-bit ELF Linux)**. The system must utilize fundamental low-level programming constructs:
- **Arithmetic Operations:** Must utilize `ADD` and `SUB` for real mathematical operations.
- **Loops:** Must use iterative loops (e.g., `ecx` with `loop` or counter register with conditional jumps) for array traversal and processing.
- **Jumps:** Must employ both conditional branching (`je`, `jne`, `jl`, `jg`, `jle`, `jge`, `ja`, `jb`) and unconditional branching (`jmp`).
- **File Output:** Demonstrate Linux kernel syscalls (`int 0x80`) by exporting an official transaction record to `receipt.txt`.

### 1.2 Mark Allocation (60% Total Rubric)

| Component | Focus Area | Weight | Distinction Criteria (17–20 Marks) |
| :--- | :--- | :---: | :--- |
| **CLO2** | Research Report | 20% | • Where Assembly is used in modern industry.<br>• Low-level languages in CS(DA) & Forensics (malware analysis, reverse engineering).<br>• Formal APA citations and references. |
| **CLO2** | System Design & User Manual | 20% | • Complete system flow diagram / flowchart.<br>• Detailed step-by-step user manual with screenshots.<br>• Key code explanations. |
| **CLO2** | Quality of Implementation | 20% | • Realistic business domain, functional complexity, edge-case validation. |
| **CLO3** | Technical Competency | 20% | • Error-free program (no syntax/runtime crashes).<br>• Modular, clean, consistent assembly logic and comments. |
| **CLO3** | Presentation & Q&A | 20% | • Clear demonstration and deep understanding of registers, memory addresses, flags, and low-level execution. |

---

## 2. Real-World Business Model: Edwin's Computer Company Counter Terminal

This project directly adapts the business logic and datasets from the previous Python project for **Edwin's Computer Company**:

### 2.1 Staff-Operated Counter Scenario
The system runs as an internal terminal operated by the **shop staff / cashier / technician**:
1. When a walk-in customer arrives at the counter, the staff starts a **New Customer Transaction**.
2. The staff asks for the customer's **Name** and **Contact Number** and inputs them into the terminal.
3. The customer can buy **Hardware & Accessories** or book a **Service & Repair Time Slot**.
4. The staff can review the cart, add items, or **modify/reduce items** from the cart.
5. The customer pays with **Cash Only**. The staff enters the cash tendered, and the system verifies sufficient payment and calculates **Change Due**.
6. The system generates an official receipt on screen and **exports `receipt.txt`** to disk.
7. Between customer visits, the staff can enter the **Staff Back-Office Portal** (PIN protected) to restock inventory or manage repair timeline availability.

---

## 3. System Structure & Menu Navigation

```text
============================================================
                 EDWIN'S COMPUTER COMPANY
              COMPUTER SALES & REPAIR SYSTEM
============================================================
  [1] New Customer Order (Sales Counter & Service Booking)
  [2] Staff Back-Office Portal (Stock Adjustment & Slots - PIN)
  [0] Exit / Shutdown System
============================================================
```

### 3.1 Portal 1: Customer Counter Flow
* **Step 1: Customer Identification (with Validation)**
  * `Enter Customer Name:` $\rightarrow$ Validates that input is non-empty, contains only alphabetic characters and spaces (no numbers/symbols). Re-prompts if invalid.
  * `Enter Contact Number (11 digits):` $\rightarrow$ Validates that input contains digits only and has a length of exactly 11 digits (e.g., `01110857817`). Re-prompts if invalid.
* **Step 2: Customer Transaction Menu**
  * `[1] Browse & Add Hardware Items` (10 catalog items with live stock).
  * `[2] Book Service / Repair Time Slot` (4 daily slots with status tracking).
  * `[3] View Current Cart & Subtotal` (Lists all items, quantities, and booked slots).
  * `[4] Modify / Remove Item from Cart` (Deducts cart qty, restores stock, deducts subtotal).
  * `[5] Checkout & Cash Payment` (Validates cash $\ge$ total, calculates change).
  * `[0] Cancel Transaction & Return to Main Menu`.
* **Step 3: Receipt Generation & File Export**
  * Outputs formatted receipt to terminal.
  * Uses Linux syscalls (`sys_creat`, `sys_write`, `sys_close`) to write `receipt.txt` containing customer details, line items, total, cash, and change.

### 3.2 Portal 2: Staff Back-Office Portal (Protected by PIN: `1234`)
* `[1] View Real-Time Inventory Stock` (Full table of 10 hardware products).
* `[2] Restock Inventory (Shipment Delivery - ADD)` (Increases stock in RAM).
* `[3] Write-Off Defective/Damaged Stock (SUB)` (Decreases stock in RAM).
* `[4] Service & Repair Timeline Management` (Inspect 4 slots; reset/re-open booked slots back to Available).
* `[0] Return to Main Menu`.

---

## 4. Hardware Catalog & Service Data (Adapted from Python Files)

### 4.1 Hardware Products (from `items_details.txt`)
| Code | Product Name | Unit Price (RM) | Starting Stock | Category |
| :---: | :--- | :---: | :---: | :--- |
| **01** | Desktop Computer (Core i5) | 2,500 | 8 | Computer |
| **02** | Laptop (14 inch, Ryzen 5) | 3,000 | 6 | Computer |
| **03** | Gaming Laptop (RTX 3060) | 5,500 | 2 | Computer |
| **04** | Monitor (27 inch, 144Hz) | 800 | 11 | Accessory |
| **05** | Wireless Keyboard and Mouse | 250 | 15 | Accessory |
| **06** | Graphics Card (GTX 1650) | 700 | 3 | Accessory |
| **07** | Solid State Drive (SSD 500GB) | 350 | 7 | Accessory |
| **08** | RAM (16GB DDR4) | 300 | 10 | Accessory |
| **09** | USB Flash Drive (64GB) | 50 | 13 | Accessory |
| **10** | Gaming Headset | 350 | 13 | Accessory |

### 4.2 Service & Repair Daily Slots (from `service_repair_timelines.txt`)
Fixed diagnostic & repair fee: **RM 100** per booking.
* **Slot 1:** `09:00 - 11:00`
* **Slot 2:** `11:00 - 13:00`
* **Slot 3:** `14:00 - 16:00`
* **Slot 4:** `16:00 - 18:00`

Status is tracked in RAM: `0 = Available`, `1 = Booked`.

---

## 5. Low-Level Assembly Architecture & Memory Model

### 5.1 In-Memory RAM Database Strategy
All operational records are maintained in RAM during runtime (as approved for the assignment):
* **`.data` Section (Static Data & Text Prompts):**
  * Banners, prompts, and formatted headers.
  * Array of string pointers for 10 product names.
  * Array of 32-bit dwords for prices: `item_prices dd 2500, 3000, 5500, 800, 250, 700, 350, 300, 50, 350`.
  * Array of 32-bit dwords for mutable live stock: `item_stocks dd 8, 6, 2, 11, 15, 3, 7, 10, 13, 13`.
  * Service slot strings and status array: `slot_status dd 0, 0, 0, 0`.
  * Service fee: `SERVICE_FEE equ 100`.
  * Output filename string: `receipt_filename db "receipt.txt", 0`.
* **`.bss` Section (Active Session State & Buffers):**
  * `cust_name_buf resb 64`: Stores customer's full name.
  * `cust_phone_buf resb 32`: Stores customer's phone number.
  * `cart_qty resd 10`: Quantity purchased for each of the 10 products.
  * `cart_slots resd 4`: Flag (0 or 1) for each booked repair slot.
  * `cart_total resd 1`: Active subtotal in RM.
  * `cash_tendered resd 1`: Amount given by customer in RM.
  * `change_due resd 1`: Change to return in RM.
  * `input_buf resb 64`: Keyboard input buffer.
  * `num_buf resb 16`: ASCII conversion buffer for printing numbers.
  * `file_buf resb 1024`: Staging buffer for file export.

---

## 6. Mapping Assembly Constructs to Assignment Rubric

| Requirement | Implementation in System | Assembly Instructions |
| :--- | :--- | :--- |
| **`ADD`** | • Adding item cost (`price * quantity`) to cart subtotal.<br>• Adding repair slot fee (RM 100) to subtotal.<br>• Restoring inventory stock when an item is removed from cart.<br>• Staff restocking inventory quantities from supplier shipments. | `add [cart_total], eax`<br>`add [item_stocks + esi*4], eax` |
| **`SUB`** | • Deducting inventory stock when an item is added to cart.<br>• Deducting item quantity when cart is modified.<br>• Deducting item cost from subtotal when cart item is removed.<br>• Staff writing off damaged/defective stock.<br>• Calculating checkout change: `Change = Cash - Total`. | `sub [item_stocks + esi*4], eax`<br>`sub [cart_qty + esi*4], eax`<br>`sub [cart_total], eax`<br>`sub eax, ebx` |
| **Loops** | • Iterating through 10 catalog items to display prices & stock.<br>• Iterating through 4 repair slots to show availability.<br>• Iterating through cart arrays to display items & build receipt.<br>• Iterating through memory buffers during cart reset. | `mov ecx, 10`<br>`catalog_loop:` ... `loop catalog_loop`<br>or `inc esi` / `cmp esi, 10` / `jl loop_start` |
| **Jumps** | • Menu choice routing (1, 2, 3, 4, 5, 0).<br>• Stock availability check (jump if requested > stock).<br>• Slot availability check (jump if slot already booked).<br>• Staff PIN authentication (`1234`).<br>• Payment validation (jump to retry if cash < total). | `cmp al, '1'` $\rightarrow$ `je handle_buy`<br>`cmp eax, ebx` $\rightarrow$ `jg .out_of_stock`<br>`cmp eax, [cart_total]` $\rightarrow$ `jl .cash_low` |
| **File I/O Syscalls** | Exporting official receipt to `receipt.txt` on disk. | `mov eax, 8` (`sys_creat`) / `sys_open`<br>`mov eax, 4` (`sys_write`)<br>`mov eax, 6` (`sys_close`)<br>`int 0x80` |

---

## 7. Build & Execution Commands (WSL Linux 32-bit ELF)

```bash
# 1. Assemble with NASM
nasm -f elf32 test1.asm -o test1.o

# 2. Link with GNU ld (32-bit x86 emulation)
ld -m elf_i386 test1.o -o test1

# 3. Execute
./test1

# One-liner build & run:
nasm -f elf32 test1.asm -o test1.o && ld -m elf_i386 test1.o -o test1 && ./test1
```
