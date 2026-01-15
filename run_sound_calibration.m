function volume = run_sound_calibration(window, windowRect, dirs)
% RUN_SOUND_CALIBRATION - Sound calibration procedure
%
% Allows participant to adjust volume using a slider.
% Starts at 50% volume. Plays a sample stimulus for calibration.
%
% Inputs:
%   window      - PTB window pointer
%   windowRect  - Screen rectangle
%   dirs        - Directory paths struct
%
% Output:
%   volume      - Final volume level (0-1)

    %% === INSTRUCTIONS ===
    instructions = [...
        'לפני שנתחיל, יש לכוון את עוצמת הצליל לעוצמה הנוחה לך.\n\n' ...
        'כעת תשמעו קטע מוזיקה לדוגמה.\n' ...
        'השתמשו בעכבר כדי לכוון את עוצמת הצליל לרמה נוחה.\n\n' ...
        'הזיזו שמאלה להפחתת עוצמה.\n' ...
        'הזיזו ימינה להגברת עוצמה.'];
    
    show_ptb_text(window, windowRect, instructions, true, 32);
    
    %% === LOAD CALIBRATION STIMULUS ===
    % Try to find a stimulus file for calibration
    stim_files = dir(fullfile(dirs.Calibration_stimuli, '*.wav'));
    if isempty(stim_files)
        warning('No stimuli found for calibration');
        volume = 0.5;
        return;
    end
    
    % Use first stimulus for calibration
    calib_path = fullfile(stim_files(1).folder, stim_files(1).name);
    [audio_data, sample_rate] = audioread(calib_path);
    if size(audio_data, 2) > 1
        audio_data = audio_data(:, 1);
    end
    
    % Limit to 15 seconds for calibration
    max_samples = 15 * sample_rate;
    if length(audio_data) > max_samples
        audio_data = audio_data(1:max_samples);
    end
    
    %% === SETUP ===
    screenWidth = windowRect(3);
    screenHeight = windowRect(4);
    centerX = screenWidth / 2;
    centerY = screenHeight / 2;
    
    % Slider parameters
    sliderWidth = screenWidth * 0.5;
    sliderHeight = 8;
    sliderLeft = centerX - sliderWidth/2;
    sliderRight = centerX + sliderWidth/2;
    sliderY = centerY + 50;
    
    % Colors
    white = [255 255 255];
    black = [0 0 0];
    gray = [150 150 150];
    
    % Start at 50% volume
    volume = 0.5;
    mouseX = centerX;  % Center of slider = 50%
    
    %% === INITIALIZE AUDIO ===
    InitializePsychSound(1);
    pahandle = PsychPortAudio('Open', [], 1, 1, sample_rate, 1);
    
    % Set initial volume
    PsychPortAudio('Volume', pahandle, volume);
    PsychPortAudio('FillBuffer', pahandle, audio_data');
    
    % Set mouse to center (50%)
    SetMouse(centerX, sliderY, window);
    
    KbName('UnifyKeyNames');
    spaceKey = KbName('space');
    
    %% === WAIT FOR USER TO START CALIBRATION ===
    show_ptb_text(window, windowRect, 'יש ללחוץ על מקש הרווח בשביל להתחיל את הכיול', true, 40);
    
    % Start looped playback AFTER user presses space (so audio starts with calibration)
    PsychPortAudio('Start', pahandle, 0, 0, 1);  % 0 = infinite loop
    
    calibrating = true;
    while calibrating
        % Get mouse position
        [mouseX, ~] = GetMouse(window);
        
        % Clamp to slider bounds
        mouseX = max(sliderLeft, min(sliderRight, mouseX));
        
        % Calculate volume (0-1)
        volume = (mouseX - sliderLeft) / sliderWidth;
        
        % Update audio volume
        PsychPortAudio('Volume', pahandle, volume);
        
        % Draw screen
        Screen('FillRect', window, white);
        
        % Title
        Screen('TextSize', window, 36);
        DrawFormattedText(window, reverse_hebrew('כוונו את העוצמה'), 'center', centerY - 150, black);
        
        % Instructions
        Screen('TextSize', window, 24);
        DrawFormattedText(window, reverse_hebrew('הזיזו את העכבר לכיוון. לחצו רווח כשתסיימו.'), ...
            'center', centerY - 80, gray);
        
        % Draw slider track
        sliderRect = [sliderLeft, sliderY - sliderHeight/2, sliderRight, sliderY + sliderHeight/2];
        Screen('FillRect', window, gray, sliderRect);
        
        % Draw volume level labels
        Screen('TextSize', window, 20);
        DrawFormattedText(window, '0%', sliderLeft - 30, sliderY + 30, black);
        DrawFormattedText(window, '50%', centerX - 15, sliderY + 30, black);
        DrawFormattedText(window, '100%', sliderRight - 10, sliderY + 30, black);
        
        % Draw extreme labels explaining what the ends represent
        Screen('TextSize', window, 18);
        DrawFormattedText(window, reverse_hebrew('עוצמה נמוכה'), sliderLeft - 30, sliderY - 50, gray);
        DrawFormattedText(window, reverse_hebrew('עוצמה גבוהה'), sliderRight - 50, sliderY - 50, gray);
        
        % Draw tick marks
        for i = 0:4
            tickX = sliderLeft + i * sliderWidth / 4;
            Screen('DrawLine', window, black, tickX, sliderY - 12, tickX, sliderY + 12, 2);
        end
        
        % Draw filled portion
        filledRect = [sliderLeft, sliderY - sliderHeight/2, mouseX, sliderY + sliderHeight/2];
        Screen('FillRect', window, [100 150 200], filledRect);
        
        % Draw handle
        handleRadius = 15;
        handleRect = [mouseX - handleRadius, sliderY - handleRadius, ...
                      mouseX + handleRadius, sliderY + handleRadius];
        Screen('FillOval', window, black, handleRect);
        
        % Show current volume percentage
        Screen('TextSize', window, 48);
        volumeStr = sprintf('%d%%', round(volume * 100));
        DrawFormattedText(window, volumeStr, 'center', sliderY - 80, [100 150 200]);
        
        % Bottom instruction
        Screen('TextSize', window, 24);
        DrawFormattedText(window, reverse_hebrew('לחצו רווח כאשר העוצמה נוחה לכם'), ...
            'center', screenHeight - 80, gray);
        
        Screen('Flip', window);
        
        % Check for spacebar to confirm
        [keyDown, ~, keyCode] = KbCheck(-1);
        if keyDown && keyCode(spaceKey)
            calibrating = false;
        end
        
        WaitSecs(0.016);
    end
    
    %% === CLEANUP ===
    PsychPortAudio('Stop', pahandle);
    PsychPortAudio('Close', pahandle);
    
    % Confirmation - wait for spacebar
    Screen('FillRect', window, white);
    Screen('TextSize', window, 36);
    DrawFormattedText(window, reverse_hebrew(sprintf('העוצמה נקבעה ל %d%%', round(volume * 100))), ...
        'center', 'center', black);
    
    % Add instruction to press space
    Screen('TextSize', window, 24);
    DrawFormattedText(window, reverse_hebrew('יש ללחוץ על מקש הרווח בשביל להמשיך'), ...
        'center', screenHeight - 80, gray);
    
    Screen('Flip', window);
    
    % Wait for any key press
    ListenChar(2);  % Capture keyboard for PTB
    FlushEvents('keyDown');
    while ~KbCheck
        WaitSecs(0.01);
    end
    while KbCheck
        WaitSecs(0.01);
    end
    ListenChar(0);  % Release keyboard
    WaitSecs(0.1);
    fprintf('Calibration complete. Volume: %.0f%%\n', volume * 100);
end

