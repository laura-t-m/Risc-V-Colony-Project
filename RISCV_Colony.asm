.macro printNewline
 li a0, 10  #ASCII for '\n'
 li a7, 11  #Request system call 11 (print char)
 ecall
.end_macro

.macro printString (%label)
 la a0, %label     #Load address of string to display
 li a7, 4          #Request system call 4 (print string)
 ecall             #Perform the system call
.end_macro

.macro printInt(%label)
 la t0, %label
 lw a0, 0(t0)
 li a7, 1
 ecall
.end_macro

#constants
.eqv BOARD_SIDE 12
.eqv VISIBLE_SIDE 10
.eqv BOARD_BYTES 144
.eqv CELLS_TO_PLACE 12

.data
test_pattern:
    .asciz "232425323334666768757677"

board_a: .space BOARD_BYTES  # stores 144 bytes for board_a
board_b: .space BOARD_BYTES # stores 144 bytes for board_b

#Menu promps
title_prompt: .asciz "RISC-V Colony\n"
loadTest_prompt: .asciz  "1. Load the test pattern.\n"
createColony_prompt: .asciz "2. Create a colony.\n"
runSimulation_prompt: .asciz "3. Run the simulation.\n"
displayBoard_prompt: .asciz "4. Display current board.\n"
clearBoard_prompt: .asciz "5. Clear the board.\n"
displayStatistics_prompt: .asciz "6. Display statistics.\n"
quit_prompt: .asciz "0. Quit\n"
invalid_prompt: .asciz "Invalid selection, try again.\n"
selection_prompt: .asciz "Selection: "
generation_count_prompt:  .asciz "Number of generations (1-100): "
simulation_extinct_msg: .asciz "Population = 0, gone extinct. \n"

#Statistics
statistics_prompt: .asciz "Colony Statistics\n"
generationNumber: .asciz "Generation: "
gen_count: .word 0
score_count: .word 0
largest_pop_count: .word 0
survival_bonus_awarded: .word 0
population_count: .word 0
colonyExtinct_msg: .asciz "Extinct"
colonyAlive_msg: .asciz "Alive"
currentPopulation: .asciz "Population: "
largestPopulation: .asciz "Largest Population: "
generationsCompleted: .asciz "Generations Completed: "
currentScore: .asciz "Score: "
colonyStatus: .asciz "Colony Status: " #alive or extinct

#Board pointers
current_board_ptr: .word 0
next_board_ptr: .word 0

#Cell Coordinate Request Promps
cell: .asciz "Cell "
of_12: .asciz " of 12\n"
row_prompt: .asciz "Row (0-9): "
column_prompt: .asciz "Column (0-9): "
invalid_coordinate_msg: .asciz "Row or Column Range Invalid. Try again\n"
invalid_occupied_msg: .asciz "Position Choosen is Already Occupied. Try again\n"

#Extra
boardsCleared_msg: .asciz "Boards Cleared\n"
patternLoaded_msg: .asciz "Pattern Loaded\n"
colonyCreated_msg: .asciz "Colony Created\n"

.text
.globl main

# ---------------------------------------------------------
# main
# Initializes the colony and repeatedly dispatches menu choices.
#
# Arguments:
#     none
#
# Returns:
#     none; exits through a RARS environment call
#
# Modifies:
#     a0, a7, t0
#
# Stack frame:
#     none
# ---------------------------------------------------------
main:
  call reset_colony
     la t0, current_board_ptr
     sw a0, 0(t0)
     la t0, next_board_ptr
     sw a1, 0(t0)

menu_loop:

#Display Menu

  printNewline   #call macro

  printString(title_prompt)

  printNewline

  printString(loadTest_prompt)

  printString(createColony_prompt)

  printString(runSimulation_prompt)

  printString(displayBoard_prompt)

  printString(clearBoard_prompt)

  printString(displayStatistics_prompt)

  printString(quit_prompt)

  printNewline

  printString(selection_prompt)


#Take input
  li a7, 5           #Resquest System call 5 (Read integer)
  ecall              #Perform System call - Program pauses until ENTER is pressed

    #input (integer) is returned in a0
  #Call routine based on selection int

