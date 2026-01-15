function show_ptb_fixation(window, windowRect, duration)
% SHOW_PTB_FIXATION - Display fixation cross on PTB screen
%
% Inputs:
%   window       - PTB window pointer
%   windowRect   - Screen rectangle
%   duration     - How long to show fixation (seconds). If 0, just draw without waiting.

    if nargin < 3
        duration = 0;
    end
    
    % Get screen center
    centerX = windowRect(3) / 2;
    centerY = windowRect(4) / 2;
    
    % Fixation cross parameters
    crossLength = 40;
    crossWidth = 6;
    
    % Colors
    white = [255 255 255];
    black = [0 0 0];
    
    % Clear screen
    Screen('FillRect', window, white);
    
    % Draw fixation cross
    Screen('DrawLine', window, black, ...
        centerX - crossLength, centerY, ...
        centerX + crossLength, centerY, crossWidth);
    Screen('DrawLine', window, black, ...
        centerX, centerY - crossLength, ...
        centerX, centerY + crossLength, crossWidth);
    
    % Flip to screen
    Screen('Flip', window);
    
    % Wait if duration specified (with ESC abort option)
    if duration > 0
        KbName('UnifyKeyNames');
        escapeKey = KbName('ESCAPE');
        
        start_time = GetSecs;
        while (GetSecs - start_time) < duration
            [~, ~, keyCode] = KbCheck(-1);
            if keyCode(escapeKey)
                % Cleanup and abort
                ShowCursor;
                sca;  % Close all PTB screens
                error('Experiment aborted by user (ESC pressed)');
            end
            WaitSecs(0.01);
        end
    end
end

