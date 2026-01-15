function pleasure_data = get_discrete_pleasure_rating_custom(audio_data, sample_rate, window, windowRect, volume, custom_rating_times, song_duration, bpm)
% GET_DISCRETE_PLEASURE_RATING_CUSTOM - Discrete rating with custom timing
%
% Same as get_discrete_pleasure_rating but uses custom rating times instead
% of calculating from BPM and beats. Used for tempo-changing stimuli.
%
% Inputs:
%   audio_data          - Audio waveform (mono)
%   sample_rate         - Audio sample rate (Hz)
%   window              - PTB window pointer
%   windowRect          - Screen rectangle
%   volume              - Audio volume 0-1
%   custom_rating_times - Array of times (seconds) when to show rating prompts
%   song_duration       - Total duration to play (seconds)
%   bpm                 - Beats per minute (for metronome generation)
%
% Output:
%   pleasure_data - Struct with ratings, timestamps, response_times

    % Get screen dimensions
    screenWidth = windowRect(3);
    screenHeight = windowRect(4);
    centerX = screenWidth / 2;
    centerY = screenHeight / 2;
    
    % Colors
    white = [255 255 255];
    black = [0 0 0];
    gray = [100 100 100];
    
    % Generate metronome audio
    [metronome_audio, metronome_duration] = generate_metronome_audio(bpm, 8, sample_rate);
    
    % Rating times from input (shifted by metronome duration)
    rating_times = custom_rating_times + metronome_duration;
    num_ratings = length(rating_times);
    
    fprintf('Custom rating: %d prompts at times: ', num_ratings);
    fprintf('%.2fs ', rating_times);
    fprintf('(duration: %.2fs)\n', song_duration);
    
    % Initialize data storage
    pleasure_data.ratings = [];
    pleasure_data.timestamps = [];
    pleasure_data.response_times = [];
    pleasure_data.metronome_duration = metronome_duration;  % Store for data analysis
    
    ratings_collected = false(1, num_ratings);
    
    % Rating prompt text (Hebrew)
    rating_prompt_line1 = 'דרג את ההנאה שלך (1-5)';
    rating_prompt_line2 = '1 = מוסיקה כלל לא נעימה';
    rating_prompt_line3 = '5 = מוסיקה נעימה מאוד';
    
    % Setup keyboard
    KbName('UnifyKeyNames');
    escapeKey = KbName('ESCAPE');
    key1 = KbName('1!');
    key2 = KbName('2@');
    key3 = KbName('3#');
    key4 = KbName('4$');
    key5 = KbName('5%');
    
    % Initialize audio
    InitializePsychSound(1);
    pahandle = PsychPortAudio('Open', [], 1, 1, sample_rate, 1);
    PsychPortAudio('Volume', pahandle, volume);
    
    % Concatenate metronome and song audio
    combined_audio = [metronome_audio; audio_data(:)];
    PsychPortAudio('FillBuffer', pahandle, combined_audio');
    
    % Start audio
    PsychPortAudio('Start', pahandle, 1, 0, 1);
    start_time = GetSecs;
    
    % State variables
    showing_rating_prompt = false;
    current_rating_idx = 0;
    prompt_start_time = 0;
    rating_timeout = 3.0;
    
    % Main loop - runs for metronome + song duration
    total_duration = metronome_duration + song_duration;
    while (GetSecs - start_time) < total_duration
        current_time = GetSecs - start_time;
        
        % Check if we should show a rating prompt
        if ~showing_rating_prompt
            for r = 1:num_ratings
                if ~ratings_collected(r) && current_time >= rating_times(r)
                    showing_rating_prompt = true;
                    current_rating_idx = r;
                    prompt_start_time = GetSecs;
                    fprintf('Showing rating prompt %d at time %.2f\n', r, current_time);
                    break;
                end
            end
        end
        
        % Draw screen
        Screen('FillRect', window, white);
        
        if showing_rating_prompt
            % Show rating prompt
            Screen('TextSize', window, 40);
            DrawFormattedText(window, reverse_hebrew(rating_prompt_line1), 'center', centerY - 80, black);
            
            Screen('TextSize', window, 28);
            DrawFormattedText(window, reverse_hebrew(rating_prompt_line2), 'center', centerY - 20, gray);
            DrawFormattedText(window, reverse_hebrew(rating_prompt_line3), 'center', centerY + 20, gray);
            
            Screen('TextSize', window, 50);
            DrawFormattedText(window, '1    2    3    4    5', 'center', centerY + 100, black);
            
            % Check for keyboard response
            [keyIsDown, ~, keyCode] = KbCheck(-1);
            
            rating_value = 0;
            if keyIsDown
                if keyCode(key1)
                    rating_value = 1;
                elseif keyCode(key2)
                    rating_value = 2;
                elseif keyCode(key3)
                    rating_value = 3;
                elseif keyCode(key4)
                    rating_value = 4;
                elseif keyCode(key5)
                    rating_value = 5;
                elseif keyCode(escapeKey)
                    ShowCursor;
                    sca;  % Close PsychToolbox window
                    error('User aborted experiment (ESC pressed)');
                end
            end
            
            response_time = GetSecs - prompt_start_time;
            if rating_value > 0
                % Record rating
                pleasure_data.ratings(end+1) = rating_value;
                % Store timestamp relative to MUSIC START (subtract metronome duration)
                pleasure_data.timestamps(end+1) = rating_times(current_rating_idx) - metronome_duration;
                pleasure_data.response_times(end+1) = response_time;
                
                ratings_collected(current_rating_idx) = true;
                showing_rating_prompt = false;
                
                fprintf('Rating %d: value=%d, response_time=%.3fs\n', ...
                    current_rating_idx, rating_value, response_time);
                
                % Show only the rating number briefly
                Screen('FillRect', window, white);
                Screen('TextSize', window, 80);
                DrawFormattedText(window, num2str(rating_value), 'center', 'center', black);
                Screen('Flip', window);
                WaitSecs(0.5);
                
                while KbCheck(-1)
                    WaitSecs(0.01);
                end
                
            elseif response_time > rating_timeout
                % Timeout
                pleasure_data.ratings(end+1) = NaN;
                % Store timestamp relative to MUSIC START (subtract metronome duration)
                pleasure_data.timestamps(end+1) = rating_times(current_rating_idx) - metronome_duration;
                pleasure_data.response_times(end+1) = NaN;
                
                ratings_collected(current_rating_idx) = true;
                showing_rating_prompt = false;
                
                fprintf('Rating %d: TIMEOUT\n', current_rating_idx);
            end
        else
            % Show fixation cross
            crossLength = 40;
            crossWidth = 6;
            Screen('DrawLine', window, black, ...
                centerX - crossLength, centerY, centerX + crossLength, centerY, crossWidth);
            Screen('DrawLine', window, black, ...
                centerX, centerY - crossLength, centerX, centerY + crossLength, crossWidth);
        end
        
        Screen('Flip', window);
        
        if ~showing_rating_prompt
            [~, ~, keyCode] = KbCheck(-1);
            if keyCode(escapeKey)
                ShowCursor;
                sca;  % Close PsychToolbox window
                error('User aborted experiment (ESC pressed)');
            end
        end
        
        WaitSecs(0.016);
    end
    
    % Stop audio
    PsychPortAudio('Stop', pahandle);
    PsychPortAudio('Close', pahandle);
    
    % Summary
    fprintf('Rating summary: %d/%d collected\n', sum(~isnan(pleasure_data.ratings)), num_ratings);
end