loadTest:
    li t0, 1                    #save prompt value
    bne t0, a0, createColony    #compare prompt value with selection value - If !=, branch to next menu option & repeat

    call load_test_pattern      #if =, call routine
    la t0, current_board_ptr
    la t1, next_board_ptr
    sw a0, 0(t0)
    sw a1, 0(t1)

    call count_population
    la t0, population_count
    sw a0, 0(t0)
    la t0, largest_pop_count
    sw a0, 0(t0)

    printString(patternLoaded_msg)
    j menu_loop                 #Jump back to menu loop -> Display menu again

createColony:
   li t0, 2
   bne t0, a0, runSimulation

   call create_colony
   la t0, current_board_ptr
   la t1, next_board_ptr
   sw a0, 0(t0)
   sw a1, 0(t1)

   call count_population
   la t0, population_count
   sw a0, 0(t0)
   la t0, largest_pop_count
   sw a0, 0(t0)

   printString(colonyCreated_msg)
   j menu_loop

runSimulation:
   li t0, 3
   bne t0, a0, displayBoard

   la t0, current_board_ptr
   lw a0, 0(t0)
   la t1, next_board_ptr
   lw a1, 0(t1)
   call run_simulation
   la t0, current_board_ptr
   la t1, next_board_ptr
   sw a0, 0(t0)
   sw a1, 0(t1)
   j menu_loop

displayBoard:
   li t0, 4
   bne t0, a0, clearBoard

   la t0, current_board_ptr
   lw a0, 0(t0)
   la t1, gen_count
   lw a1, 0(t1)
   la t2, population_count
   lw a2, 0(t2)
   call display_board

   j menu_loop

clearBoard:
   li t0, 5
   bne t0, a0, displayStatistics

   call reset_colony
   la t0, current_board_ptr
   la t1, next_board_ptr
   sw a0, 0(t0)
   sw a1, 0(t1)

   printString(boardsCleared_msg)
   j menu_loop

displayStatistics:
   li t0, 6
   bne t0, a0, quit

   call display_statistics
   j menu_loop

quit:
   li t0, 0
   bne t0, a0, invalid

   j exit

invalid:

  printString(invalid_prompt)
  j menu_loop

# ---------------------------------------------------------
# reset_colony
# Clears both boards, selects board_a as current, selects board_b
# as next, and resets all statistics.
#
# Arguments: none
#
#
# Returns: returns board_a as current (in a0), selects board_b as next (in a1)
#
#
# Modifies: a0-a1
#
#
# ---------------------------------------------------------
reset_colony:

 addi sp, sp, -16
 sw ra, 12(sp)

 # Take the memory address of  board_a and board_b  and call clear_board
 la a0, board_a
 call clear_board

 la a0, board_b
 call clear_board

 # Select board_a as current (in a0), selects board_b as next (in a1)
 la a0, board_a
 la a1, board_b

 reset_statistics:
 # resets all statistics
 la t0, gen_count
 sw zero, 0(t0)
 la t0, score_count
 sw zero, 0(t0)
 la t0, population_count
 sw zero, 0(t0)
 la t0, largest_pop_count
 sw zero, 0(t0)
 la t0, survival_bonus_awarded
 sw zero, 0(t0)

 lw ra, 12(sp)
 addi sp, sp, 16

 ret

# ---------------------------------------------------------
# clear_board
# Sets all 144 byte locations in one 12 x 12 board to zero
# selects board_a as current, selects board_b as next
# resets all statistics.
#
# Arguments:  a0 (board address - either board_a or board_b)
#
#
# Returns: a0 (cleared board)
#
#
# Modifies: a0-a1 , t0
#
#
# ---------------------------------------------------------
clear_board:
  mv t0, a0

  # Counter until there are no more bytes remaining
  li t1, 144

  clear_boards_loop:
   # Stores zero into the first memory address
   sb zero, 0(t0)

   # Advance the memory address by one byte
   addi t0, t0, 1

   # Update the counter
   addi t1, t1, -1

   # Loops until it reaches 0
   bnez t1, clear_boards_loop

 ret

