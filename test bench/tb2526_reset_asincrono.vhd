-- TB RESET ASINCRONO 

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity project_tb is
end project_tb;

architecture project_tb_arch of project_tb is
    constant CLOCK_PERIOD : time := 20 ns;
    signal tb_clk : std_logic := '0';
    signal tb_rst, tb_start, tb_done : std_logic;
    signal tb_o_task_id : std_logic_vector(5 downto 0);
    signal tb_task_priority, tb_op : std_logic_vector(1 downto 0);
    signal tb_i_task_id : std_logic_vector(5 downto 0);

    signal tb_o_mem_addr, exc_o_mem_addr, init_o_mem_addr : std_logic_vector(15 downto 0);
    signal tb_o_mem_data, exc_o_mem_data, init_o_mem_data : std_logic_vector(7 downto 0);
    signal tb_i_mem_data : std_logic_vector(7 downto 0);
    signal tb_o_mem_we, tb_o_mem_en, exc_o_mem_we, exc_o_mem_en, init_o_mem_we, init_o_mem_en : std_logic;

    type ram_type is array (65535 downto 0) of std_logic_vector(7 downto 0);
    signal RAM : ram_type := (OTHERS => "00000000");

    signal memory_control : std_logic := '0';

    component project_reti_logiche is
        port (
        i_clk   : in std_logic;
        i_rst   : in std_logic;
        i_start     	: in std_logic;
        i_task_id   	: in std_logic_vector(5 downto 0);
        i_task_priority : in std_logic_vector(1 downto 0);
        i_op            : in std_logic_vector(1 downto 0);
        o_done     : out std_logic;
        o_task_id  : out std_logic_vector(5 downto 0);
        o_mem_addr : out std_logic_vector(15 downto 0);
        i_mem_data : in std_logic_vector(7 downto 0);
        o_mem_data : out std_logic_vector(7 downto 0);
        o_mem_we   : out std_logic;
        o_mem_en   : out std_logic
        );
    end component project_reti_logiche;

begin
    UUT : project_reti_logiche
    port map(
                i_clk   => tb_clk,
                i_rst   => tb_rst,
                i_start => tb_start,
                i_task_id   => tb_i_task_id,
                i_task_priority => tb_task_priority,
                i_op => tb_op,

                o_done => tb_done,
                o_task_id => tb_o_task_id,

                o_mem_addr => exc_o_mem_addr,
                i_mem_data => tb_i_mem_data,
                o_mem_data => exc_o_mem_data,
                o_mem_we   => exc_o_mem_we,
                o_mem_en   => exc_o_mem_en
    );

    -- Clock generation
    tb_clk <= not tb_clk after CLOCK_PERIOD/2;

    -- Process related to the memory
    MEM : process (tb_clk)
    begin
        if tb_clk'event and tb_clk = '1' then
            if tb_o_mem_en = '1' then
                if tb_o_mem_we = '1' then
                    RAM(to_integer(unsigned(tb_o_mem_addr))) <= tb_o_mem_data after 1 ns;
                    tb_i_mem_data <= tb_o_mem_data after 1 ns;
                else
                    tb_i_mem_data <= RAM(to_integer(unsigned(tb_o_mem_addr))) after 1 ns;
                end if;
            end if;
        end if;
    end process;

    memory_signal_swapper : process(memory_control, init_o_mem_addr, init_o_mem_data,
                                    init_o_mem_en,  init_o_mem_we,   exc_o_mem_addr,
                                    exc_o_mem_data, exc_o_mem_en, exc_o_mem_we)
    begin
        -- This is necessary for the testbench to work: we swap the memory
        -- signals from the component to the testbench when needed.
        
        tb_o_mem_addr <= init_o_mem_addr;
        tb_o_mem_data <= init_o_mem_data;
        tb_o_mem_en   <= init_o_mem_en;
        tb_o_mem_we   <= init_o_mem_we;
        
        if memory_control = '1' then
            tb_o_mem_addr <= exc_o_mem_addr;
            tb_o_mem_data <= exc_o_mem_data;
            tb_o_mem_en   <= exc_o_mem_en;
            tb_o_mem_we   <= exc_o_mem_we;
        end if;
    end process;

    -- This process provides the correct scenario on the signal controlled by the TB
    create_scenario : process
    begin
        wait for 50 ns;

        -- Signal initialization and reset of the component
        tb_start <= '0';
        tb_rst <= '1';

        -- Wait some time for the component to reset...
        wait for 100 ns;
        
        --assert tb_done = '1' report "TEST FALLITO o_done !=1 during reset" severity failure;
	    assert (tb_done = '1') or (tb_done = '0' and RAM(0) = "00000000")
                report "TEST FALLITO CONDIZIONE POST RESET NON VALIDA TB_DONE=" & std_logic'image(tb_done) &" RAM(0)=" & integer'image(to_integer(unsigned(RAM(0)))) severity failure;
    
        tb_rst <= '0';
        memory_control <= '1';  -- Memory controlled by the component
        
        wait until falling_edge(tb_done);
        
        assert RAM(0) = "00000000" report "TEST FALLITO @ OFFSET=0 expected=0 actual=" & integer'image(to_integer(unsigned(RAM(0)))) severity failure;

        wait until falling_edge(tb_clk);

        tb_op <= "10";
        tb_i_task_id <= "111111";
        tb_task_priority <= "00";
        tb_start <= '1';
        
        wait until rising_edge(tb_done);
        tb_start <= '0';
        wait until falling_edge(tb_done);
        wait until falling_edge(tb_clk);

        tb_op <= "01";
        tb_i_task_id <= "000000";
        tb_task_priority <= "00";
        tb_start <= '1';

        wait for 35 ns; 
        tb_rst <= '1'; 
        wait for 20 ns;

 
        tb_op <= "10";
        tb_i_task_id <= "001100";
        tb_task_priority <= "01";
        tb_start <= '1';

        wait for 120 ns;

        assert (tb_done = '1') or (tb_done = '0' and RAM(0) = "00000000")
            report "TEST FALLITO MODULO HA ESEGUITO OPERAZIONE IN RESET TB_DONE=" & std_logic'image(tb_done) &" RAM(0)=" & integer'image(to_integer(unsigned(RAM(0)))) severity failure;
    
        tb_rst <= '0';
        tb_start <= '0';

        wait until falling_edge(tb_done);
        
        assert RAM(0) = "00000000" report "TEST FALLITO LISTA NON VUOTA RAM(0)=" & integer'image(to_integer(unsigned(RAM(0)))) severity failure;
        
        wait until falling_edge(tb_clk);

        tb_op <= "10";
        tb_i_task_id <= "010101";
        tb_task_priority <= "11";
        tb_start <= '1';

        wait until rising_edge(tb_done);
        tb_start <= '0';
        wait until falling_edge(tb_done);
        wait until falling_edge(tb_clk);

        assert RAM(0) = "00000001" report "TEST FALLITO IL MODULO NON E' RIPARTITO ERRORE CONTATORE RAM(0)=" & integer'image(to_integer(unsigned(RAM(0)))) severity failure;
        assert RAM(1) = "01010111" report "TEST FALLITO IL MODULO NON E' RIPARTITO ERRORE TASK RAM(1)=" & integer'image(to_integer(unsigned(RAM(1)))) severity failure;

        assert false report "Simulation Ended! TEST PASSATO (RESET)" severity failure;
    end process;

end architecture;