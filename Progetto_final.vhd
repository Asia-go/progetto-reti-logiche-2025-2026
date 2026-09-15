library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity project_reti_logiche is
port (
    i_clk : in std_logic;
    i_rst : in std_logic;
    i_start : in std_logic;
    i_task_id : in std_logic_vector(5 downto 0);
    i_task_priority : in std_logic_vector(1 downto 0);
    i_op : in std_logic_vector(1 downto 0);
    o_done : out std_logic;
    o_task_id : out std_logic_vector(5 downto 0);
    o_mem_addr: out std_logic_vector(15 downto 0);
    i_mem_data: in std_logic_vector(7 downto 0);
    o_mem_data: out std_logic_vector(7 downto 0);
    o_mem_we : out std_logic;
    o_mem_en : out std_logic
);
end project_reti_logiche;

architecture Behavioural of project_reti_logiche is
    type state_type is (
        RESET, 
        WAIT_RESET,
        IDLE, 
        START_OPERATION, 
        WAIT_RAM, 
        WAIT_TASK, 
        GET_COUNTER, 
        READ_INDEX, 
        DECREASE_PRIORITY, 
        FIRST_TASK, 
        REMOVE_TASK,       
        NEXT_TASK,      
        PUSH_UP,        
        UPDATE_COUNTER,   
        LAST_TASK,        
        PREVIOUS_TASK,       
        PUSH_DOWN,      
        ADD_TASK,       
        DONE        
    );
    -- Segnali a supporto dell'elaborazione
    signal current_state : state_type;     
    signal counter, index : std_logic_vector(7 downto 0);
    signal current_addr : std_logic_vector(15 downto 0);
    