# ---------------------------------------------------------
# load_test_pattern
# Clears the colony, decodes twelve row-column digit pairs from
# test_pattern, places them on board_a to create colony, and initializes population.
#
# Arguments:
#	none
#
# Returns:
#	a0 = loaded pattern in board_a
#
# Modifies:
#      a0, t0-t5, sp, ra
#
# ---------------------------------------------------------

load_test_pattern:
 #Expand stack, store registers
 addi sp, sp, -16
 sw ra, 12(sp)

 #Clear colony - Receives board_a in a0 and board_b in a1
 call reset_colony
 sw a0, 8(sp)
 sw a1, 4(sp)

#load base addres of the test pattern string
 la t0, test_pattern

 li t1, 12 # t1 = total columns (12 per row)
#li t2, 1  # t2 = value representing a live cell - 1


#To decode - Think of string in 12 pairs of char, x (i), y (j), pairs
 while:
  lb t3, 0(t0)  # Load char for row (i) and check for null terminator
  beqz t3, done_loadPattern # Stop loop if hit null terminator = 0 (ASCII for null terminator)

  lb t4, 1(t0) # Load char for column (j) from next byte position

#Convert ASCII chars of string into integers, subtract 48 ( char '0' = ASCII 48)
  addi a1, t3, -48 #row number
  addi a2, t4, -48 #column number



  lw a0, 4(sp) #retrieve address of board_b
  sw t0, 0(sp) #store pattern in stack
  call place_cell # call place cell


  lw t0, 0(sp) #retrieve pattern
  addi t0, t0, 2 #Update pointer to next pair
  j while

done_loadPattern:

#Make board_b the current board (in a0), and board_a as next (in a1)
lw a1, 8(sp) #a0 already contains board_b, just retrieve board_a from stack into a1

#Restire registers and Shrink stack
lw ra, 12(sp)
addi sp, sp, 16

ret

# ---------------------------------------------------------
# create_colony -
# Clears the colony/board and repeatedly requests coordinates until
# exactly twelve distinct valid living cells have been placed.
#
# Arguments:
#	a0 (board_a) and a1 (board_b) from clear board
#
# Returns:
#	a0 (board_a/current colony)
#
# Modifies: a0, a1, a7, t0-t4, sp, ra
#
#
# ---------------------------------------------------------
create_colony:
addi sp, sp, -16
sw ra, 12(sp)

#Clear colony - Receives board_a in a0 and board_b in a1
call reset_colony
sw a0, 8(sp)
sw a1, 4(sp)

li t0, 12 #living cell limit
li t1, 1 #living cell count

request_coordinates:
	bgt t1, t0, done_requests

	#"Cell x of 12"
	la a0, cell
	li a7, 4
	ecall

	add a0,zero, t1
	li a7, 1
	ecall

	la a0, of_12
	li a7, 4
	ecall

	#Prompt for row number
	la a0, row_prompt
	li a7, 4
	ecall
	#Retrieve row input
	li a7, 5
	ecall
	#save row number
	mv t2, a0

	#Prompt for column number
	la a0, column_prompt
	li a7, 4
	ecall
	#Retrieve column input
	li a7, 5
	ecall
	#save column number
	mv t3, a0

	li a0, 10 #newline
	li a7, 11
	ecall

	mv a1, t2 #a1 holds row number
	mv a2, t3 #a2 holds column number
	lw a0, 4(sp) #restore address of board_b
	sw t1, 0(sp)
	call place_cell

	lw t1,0(sp)

	#ERROR - Try again if position occupied or row/column invalid
	li t4, -1
	beq a1, t4, request_coordinates


	#Only count as one of the 12 placed cells if placed successfully
	addi t1, t1, 1
	j request_coordinates

done_requests:
#retrieve from stack and make board_b current board (in a0), and board_a next board (in a1)
lw t1, 0(sp)
lw a0, 4(sp)
lw a1, 8(sp)
lw ra, 12(sp)
addi sp, sp 16
ret

