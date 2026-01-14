function pleasure_data = get_continuous_pleasure_rating(audio_data, sample_rate, window, windowRect, volume, stop_time)
% GET_CONTINUOUS_PLEASURE_RATING - Continuous pleasure rating with mouse slider
%
% Displays a minimal horizontal slider (1-5 scale) while audio plays.
% Participant moves mouse to rate pleasure continuously.
% Data is sampled every 1 second.
%
% Inputs:
%   audio_data   - Audio waveform (mono)
%   sample_rate  - Audio sample rate (Hz)
%   window       - PTB window pointer
%   windowRect   - Screen rectangle [0 0 width height]
%   volume       - Audio volume 0-1 (default: 0.5)
%   stop_time    - Time to stop audio (default: full audio duration)
%
% Output:
%   pleasure_data - Struct with fields:
%                   .ratings    - Array of pleasure values (1-5)
%                   .timestamps - Array of timestamps (seconds from start)

    % Get screen dimensions
    screenWidth = windowRect(3);
    screenHeight = windowRect(4);
    centerX = screenWidth / 2;
    centerY = screenHeight / 2;
    
    % Minimal slider parameters
    sliderWidth = screenWidth * 0.5;
    sliderHeight = 8;
    sliderLeft = centerX - sliderWidth/2;
    sliderRight = centerX + sliderWidth/2;
    sliderY = centerY;
    
    % Colors - minimal black and white design
    white = [255 255 255];
    black = [0 0 0];
    gray = [150 150 150];
    
    % Calculate song duration from audio file
    full_audio_duration = length(audio_data) / sample_rate;
    
    % Use stop_time if provided, otherwise use full audio duration
    if nargin < 6 || isempty(stop_time)
        song_duration = full_audio_duration;
    else
        song_duration = min(stop_time, full_audio_duration);
    end
    
    % Initialize data storage
    pleasure_data.ratings = [];
    pleasure_data.timestamps = [];
    
    % Sampling interval
    sample_interval = 1.0;  % 1 second
    last_sample_time = -sample_interval;  % Force immediate first sample
    
    % Default volume if not specified
    if nargin < 5 || isempty(volume)
        volume = 0.5;
    end
    
    % Use PsychPortAudio for reliable playback
    InitializePsychSound(1);
    pahandle = PsychPortAudio('Open', [], 1, 1, sample_rate, 1);
    PsychPortAudio('Volume', pahandle, volume);
    PsychPortAudio('FillBuffer', pahandle, audio_data');
    
    % Set mouse to center of slider
    SetMouse(centerX, sliderY, window);
    
    % Start audio
    PsychPortAudio('Start', pahandle, 1, 0, 1);
    start_time = GetSecs;
    
    KbName('UnifyKeyNames');
    escapeKey = KbName('ESCAPE');
    
    % Main loop - runs for song duration
    while (GetSecs - start_time) < song_duration
        current_time = GetSecs - start_time;
        
        % Get mouse position
        [mouseX, ~] = GetMouse(window);
        
        % Clamp mouse position to slider bounds
        mouseX = max(sliderLeft, min(sliderRight, mouseX));
        
        % Calculate pleasure value (1-5)
        normalized_pos = (mouseX - sliderLeft) / sliderWidth;
        pleasure_value = 1 + normalized_pos * 4;  % Maps to 1-5
        
        % Sample data every 1 second
        if current_time - last_sample_time >= sample_interval
            pleasure_data.ratings(end+1) = pleasure_value;
            pleasure_data.timestamps(end+1) = current_time;
            last_sample_time = current_time;
        end
        
        % Draw minimal background
        Screen('FillRect', window, white);
        
        % Draw minimal slider track
        sliderRect = [sliderLeft, sliderY - sliderHeight/2, sliderRight, sliderY + sliderHeight/2];
        Screen('FillRect', window, gray, sliderRect);
        
        % Draw minimal tick marks and numbers
        Screen('TextSize', window, 20);
        for i = 1:5
            tickX = sliderLeft + (i-1) * sliderWidth / 4;
            Screen('DrawLine', window, black, tickX, sliderY - 15, tickX, sliderY + 15, 2);
            DrawFormattedText(window, num2str(i), tickX - 5, sliderY + 35, black);
        end
        
        % Draw extreme labels explaining what the ends represent
        Screen('TextSize', window, 18);
        DrawFormattedText(window, reverse_hebrew('מעט הנאה'), sliderLeft - 40, sliderY - 50, gray);
        DrawFormattedText(window, reverse_hebrew('הנאה רבה'), sliderRight - 60, sliderY - 50, gray);
        
        % Draw minimal handle (small circle)
        handleRadius = 12;
        handleRect = [mouseX - handleRadius, sliderY - handleRadius, ...
                      mouseX + handleRadius, sliderY + handleRadius];
        Screen('FillOval', window, black, handleRect);
        
        % Flip to screen
        Screen('Flip', window);
        
        % Check for escape key
        [~, ~, keyCode] = KbCheck;
        if keyCode(escapeKey)
            break;
        end
        
        WaitSecs(0.016);  % ~60 fps
    end
    
    % Final sample
    pleasure_data.ratings(end+1) = pleasure_value;
    pleasure_data.timestamps(end+1) = current_time;
    
    % Stop and close audio
    PsychPortAudio('Stop', pahandle);
    PsychPortAudio('Close', pahandle);
end
