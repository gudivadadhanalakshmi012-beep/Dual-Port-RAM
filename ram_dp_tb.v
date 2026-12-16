`timescale 1ns/10ps

module ram_dp_tb;

    // Parameters
    parameter DataWidth = 32;
    parameter DataDepth = 256;
    parameter AddrWidth = 8;

    // Write port signals
    reg write_clk;
    reg write_en;
    reg [AddrWidth-1:0] write_addr;
    reg [DataWidth-1:0] write_data;
    reg [DataWidth-1:0] write_mask;

    // Read port signals
    reg read_clk;
    reg read_en;
    reg [AddrWidth-1:0] read_addr;
    wire [DataWidth-1:0] read_data;

    integer i;
    integer error_count;


    // DUT
    ram_dp #(
        .DataWidth(DataWidth),
        .DataDepth(DataDepth),
        .AddrWidth(AddrWidth),
        .MaskEnable(0),
        .InitFile(""),
        .InitValue(0),
        .InitCount(0),
        .VendorImpl(""),
        .VendorDebug(0)
    ) DUT (
        .write_clk(write_clk),
        .write_en(write_en),
        .write_addr(write_addr),
        .write_data(write_data),
        .write_mask(write_mask),

        .read_clk(read_clk),
        .read_en(read_en),
        .read_addr(read_addr),
        .read_data(read_data)
    );


    // Write clock generation
    initial begin
        write_clk = 1'b0;
        forever #5 write_clk = ~write_clk;
    end


    // Read clock generation
    initial begin
        read_clk = 1'b0;
        forever #5 read_clk = ~read_clk;
    end


    // Main test procedure
    initial begin

        // Initial values
        write_en = 1'b0;
        write_addr = 0;
        write_data = 0;
        write_mask = 0;

        read_en = 1'b0;
        read_addr = 0;

        error_count = 0;

        $display("==========================================");
        $display("DUAL PORT RAM TEST STARTED");
        $display("==========================================");


        // TEST 1 : BASIC WRITE AND READ

        $display("TEST 1 : BASIC WRITE AND READ");

        @(negedge write_clk);

        write_en = 1'b1;
        write_addr = 8'd5;
        write_data = 32'h12345678;

        @(posedge write_clk);
        #1;

        write_en = 1'b0;


        // Read address 5

        @(negedge read_clk);

        read_en = 1'b1;
        read_addr = 8'd5;

        @(posedge read_clk);
        #1;

        if (read_data == 32'h12345678) begin
            $display("BASIC READ PASS");
        end
        else begin
            $display("BASIC READ FAIL");
            $display("Expected = %h", 32'h12345678);
            $display("Received = %h", read_data);
            error_count = error_count + 1;
        end

        read_en = 1'b0;


        // TEST 2 : DIFFERENT ADDRESSES

        $display("TEST 2 : DIFFERENT ADDRESSES");


        // Write address 10

        @(negedge write_clk);

        write_en = 1'b1;
        write_addr = 8'd10;
        write_data = 32'hAAAAAAAA;

        @(posedge write_clk);
        #1;


        // Write address 20

        @(negedge write_clk);

        write_addr = 8'd20;
        write_data = 32'h55555555;

        @(posedge write_clk);
        #1;

        write_en = 1'b0;


        // Read address 10

        @(negedge read_clk);

        read_en = 1'b1;
        read_addr = 8'd10;

        @(posedge read_clk);
        #1;

        if (read_data == 32'hAAAAAAAA) begin
            $display("ADDRESS 10 PASS");
        end
        else begin
            $display("ADDRESS 10 FAIL");
            error_count = error_count + 1;
        end


        // Read address 20

        @(negedge read_clk);

        read_addr = 8'd20;

        @(posedge read_clk);
        #1;

        if (read_data == 32'h55555555) begin
            $display("ADDRESS 20 PASS");
        end
        else begin
            $display("ADDRESS 20 FAIL");
            error_count = error_count + 1;
        end

        read_en = 1'b0;


        // TEST 3 : WRITE ALL 256 LOCATIONS

        $display("TEST 3 : WRITING ALL 256 LOCATIONS");

        @(negedge write_clk);

        write_en = 1'b1;

        for (i = 0; i < DataDepth; i = i + 1) begin

            write_addr = i[AddrWidth-1:0];
            write_data = i;

            @(posedge write_clk);
            #1;

        end

        write_en = 1'b0;

        $display("ALL 256 ADDRESSES WRITTEN");


        // TEST 4 : READ AND VERIFY ALL 256 LOCATIONS

        $display("TEST 4 : READING AND VERIFYING ALL LOCATIONS");

        @(negedge read_clk);

        read_en = 1'b1;

        for (i = 0; i < DataDepth; i = i + 1) begin

            read_addr = i[AddrWidth-1:0];

            @(posedge read_clk);
            #1;

            if (read_data !== i) begin

                $display("------------------------------------------");
                $display("ERROR DETECTED");
                $display("Address  = %0d", i);
                $display("Expected = %h", i);
                $display("Received = %h", read_data);
                $display("------------------------------------------");

                error_count = error_count + 1;

            end

        end

        read_en = 1'b0;

// TEST 5 : FAULT INJECTION

        $display("==========================================");
        $display("TEST 5 : FAULT INJECTION");
        $display("==========================================");

        // Read address 50
        @(negedge read_clk);

        read_en = 1'b1;
        read_addr = 8'd50;

        @(posedge read_clk);
        #1;

        // Intentionally give WRONG expected value
        if (read_data == 32'hDEADBEEF) begin
            $display("FAULT TEST : UNEXPECTED PASS");
        end
        else begin
            $display("FAULT TEST : FAIL DETECTED AS EXPECTED");
            $display("Actual Data   = %h", read_data);
            $display("Wrong Expected = %h", 32'hDEADBEEF);
        end

        // Now check with CORRECT expected value
        if (read_data == 32'd50) begin
            $display("FAULT CORRECTED : PASS");
        end
        else begin
            $display("FAULT CORRECTED : FAIL");
        end

        read_en = 1'b0;
        // Final result

        $display("------------------------------------------");
        $display("MEMORY TEST COMPLETE");
        $display("Addresses tested : %0d", DataDepth);
        $display("Errors : %0d", error_count);

        if (error_count == 0) begin
            $display("RESULT : PASS");
        end
        else begin
            $display("RESULT : FAIL");
        end

        $display("------------------------------------------");

        #20;

        $finish;

    end

endmodule

