`timescale 1ns / 1ps

module tb_boreal_cursor_controller;

    // Inputs
    reg clk;
    reg rst_n;
    reg uart_rx; // Unused in this direct test
    reg emergency_halt_n;
    reg [7:0] rx_byte_in;
    reg       rx_valid_in;

    // Outputs
    wire signed [15:0] cursor_x;
    wire signed [15:0] cursor_y;
    wire cursor_valid;

    // Instantiate the Unit Under Test (UUT)
    boreal_cursor_controller uut (
        .clk(clk), 
        .rst_n(rst_n), 
        .uart_rx(uart_rx), 
        .emergency_halt_n(emergency_halt_n), 
        .rx_byte_in(rx_byte_in),
        .rx_valid_in(rx_valid_in),
        .cursor_x(cursor_x), 
        .cursor_y(cursor_y), 
        .cursor_valid(cursor_valid)
    );

    // Clock generation (100MHz)
    always #5 clk = ~clk;

    // Task to simulate receiving a valid 30-byte payload from the UART directly into UUT's internal registers 
    task simulate_uart_packet;
        input [15:0] ch0, ch1, ch2, ch3, ch4, ch5, ch6, ch7, ch8, ch9, ch10, ch11, ch12, ch13;
        begin
            @(posedge clk);
            rx_valid_in = 1;
            
            // Header
            rx_byte_in = 8'hAA; @(posedge clk);
            
            // CH 0
            rx_byte_in = ch0[15:8]; @(posedge clk);
            rx_byte_in = ch0[7:0]; @(posedge clk);
            // CH 1
            rx_byte_in = ch1[15:8]; @(posedge clk);
            rx_byte_in = ch1[7:0]; @(posedge clk);
            // CH 2
            rx_byte_in = ch2[15:8]; @(posedge clk);
            rx_byte_in = ch2[7:0]; @(posedge clk);
            // CH 3
            rx_byte_in = ch3[15:8]; @(posedge clk);
            rx_byte_in = ch3[7:0]; @(posedge clk);
            // CH 4
            rx_byte_in = ch4[15:8]; @(posedge clk);
            rx_byte_in = ch4[7:0]; @(posedge clk);
            // CH 5
            rx_byte_in = ch5[15:8]; @(posedge clk);
            rx_byte_in = ch5[7:0]; @(posedge clk);
            // CH 6
            rx_byte_in = ch6[15:8]; @(posedge clk);
            rx_byte_in = ch6[7:0]; @(posedge clk);
            // CH 7
            rx_byte_in = ch7[15:8]; @(posedge clk);
            rx_byte_in = ch7[7:0]; @(posedge clk);
            // CH 8
            rx_byte_in = ch8[15:8]; @(posedge clk);
            rx_byte_in = ch8[7:0]; @(posedge clk);
            // CH 9
            rx_byte_in = ch9[15:8]; @(posedge clk);
            rx_byte_in = ch9[7:0]; @(posedge clk);
            // CH 10
            rx_byte_in = ch10[15:8]; @(posedge clk);
            rx_byte_in = ch10[7:0]; @(posedge clk);
            // CH 11
            rx_byte_in = ch11[15:8]; @(posedge clk);
            rx_byte_in = ch11[7:0]; @(posedge clk);
            // CH 12
            rx_byte_in = ch12[15:8]; @(posedge clk);
            rx_byte_in = ch12[7:0]; @(posedge clk);
            // CH 13
            rx_byte_in = ch13[15:8]; @(posedge clk);
            rx_byte_in = ch13[7:0]; @(posedge clk);

            // Footer
            rx_byte_in = 8'h55; @(posedge clk);
            
            rx_valid_in = 0;
            
            // Wait for pipeline
            #100;
        end
    endtask

    initial begin
        // Initialize Inputs
        clk = 0;
        rst_n = 0;
        uart_rx = 1;
        emergency_halt_n = 1;
        rx_valid_in = 0;
        rx_byte_in = 0;
        
        // Wait for VCD
        $dumpfile("sim/boreal.vcd");
        $dumpvars(0, tb_boreal_cursor_controller);

        // Reset the system
        #100;
        rst_n = 1;
        #100;

        $display("=== STARTING BOREAL CURSOR CONTROLLER SIMULATION ===");

        // Test 1: Neutral State (No strong neural activity)
        simulate_uart_packet(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        $display("T1 (Neutral): cursor_x=%d, cursor_y=%d", cursor_x, cursor_y);

        // Test 2: Left Hemisphere Activation (Move X Right)
        // Ch 0, 1, 2 = 1000
        simulate_uart_packet(1000, 1000, 1000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        $display("T2 (Left Activation): cursor_x=%d, cursor_y=%d", cursor_x, cursor_y);
        
        // Test 3: Continued Left Hemisphere Activation
        simulate_uart_packet(1000, 1000, 1000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        $display("T3 (Left Cont.): cursor_x=%d, cursor_y=%d", cursor_x, cursor_y);

        // Test 4: Right Hemisphere Activation (Move Y Down, Negate X)
        // Ch 5, 6, 7 = 1500, Ch 11, 12 = 800
        simulate_uart_packet(0, 0, 0, 0, 0, 1500, 1500, 1500, 0, 0, 0, 800, 800, 0);
        $display("T4 (Right Activation): cursor_x=%d, cursor_y=%d", cursor_x, cursor_y);

        // Test 5: Bite Switch Emergency Halt
        #50;
        emergency_halt_n = 0;
        #20;
        $display("T5 (Bite Switch Triggered): cursor_x=%d, cursor_y=%d", cursor_x, cursor_y);
        emergency_halt_n = 1;
        #20;

        $display("=== SIMULATION COMPLETE ===");
        $finish;
    end
      
endmodule