# ---------------------------------------------------------
# place_cell
# Validates a visible row and column and places one living byte
# if the requested location is valid and currently empty.
#
# Arguments:  a0 (board_b), a1 (row number), a2 (column number)
#
#
# Returns: a0(modified_board), a1 (place cell status)
#
#
# Modifies: a0-a3, a7, t0-t6
#
#
# ---------------------------------------------------------
place_cell:
        mv t1, a0
	li t0, 12 #column/row amount
	li t2, 0 #lower range bound
        li t3, 9 #upper range bound
        li t4, 1 #Live cell Value

	#Check range for row
	bgt a1, t3, invalid_coordinate
	blt a1, t2, invalid_coordinate

        #Check range for column
	bgt a2, t3, invalid_coordinate
	blt a2, t2, invalid_coordinate

	#Calculate Position of Cell (t5) = base address + (i * column + j) * type_size

        addi a1, a1, 1 #offset by 1 to skip border
	addi a2, a2, 1 #offset by 1 to skip border

        mul t5, a1, t0   # t5 = i * columns  (rows to jump)
        add t5, t5, a2   # t5 = t5 + j (elements to jump)
        add t5, t5, t1   #base address + (...)

        #Check address occupation status - If equal to 1 (occupied)
        lb t6, 0(t5)
        beq t6, t4, occupied_position

        #Place Live Cell in position
        sb t4, 0(t5)

done_placing_cell:
        li a1, 0
	ret

#Coordinate for Row or Column Outside of range 0-9
invalid_coordinate:
       la a0, invalid_coordinate_msg
       li a7, 4
       ecall

       li a1, -1 #flag error/invalid
       ret

occupied_position:
       la a0, invalid_occupied_msg
       li a7, 4
       ecall

       li a1, -1 #flag error/invalid
       ret


# ---------------------------------------------------------
# run_simulation
# Validates a requested generation count, repeatedly calculates
# new boards, swaps board pointers, and updates all statistics.
#
# Arguments:
# a0 = address of the current 12 x 12 board
# a1 - address of the next 12 x 12 board
# Returns:
# a0 = final current board address
# a1 = final next board address
# Modifies:
# a0, a1, a2, a7, t0-t5
# calculate_generation, gen_count, population_count,
# largest_pop_count, score_count, survival_bonus_awarded
# preserves s0 - s2 as well and restore ra and sp.
#
# ---------------------------------------------------------
run_simulation:
 addi sp, sp, -16
 sw s2, 0(sp)
 sw ra, 4(sp)
 sw s0, 8(sp)
 sw s1, 12(sp)
 mv s1, a1
 mv s0, a0

simulation_prompt:
 printString(generation_count_prompt)
 li a7, 5
 ecall
 
 li t0, 1
 blt a0, t0, simulation_input_invalid
 li t0, 100
 bgt a0, t0, simulation_input_invalid
 mv s2, a0
 j simulation_start

simulation_input_invalid:
 printString(invalid_prompt)
 j simulation_prompt

simulation_start:
 mv a0, s0
 call count_population
 la t0, population_count
 sw a0, 0(t0)
 la t0, largest_pop_count
 lw t1, 0(t0)
 ble a0, t1, simulation_initial_max_done
 sw a0, 0(t0)
simulation_initial_max_done:
 beqz a0, simulation_dead

simulation_loop:
 mv a0, s0
 mv a1, s1
 call calculate_generation
 mv t0, s0
 mv s0, s1
 mv s1, t0
 mv a0, s0
 call count_population
 la t0, population_count
 sw a0, 0(t0)
 addi s2, s2, -1
 la t0, gen_count
 lw t1, 0(t0)
 addi t1, t1, 1
 sw t1, 0(t0)
 la t0, score_count
 lw t1, 0(t0)
 add t1, t1, a0
 sw t1, 0(t0)
 la t0, largest_pop_count
 lw t1, 0(t0)
 ble a0, t1, simulation_max_done
 sw a0, 0(t0)