begin

    -- Unico processo della macchina per gestire sincronia
    process (i_clk, i_rst)  
    begin 
        if (i_rst = '1') then
        
            -- Inizializzazioni dovute al reset
            o_done <= '1';            
            o_mem_we <= '0'; 
            o_mem_en <= '0';
            o_task_id <= (others => '0');
            current_state <= RESET;       
                           
        elsif rising_edge(i_clk) then
                          
            -- Inizializzazioni di default per ogni ciclo di clock
            o_mem_we <= '0';
            o_mem_en <= '0';
            o_done <= '0';          
              
            case current_state is

                -- Stato di reset
                when RESET =>                  
                    o_mem_addr <= (others => '0');
                    o_mem_data <= (others => '0');
                    o_mem_we <= '1';
                    o_mem_en <= '1'; 
                    o_done <= '1';                                
                    current_state <= WAIT_RESET;
                    
                -- Stato di attesa per scrittura in memoria del reset
                when WAIT_RESET =>
                    o_done <= '1';
                    current_state <= IDLE;
                    
                -- Stato di attesa inizio operazioni
                when IDLE =>          
                    o_task_id <= (others => '0');
                    o_mem_addr <= (others => '0');
                    o_mem_data <=  (others => '0');                 
                    
                    if (i_start = '1') then 
                        current_state <= START_OPERATION;
                    else 
                        current_state <= IDLE;    
                    end if;
                    
                -- Stato di gestione operazioni 
                when START_OPERATION =>
                
                    -- Gestione 4 operazioni 
                    if (i_op = "00") then    
                        o_mem_en <= '1';                       
                        o_mem_addr <= (others => '0');                                                                               
                        current_state <= WAIT_RAM; 
                                   
                    elsif (i_op = "01") then 
                        o_mem_en <= '1';                       
                        o_mem_addr <= (others => '0');                                                                               
                        current_state <= WAIT_RAM;                     
                                              
                    elsif (i_op = "10") then
                        if (i_task_id = "000000") then 
                            current_state <= DONE;
                        else
                            o_mem_en <= '1';                       
                            o_mem_addr <= (others => '0');                   
                            current_state <= WAIT_RAM; 
                        end if; 
                                      
                    elsif (i_op = "11") then     
                        o_mem_addr <= (others => '0');
                        o_mem_data <= (others => '0');
                        o_mem_we <= '1';
                        o_mem_en <= '1';    
                        current_state <= DONE;                                                       
                    end if;                                           
                
                -- Stato di attesa lettura ram
                when WAIT_RAM =>
                    current_state <= GET_COUNTER; 
                    
                -- stato di attesa lettura task
                when WAIT_TASK =>
                    if (i_op = "00") then
                        current_state <= DECREASE_PRIORITY;
                    elsif (i_op = "10") then
                        current_state <= PUSH_DOWN; 
                    end if;                   
                    
                    if (i_op = "01" and current_addr = x"0001") then
                        current_state <= REMOVE_TASK;
                    elsif (i_op = "01" and current_addr /= x"0001") then
                        current_state <= PUSH_UP;   
                    end if;                                                                    
            
                -- stato per ottenere il numero di task presenti in lista 
                when GET_COUNTER =>  
                    if (i_op = "00") then
                        index <= i_mem_data;
                        current_state <= READ_INDEX;  
                    elsif (i_op = "01") then
                        counter <= i_mem_data; 
                        current_state <= FIRST_TASK;                                      
                    elsif (i_op = "10") then 
                        counter <= i_mem_data;
                        current_state <= UPDATE_COUNTER;
                    end if;   
                
                -- stato di operazione 00: lettura indice attuale
                when READ_INDEX =>
                    if (index = "00000000") then
                        current_state <= DONE;   
                    else              
                        o_mem_en <= '1';
                        o_mem_addr <= "00000000" & index;
                        current_state <= WAIT_TASK;
                    end if;
                
                -- Stato di operazione 00: decremento priorità
                when DECREASE_PRIORITY =>
                    o_mem_we <= '1';
                    o_mem_en <= '1';
                    if (i_mem_data(1 downto 0) = "00") then 
                        o_mem_data <= i_mem_data(7 downto 2) & "01";
                    elsif (i_mem_data(1 downto 0) = "01") then   
                        o_mem_data <= i_mem_data(7 downto 2) & "10";
                    elsif (i_mem_data(1 downto 0) = "10") then 
                        o_mem_data <= i_mem_data(7 downto 2) & "11"; 
                    elsif (i_mem_data(1 downto 0) = "11") then 
                        o_mem_data <= i_mem_data;  
                    end if;                                                                             
                    index <= std_logic_vector(unsigned(index) - 1);
                    current_state <= READ_INDEX;
                
                -- Stato di operazione 01: lettura primo task (da rimuovere)
                when FIRST_TASK =>
                    if (counter = "00000000") then
                        o_task_id <= (others => '0');
                        current_state <= DONE;
                    else 
                        o_mem_en <= '1';
                        o_mem_addr <= (0 => '1', others => '0');
                        current_addr <= (0 => '1', others => '0');
                        current_state <= WAIT_TASK;   
                    end if;                   
                        
                -- Stato di operazione 01: rimozione primo task in lista
                when REMOVE_TASK =>
                    o_mem_we <= '1'; 
                    o_mem_en <= '1';                    
                    o_task_id <= i_mem_data(7 downto 2);
                    o_mem_data <= (others => '0');
                    index <= "00000010"; -- Secondo indirizzo di memoria per completare lo spostamento dei task
                    current_state <= NEXT_TASK; 
                
                -- Stato di operazione 01: lettura task successivo o azzeramento dell'ultimo         
                when NEXT_TASK =>
                    if (unsigned(index) <= unsigned(counter)) then
                        o_mem_en <= '1';
                        o_mem_addr <= "00000000" & index;
                        current_addr <= "00000000" & index;
                        current_state <= WAIT_TASK;
                    else 
                        o_mem_we <= '1';
                        o_mem_en <= '1';
                        o_mem_addr <= (others => '0');
                        o_mem_data <= std_logic_vector(unsigned(counter)-1);
                        current_state <= DONE;  
                    end if;                          
                
                -- Stato di operazione 01: spostamento di una posizione in alto del task attuale                            
                when PUSH_UP =>
                    o_mem_we <= '1';
                    o_mem_en <= '1';
                    o_mem_data <= i_mem_data; 
                    o_mem_addr <= "00000000" & std_logic_vector(unsigned(index)-1);
                    index <= std_logic_vector(unsigned(index)+1);
                    current_state <= NEXT_TASK;
                
                -- Stato di operazione 10: aggiornamento del contatore per l'aggiunta del nuovo task                                                                       
                when UPDATE_COUNTER =>
                    o_mem_we <= '1';
                    o_mem_en <= '1';
                    counter <=  std_logic_vector(unsigned(counter)+1);
                    index <= std_logic_vector(unsigned(counter)+1);
                    o_mem_data <=  std_logic_vector(unsigned(counter)+1);
                    o_mem_addr <= (others => '0');                 
                    current_state <= LAST_TASK;
                
                -- Stato di operazione 10: lettura del valore dell'ultimo task
                when LAST_TASK => 
                    if (counter = "00000001") then  -- lista precedentemente vuota: task viene inserito in prima posizione
                        index <= counter; 
                        current_state <= ADD_TASK;
                    elsif (i_task_priority = "11") then -- task con priorità minima: viene inserito in ultima posizione
                        current_state <= ADD_TASK;
                    else
                        o_mem_en <= '1';
                        o_mem_addr <= "00000000" & std_logic_vector(unsigned(index)-1);
                        current_state <= WAIT_TASK;   
                    end if;                            
            
                -- Stato di operazione 10: lettura del task precedente
                when PREVIOUS_TASK =>
                    o_mem_en <= '1';
                    o_mem_addr <= "00000000" & std_logic_vector(unsigned(index)-1);
                    current_state <= WAIT_TASK;
            
                -- Stato di operazione 10: spostamento di una posizione in basso del task attuale    
                when PUSH_DOWN => 
                    if (unsigned(i_mem_data(1 downto 0)) > unsigned(i_task_priority)) then 
                        o_mem_we <= '1';
                        o_mem_en <= '1';
                        o_mem_addr <= "00000000" & index; 
                        o_mem_data <= i_mem_data;
                        if (index = "00000010") then
                            index <= "00000001"; -- fine scorrimento: task viene inserito in prima posizione
                            current_state <= ADD_TASK;                            
                        else 
                            index <= std_logic_vector(unsigned(index)-1);
                            current_state <= PREVIOUS_TASK;
                        end if;                       
                    else 
                        current_state <= ADD_TASK;
                    end if;
               
                -- Stato di operazione 10: aggiunta del task in lista     
                when ADD_TASK =>
                    o_mem_we <= '1';
                    o_mem_en <= '1';
                    o_mem_addr <= "00000000" & index;
                    o_mem_data <= i_task_id & i_task_priority;
                    current_state <= DONE;
            
                -- Stato di fine operazioni
                when DONE =>  
                    o_done <= '1';             
            
                    if (i_start = '0') then 
                        current_state <= IDLE;    
                    else 
                        current_state <= DONE;                        
                    end if;
            end case;  
        end if;                                                    
    end process;
end Behavioural;