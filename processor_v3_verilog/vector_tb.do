
vsim -L altera_mf_ver -L lpm_ver -voptargs=+acc multicycle_tb

# CPU instance path
set D sim:/multicycle_tb/DUT

# Add waveforms
foreach s {
    IR clock reset
    vr0 vr1 vr2 vr3
    vdata1 vdata2 vdataw
    VRFWrite
    X1wire X2wire X1Load X2Load
    Sum0 Sum1 Sum2 Sum3
    TSel T0Ld T1Ld T2Ld T3Ld
    T0wire T1wire T2wire T3wire
    MEMwire MemDataSel MemDataIn
    R2wire R2Plus1 R2Sel R2Load
} {
    add wave -radix hexadecimal $D/$s
}

# Check result
proc check {name signal expected} {
    set actual [string toupper [examine -radix hexadecimal $signal]]
    if {$actual eq $expected} {
        puts "$name : PASS ($actual)"
    } else {
        puts "$name : FAIL (Expected $expected, Got $actual)"
    }
}

# Allow initial reset
run 100 ns

# Manual control
force -freeze $D/reset 0
force -freeze $D/clock 0
force -freeze $D/MemWrite 0

foreach s {
    VRFWrite X1Load X2Load
    T0Ld T1Ld T2Ld T3Ld
    R2Load
} {
    force -freeze $D/$s 0
}

# Generate one clock cycle
proc tick {} {
    global D
    force -freeze $D/clock 0
    run 10 ns
    force -freeze $D/clock 1
    run 10 ns
    force -freeze $D/clock 0
    run 10 ns
}

# ===================================
# TEST 1: Vector Register File
# ===================================

puts "===== TEST 1: VRF ====="

# Write V0
force -freeze $D/IR 16#00
force -freeze $D/vdataw 16#04030201
force -freeze $D/VRFWrite 1
tick

# Write V1
force -freeze $D/IR 16#40
force -freeze $D/vdataw 16#08070605
tick

force -freeze $D/VRFWrite 0
noforce $D/vdataw

check V0 $D/vr0 04030201
check V1 $D/vr1 08070605

# Read V0 and V1
force -freeze $D/IR 16#10
run 10 ns

check Read_V0 $D/vdata1 04030201
check Read_V1 $D/vdata2 08070605

# ===================================
# TEST 2: X1 and X2 Load
# ===================================

puts "===== TEST 2: X1 X2 ====="

force -freeze $D/X1Load 1
force -freeze $D/X2Load 1
tick

force -freeze $D/X1Load 0
force -freeze $D/X2Load 0

check X1 $D/X1wire 04030201
check X2 $D/X2wire 08070605

# ===================================
# TEST 3: VADD
# ===================================

puts "===== TEST 3: VADD ====="

check Sum0 $D/Sum0 06
check Sum1 $D/Sum1 08
check Sum2 $D/Sum2 0A
check Sum3 $D/Sum3 0C

force -freeze $D/TSel 0

foreach s {T0Ld T1Ld T2Ld T3Ld} {
    force -freeze $D/$s 1
}

tick

foreach s {T0Ld T1Ld T2Ld T3Ld} {
    force -freeze $D/$s 0
}

check T0 $D/T0wire 06
check T1 $D/T1wire 08
check T2 $D/T2wire 0A
check T3 $D/T3wire 0C

check WriteBack $D/vdataw 0C0A0806

# Write result to V0
force -freeze $D/VRFWrite 1
tick
force -freeze $D/VRFWrite 0

check VADD_Result $D/vr0 0C0A0806

# ===================================
# TEST 4: VLOAD Datapath
# ===================================

puts "===== TEST 4: VLOAD ====="

force -freeze $D/TSel 1

foreach i {0 1 2 3} data {11 22 33 44} {
    force -freeze $D/MEMwire 16#$data
    force -freeze $D/T${i}Ld 1
    tick
    force -freeze $D/T${i}Ld 0
}

noforce $D/MEMwire

# Write result to V2
force -freeze $D/IR 16#80
force -freeze $D/VRFWrite 1
tick
force -freeze $D/VRFWrite 0

check VLOAD_Result $D/vr2 44332211

# ===================================
# TEST 5: VSTORE MUX
# ===================================

puts "===== TEST 5: VSTORE ====="

# Load V2 into X1
force -freeze $D/X1Load 1
tick
force -freeze $D/X1Load 0

check X1_Store $D/X1wire 44332211

# Select each byte
foreach sel {1 2 3 4} data {11 22 33 44} {
    force -freeze $D/MemDataSel $sel
    run 10 ns
    check VSTORE_$sel $D/MemDataIn $data
}

# ===================================
# TEST 6: R2 Increment
# ===================================

puts "===== TEST 6: R2 ====="

# Initialize R2
force -freeze $D/RFout2wire 16#FE
force -freeze $D/R2Sel 0
force -freeze $D/R2Load 1

tick

check R2_Initial $D/R2wire FE

noforce $D/RFout2wire

# Increment R2
force -freeze $D/R2Sel 1

tick
check R2_Increment $D/R2wire FF

tick
check R2_Overflow $D/R2wire 00

force -freeze $D/R2Load 0

puts "===== ALL TESTS COMPLETED ====="

wave zoom full