simulation_max_done:
 beqz a0, simulation_dead
 la t0, survival_bonus_awarded
 lw t1, 0(t0)
 bnez t1, simulation_bonus_done
 la t0, gen_count
 lw t1, 0(t0)
 li t2, 20
 blt t1, t2, simulation_bonus_done
 la t0, score_count
 lw t1, 0(t0)
 addi t1, t1, 100
 sw t1, 0(t0)
 la t0, survival_bonus_awarded
 li t1, 1
 sw t1, 0(t0)
simulation_bonus_done:
 bnez s2, simulation_loop
 j simulation_finished

simulation_dead:
 printString(simulation_extinct_msg)

simulation_finished:
 mv a0, s0
 call count_population
 mv a2, a0
 mv a0, s0
 la t0, gen_count
 lw a1, 0(t0)
 call display_board
 mv a0, s0
 mv a1, s1
 lw s2, 0(sp)
 lw ra, 4(sp)
 lw s0, 8(sp)
 lw s1, 12(sp)
 addi sp, sp, 16
 
ret

# ---------------------------------------------------------
# display_board
# Displays the current generation number, current population,
# and the visible 10 x 10 portion of a board.
#
# Arguments:
# a0 = address of the current board
# a1 = current generation number
# a2 = current population
#
# Returns:
# nothing
#
# Modifies:
# a0, a7, t0, t1, t2, t3
#
# ---------------------------------------------------------
display_board:
	# I need to move the memory address into t0 so I can use a0 in environment calls
	mv t0, a0
	
	printNewline
	
	# Generation header
	printString(generationNumber)
	# Generation value
	mv a0, a1
	li a7, 1
	ecall

	# Newline
	printNewline	

	# Population header
	printString(currentPopulation)

	# Population value
	mv a0, a2
	li a7, 1
	ecall

	# Newline and blank line
	li a0, 0x0A
	li a7, 11
	ecall
	ecall

	# Start of the traversal
	# Using the formula (i * #columns + j) * type_size to locate the first usable cell
	addi t0, t0, 13
	li t3, 10 # Row counter

row_loop:
	li t2, 10 # Column counter

column_loop:
	lbu t1, 0(t0) # Loads the cell's value

	beqz t1, print_dead_cell

	li a0, 0x23
	li a7, 11
	ecall
	j next_cell

print_dead_cell:
	li a0, 0x2E
	li a7, 11
	ecall

next_cell:
	addi t0, t0, 1
	addi t2, t2, -1

	bnez t2, column_loop

	li a0, 0x0A # newline char (moves to the next row)
	li a7, 11
	ecall

	addi t0, t0, 2 # I add 2 bytes to stay within the 10x10 array
	addi t3, t3, -1

	bnez t3, row_loop

	ret

# ---------------------------------------------------------
# count_neighbors
# Counts the eight living cells surrounding one visible cell.
# The invisible border makes all eight byte addresses valid.
#call a0 as current cell address and then we count| top left(-13) | top middle(-12) | top right(-11)
#                                                  | left(-1)      | current(a0)     | right(1)
#                                                  | bot left(11)  | bot mid(12)     | bot right(13)
#
# Arguments: a0 = address of the visible cell being examined 
#
#
# Returns:  a0 = number of living neighbors, from 0 through 8
#
#
# Modifies: a0-a1, t0
# Does not modify board memory
#
# No stack frame changes.
# ---------------------------------------------------------
count_neighbors:
li a1, 0
lbu t0, -13(a0)
add a1, a1, t0
lbu t0, -12(a0)
add a1, a1, t0
lbu t0, -11(a0)
add a1, a1, t0
lbu t0, -1(a0)
add a1, a1, t0
lbu t0, 1(a0)
add a1, a1, t0
lbu t0, 11(a0)
add a1, a1, t0
lbu t0, 12(a0)
add a1, a1, t0
lbu t0, 13(a0)
add a1, a1, t0
mv a0, a1
ret #returns the number of living cells surround the given cell in a0

