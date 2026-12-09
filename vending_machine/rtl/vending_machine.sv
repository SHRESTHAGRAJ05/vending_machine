`timescale 1ns / 1ps

module vending_machine_ctrl #(
    parameter int unsigned ITEM_PRICE   = 15,
    parameter int unsigned COIN_A_VAL   = 5,
    parameter int unsigned COIN_B_VAL   = 10,
    parameter int unsigned CREDIT_WIDTH = 6,
    parameter int unsigned CHANGE_WIDTH = 6
) (
    input  logic                        clk,
    input  logic                        rst_n,         // Active-low synchronous reset
    input  logic                        coin_a,        // Single-cycle pulse for COIN_A_VAL
    input  logic                        coin_b,        // Single-cycle pulse for COIN_B_VAL
    input  logic                        cancel,        // Cancel transaction and refund credit
    output logic                        dispense_item, // Asserted when item is dispensed
    output logic [CHANGE_WIDTH-1:0]     change_due,    // Refund / overpayment amount
    output logic [CREDIT_WIDTH-1:0]     credit_out     // Current accumulated credit
);

    typedef enum logic [1:0] {
        IDLE       = 2'd0,
        COLLECTING = 2'd1,
        DISPENSE   = 2'd2,
        REFUND     = 2'd3
    } state_t;

    state_t                      state_q, next_state;
    logic [CREDIT_WIDTH-1:0]     credit_q, next_credit;
    logic [CREDIT_WIDTH-1:0]     coin_added;
    logic [CREDIT_WIDTH:0]       credit_sum_ext;
    logic [CREDIT_WIDTH-1:0]     credit_sat;

    localparam logic [CREDIT_WIDTH-1:0] PRICE_VAL = CREDIT_WIDTH'(ITEM_PRICE);
    localparam logic [CREDIT_WIDTH-1:0] MAX_VAL   = {CREDIT_WIDTH{1'b1}};

    // -------------------------------------------------------------------------
    // Block 1: Sequential state and credit register updates
    // -------------------------------------------------------------------------
    always_ff @(posedge clk) begin : seq_state_and_credit
        if (!rst_n) begin
            state_q  <= IDLE;
            credit_q <= '0;
        end else begin
            state_q  <= next_state;
            credit_q <= next_credit;
        end
    end

    // -------------------------------------------------------------------------
    // Block 2: Combinational next-state, credit, and output logic
    // -------------------------------------------------------------------------
    always_comb begin : comb_next_state_and_outputs
        // Explicit default assignments to prevent inferred latches
        next_state     = state_q;
        next_credit    = credit_q;
        dispense_item  = 1'b0;
        change_due     = '0;
        credit_out     = credit_q;
        coin_added     = '0;
        credit_sum_ext = '0;
        credit_sat     = credit_q;

        // Decode single-cycle coin inputs (priority to coin_b if both asserted)
        if (coin_b) begin
            coin_added = CREDIT_WIDTH'(COIN_B_VAL);
        end else if (coin_a) begin
            coin_added = CREDIT_WIDTH'(COIN_A_VAL);
        end

        // Saturating addition so credit never wraps silently
        credit_sum_ext = {1'b0, credit_q} + {1'b0, coin_added};
        if (credit_sum_ext > {1'b0, MAX_VAL}) begin
            credit_sat = MAX_VAL;
        end else begin
            credit_sat = credit_sum_ext[CREDIT_WIDTH-1:0];
        end

        case (state_q)
            IDLE: begin
                credit_out = '0;
                if (cancel) begin
                    next_state  = IDLE;
                    next_credit = '0;
                end else if (coin_a || coin_b) begin
                    next_credit = credit_sat;
                    if (next_credit >= PRICE_VAL) begin
                        next_state = DISPENSE;
                    end else begin
                        next_state = COLLECTING;
                    end
                end
            end

            COLLECTING: begin
                credit_out = credit_q;
                if (cancel) begin
                    next_credit = credit_q;
                    if (credit_q > '0) begin
                        next_state = REFUND;
                    end else begin
                        next_state = IDLE;
                    end
                end else if (coin_a || coin_b) begin
                    next_credit = credit_sat;
                    if (next_credit >= PRICE_VAL) begin
                        next_state = DISPENSE;
                    end else begin
                        next_state = COLLECTING;
                    end
                end
            end

            DISPENSE: begin
                dispense_item = 1'b1;
                credit_out    = credit_q;
                if (credit_q > PRICE_VAL) begin
                    next_state  = REFUND;
                    next_credit = credit_q;
                end else begin
                    next_state  = IDLE;
                    next_credit = '0;
                end
            end

            REFUND: begin
                change_due = CHANGE_WIDTH'(credit_q);
                credit_out = credit_q;
                next_state = IDLE;
                next_credit = '0;
            end

            default: begin
                next_state  = IDLE;
                next_credit = '0;
            end
        endcase
    end

endmodule