`timescale 1ns / 1ps

module tb_vending_machine_ctrl;

    localparam int unsigned CLK_PERIOD   = 10; // 100 MHz simulation clock
    localparam int unsigned ITEM_PRICE   = 15;
    localparam int unsigned COIN_A_VAL   = 5;
    localparam int unsigned COIN_B_VAL   = 10;
    localparam int unsigned CREDIT_WIDTH = 6;
    localparam int unsigned CHANGE_WIDTH = 6;

    logic                        clk;
    logic                        rst_n;
    logic                        coin_a;
    logic                        coin_b;
    logic                        cancel;
    logic                        dispense_item;
    logic [CHANGE_WIDTH-1:0]     change_due;
    logic [CREDIT_WIDTH-1:0]     credit_out;

    int unsigned error_count = 0;

    vending_machine_ctrl #(
        .ITEM_PRICE   (ITEM_PRICE),
        .COIN_A_VAL   (COIN_A_VAL),
        .COIN_B_VAL   (COIN_B_VAL),
        .CREDIT_WIDTH (CREDIT_WIDTH),
        .CHANGE_WIDTH (CHANGE_WIDTH)
    ) dut (
        .clk           (clk),
        .rst_n         (rst_n),
        .coin_a        (coin_a),
        .coin_b        (coin_b),
        .cancel        (cancel),
        .dispense_item (dispense_item),
        .change_due    (change_due),
        .credit_out    (credit_out)
    );

    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    task automatic pulse_coin_a();
        @(negedge clk);
        coin_a = 1'b1;
        @(posedge clk);
        @(negedge clk);
        coin_a = 1'b0;
    endtask

    task automatic pulse_coin_b();
        @(negedge clk);
        coin_b = 1'b1;
        @(posedge clk);
        @(negedge clk);
        coin_b = 1'b0;
    endtask

    task automatic pulse_cancel();
        @(negedge clk);
        cancel = 1'b1;
        @(posedge clk);
        @(negedge clk);
        cancel = 1'b0;
    endtask

    task automatic apply_reset();
        @(negedge clk);
        rst_n  = 1'b0;
        coin_a = 1'b0;
        coin_b = 1'b0;
        cancel = 1'b0;
        @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;
        @(posedge clk);
    endtask

    task automatic check_cond(input bit cond, input string msg);
        if (!cond) begin
            $display("[FAIL] t=%0t ns: %s (dispense=%b, change=%0d, credit=%0d)",
                     $time, msg, dispense_item, change_due, credit_out);
            error_count++;
        end else begin
            $display("[PASS] t=%0t ns: %s", $time, msg);
        end
    endtask

    initial begin
        // 1. Synchronous active-low reset check
        apply_reset();
        check_cond((dispense_item === 1'b0) && (change_due === '0) && (credit_out === '0),
                   "Post-reset state is IDLE with zero outputs");

        // 2. Exact payment: COIN_A (5) + COIN_B (10) = 15
        pulse_coin_a();
        @(posedge clk);
        check_cond((credit_out === CREDIT_WIDTH'(5)) && (dispense_item === 1'b0),
                   "Credit reaches 5 after COIN_A");

        pulse_coin_b();
        @(posedge clk);
        check_cond(dispense_item === 1'b1,
                   "Exact payment (15) asserts dispense_item");

        @(posedge clk);
        check_cond((dispense_item === 1'b0) && (change_due === '0) && (credit_out === '0),
                   "Returns to IDLE with zero change after exact dispense");

        // 3. Overpayment + refund: COIN_B (10) + COIN_B (10) = 20 on price 15
        pulse_coin_b();
        @(posedge clk);
        check_cond(credit_out === CREDIT_WIDTH'(10),
                   "Credit reaches 10 after first COIN_B");

        pulse_coin_b();
        @(posedge clk);
        check_cond(dispense_item === 1'b1,
                   "Overpayment (20) asserts dispense_item in DISPENSE");

        @(posedge clk);
        check_cond(change_due === CHANGE_WIDTH'(20),
                   "REFUND cycle outputs expected change_due");

        @(posedge clk);
        check_cond((change_due === '0) && (credit_out === '0),
                   "Returns to IDLE after REFUND completes");

        // 4. Mid-transaction cancel & refund: COIN_B (10) -> cancel
        pulse_coin_b();
        @(posedge clk);
        check_cond(credit_out === CREDIT_WIDTH'(10),
                   "Credit is 10 before cancel");

        pulse_cancel();
        @(posedge clk);
        check_cond((change_due === CHANGE_WIDTH'(10)) && (dispense_item === 1'b0),
                   "Cancel refunds held credit without dispensing");

        @(posedge clk);
        check_cond((change_due === '0) && (credit_out === '0),
                   "Returns cleanly to IDLE after cancel refund");

        // 5. Repeated back-to-back exact transaction
        pulse_coin_b();
        pulse_coin_a();
        @(posedge clk);
        check_cond(dispense_item === 1'b1,
                   "Back-to-back transaction dispenses cleanly");

        @(posedge clk);
        check_cond((dispense_item === 1'b0) && (credit_out === '0),
                   "Back-to-back transaction settles back to IDLE");

        #(CLK_PERIOD * 2);

        if (error_count == 0) begin
            $display("==================================================");
            $display("ALL SELF-CHECKING TESTS PASSED (0 errors)");
            $display("==================================================");
        end else begin
            $display("==================================================");
            $display("TESTBENCH FAILED with %0d error(s)", error_count);
            $display("==================================================");
        end

        $finish;
    end

endmodule