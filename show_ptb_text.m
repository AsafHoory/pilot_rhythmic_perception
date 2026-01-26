function show_ptb_text(window, windowRect, text_content, wait_for_key, font_size, text_color, bg_color)
% SHOW_PTB_TEXT - Display text on PTB screen
%
% Inputs:
%   window       - PTB window pointer
%   windowRect   - Screen rectangle
%   text_content - Text string to display (can include newlines with \n)
%   wait_for_key - If true, wait for spacebar to continue (default: true)
%   font_size    - Font size (default: 36)
%   text_color   - Text color [R G B] (default: black)
%   bg_color     - Background color [R G B] (default: white)

    % Default values
    if nargin < 4 || isempty(wait_for_key)
        wait_for_key = true;
    end
    if nargin < 5 || isempty(font_size)
        font_size = 36;
    end
    if nargin < 6 || isempty(text_color)
        text_color = [0 0 0];  % Black
    end
    if nargin < 7 || isempty(bg_color)
        bg_color = [255 255 255];  % White
    end
    
    % Get screen dimensions
    screenHeight = windowRect(4);
    
    % Clear screen with background color
    Screen('FillRect', window, bg_color);
    
    % Set text properties
    Screen('TextSize', window, font_size);
    Screen('TextFont', window, 'Arial');
    
    % Reverse Hebrew text for correct display
    reversed_text = reverse_hebrew(text_content);
    
    % Draw centered text with increased line spacing (1.5x default)
    DrawFormattedText(window, reversed_text, 'center', 'center', text_color, [], [], [], 1.5);
    
    % Add instruction at the BOTTOM of the screen (in Hebrew, reversed)
    if wait_for_key
        Screen('TextSize', window, 24);
        DrawFormattedText(window, reverse_hebrew('לחצו על רווח כדי להמשיך...'), ...
            'center', screenHeight - 60, [128 128 128]);
    end
    
    % Flip to screen
    Screen('Flip', window);
    
    % Wait for SPACEBAR only (with ESC abort option)
    if wait_for_key
        KbName('UnifyKeyNames');
        spaceKey = KbName('space');
        escapeKey = KbName('ESCAPE');
        
        % Capture keyboard for PTB (important for debug mode!)
        ListenChar(2);  % Suppress keyboard to MATLAB, capture for PTB
        
        pressed = false;
        while ~pressed
            [keyIsDown, ~, keyCode] = KbCheck(-1);
            if keyIsDown
                if keyCode(spaceKey)
                    pressed = true;
                elseif keyCode(escapeKey)
                    % Cleanup and abort
                    ListenChar(0);
                    ShowCursor;
                    sca;  % Close all PTB screens
                    error('Experiment aborted by user (ESC pressed)');
                end
            end
            WaitSecs(0.01);
        end
        
        % Wait for release
        while KbCheck
            WaitSecs(0.01);
        end
        
        ListenChar(0);  % Release keyboard back to MATLAB
        WaitSecs(0.1);
    end
end