# ---------------------------------------------------------
# calculate_generation
# Clears the next board, processes all visible cells with nested
# loops, calls count_neighbors, and writes the complete next state.
#
# Arguments:
#   a0 = address of the current 12 x 12 board
#   a1 = address of the separate next 12 x 12 board
#   Cells must contain 0 or 1, and both borders must be zero.
#
#
# Returns:
# No register return value.
#   The next board contains the calculated generation.
#
# Modifies:
# a0, a1, t0-t5
#   Visible cells in the next board
#   Uses s0-s4, ra, and sp but restores their original values.
#
# Stack frame:
#   32 bytes
#   0(sp)  = saved s0
#   4(sp)  = saved s1
#   8(sp)  = saved ra
#   12(sp) = saved s2
#   16(sp) = saved s3
#   20(sp) = saved s4
#   Bytes 24-31 are unused.
#
# ---------------------------------------------------------
calculate_generation:

#save on stack 32 bytes and then save s0-s4 and ra
addi sp, sp, -32
sw s0, 0(sp)
sw s1, 4(sp)
sw ra, 8(sp)
sw s2, 12(sp)
sw s3, 16(sp)
sw s4, 20(sp)

mv s0, a0
mv s1, a1
li s2, 1

outer_loop:
li s3, 1

inner_loop:
#load t1 with 12 for offset calculation of row x 12 + columns
li t1, 12
mul s4, s2, t1
add s4, s4, s3

# add the base adress + offset into a0
add a0, s0, s4
call count_neighbors
add t1, s0, s4
lbu t2, 0(t1)

li t3, 3
beq a0, t3, cell_alive
li t4, 2
beq a0, t4, keep_cell_state
#load t2 with value 0 for dead cell and then Jump to shared_board_storage to load value to next board
li t2, 0
j shared_board_storage

cell_alive:
li t2, 1
j shared_board_storage

keep_cell_state:
j shared_board_storage

shared_board_storage:
add t1, s1, s4
sb t2, 0(t1)
addi s3, s3, 1
li t5, 11
blt s3, t5, inner_loop
addi s2, s2, 1
blt s2, t5, outer_loop

#load those values back into the registers
lw s0, 0(sp)
lw s1, 4(sp)
lw ra, 8(sp)
lw s2, 12(sp)
lw s3, 16(sp)
lw s4, 20(sp)
addi sp, sp, 32
ret


# ---------------------------------------------------------
# count_population
# Counts living cells in the visible 10 x 10 portion of a board.
#
# Arguments:
#	 a0 = board's base address
#
# Returns:
#	 a0 = population, from 0-100
#
# Modifies:
#        t0, t1, t2, t3, t4, t5
#
# ---------------------------------------------------------
count_population:
li t1, 0
li t2, 1

population_row_loop:
li t3, 1

population_column_loop:
li t4, 12
mul t4, t4, t2
add t4, t4, t3
add t4, a0, t4
lbu t0, 0(t4)
add t1, t1, t0
addi t3, t3, 1
li t5, 11
blt t3, t5, population_column_loop
addi t2, t2, 1
blt t2, t5, population_row_loop
mv a0, t1
ret

# ---------------------------------------------------------
# display_statistics
# Displays generation, population, largest population, completed
# generations, score, and alive or extinct status.
# --------------------------------------------------------
#
# Arguments: none
#
#
# Returns: none
#
#
# Modifies: a0, a7,
#
#--------------------------------------------------------
display_statistics:

printNewline

printString(statistics_prompt)

printNewline

printString(generationNumber)

printInt(gen_count)


printNewline

printString(currentPopulation)

printInt(population_count)

printNewline

printString(largestPopulation)

printInt(largest_pop_count)

printNewline

printString(generationsCompleted)

la t0, gen_count
lw a0, 0(t0)
beqz a0, noGenerations_completed
 addi a0, a0, -1
 
noGenerations_completed:
 li a7, 1
 ecall

printNewline

printString(currentScore)

printInt(score_count)

printNewline

printString(colonyStatus)

la t0, population_count
lw a0, 0(t0)
beqz a0, colony_extinct
 colony_alive:
  printString(colonyAlive_msg)
  j statiscDisplay_done

 colony_extinct:
  printString(colonyExtinct_msg)

statiscDisplay_done:
printNewline

ret

# ---------------------------------------------------------
# Exit the program
# ---------------------------------------------------------
exit:
    li a7, 10
    ecall
