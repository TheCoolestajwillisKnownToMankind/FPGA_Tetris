// input_cond.v
// Turns 4 active-low pushbuttons into 4 clean one-clock-cycle "pressed" pulses.
// Uses the professor's (patched) debounce module.
module input_cond(
    input  wire       clk,
    input  wire       rst,           // active low
    input  wire [3:0] KEY,           // active-low buttons
    output wire       left_p,
    output wire       right_p,
    output wire       rotl_p,
    output wire       rotr_p
);
    wire [3:0] pressed = ~KEY;       // 1 = pressed
    wire [3:0] pressed_db;

    debounce d0(clk, rst, pressed[0], pressed_db[0]);
    debounce d1(clk, rst, pressed[1], pressed_db[1]);
    debounce d2(clk, rst, pressed[2], pressed_db[2]);
    debounce d3(clk, rst, pressed[3], pressed_db[3]);

    reg [3:0] prev;                  // last cycle's debounced value
    always @(posedge clk or negedge rst) begin
        if (rst == 1'b0) prev <= 4'b0000;
        else             prev <= pressed_db;
    end

    // high for exactly ONE clock cycle when a button goes from up to down
    assign left_p  = pressed_db[0] & ~prev[0];
    assign right_p = pressed_db[1] & ~prev[1];
    assign rotl_p  = pressed_db[2] & ~prev[2];
    assign rotr_p  = pressed_db[3] & ~prev[3];
endmodule
