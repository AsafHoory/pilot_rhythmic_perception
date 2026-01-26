function pleasure_data = get_discrete_pleasure_rating_custom(audio_data, sample_rate, window, windowRect, volume, custom_rating_times, song_duration, bpm, is_glass, filename)
% GET_DISCRETE_PLEASURE_RATING_CUSTOM - Discrete rating with custom timing
%
% Same as get_discrete_pleasure_rating but uses custom rating times instead
% of calculating from BPM and beats. Used for tempo-changing stimuli (Glass).
%
% Inputs:
%   audio_data          - Audio waveform (mono)
%   sample_rate         - Audio sample rate (Hz)
%   window              - PTB window pointer
%   windowRect          - Screen rectangle
%   volume              - Audio volume 0-1
%   custom_rating_times - Array of times (seconds) when to show rating prompts (IGNORED - recalculated)
%   song_duration       - Total duration to play (seconds)
%   bpm                 - Beats per minute (for metronome generation)
%   is_glass    - True if this is Glass excerpt (uses tempo-change timing)
%   filename    - Filename string (used to detect straight/inverted condition)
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
    
    % For Glass excerpts: use plus2 and minus2 timing around tempo changes
    % Tempo changes occur at specific times in the Glass pieces
    % plus2: 2 seconds after tempo change
    % minus2: 2 seconds before tempo change
    
    if nargin >= 10 && is_glass
        % Use dynamic calculation with validation for Glass excerpts
        [rating_times_music, rating_types] = calculate_glass_rating_times(filename);
        
        % Extract plus2 and minus2 times for data storage
        plus2_idx = strcmp(rating_types, 'plus2');
        minus2_idx = strcmp(rating_types, 'minus2');
        
        plus2_times = rating_times_music(plus2_idx);
        minus2_times = rating_times_music(minus2_idx);
        end_minus2_time = [];  % Not used for Glass
    else
        % Use provided custom times (backward compatibility)
        rating_times_music = custom_rating_times;
        plus2_times = [];
        minus2_times = [];
        rating_types = cell(1, length(rating_times_music));
        for i = 1:length(rating_times_music)
            rating_types{i} = 'custom';
        end
    end
    
    % Shift by metronome duration for actual playback timing
    rating_times = rating_times_music + metronome_duration;
    num_ratings = length(rating_times);
    
    fprintf('Glass custom rating: %d prompts at times: ', num_ratings);
    fprintf('%.2fs ', rating_times_music);
    fprintf('(duration: %.2fs)\n', song_duration);
    
    % Initialize data storage
    pleasure_data.ratings = [];
    pleasure_data.timestamps = [];
    pleasure_data.response_times = [];
    pleasure_data.rating_appearance_times_planned = rating_times_music;  % Planned trigger times
    pleasure_data.rating_appearance_times_actual = [];  % Actual appearance times (recorded during playback)
    pleasure_data.metronome_duration = metronome_duration;
    
    % Store timing vectors for Glass excerpts
    pleasure_data.plus2_times = plus2_times;
    pleasure_data.minus2_times = minus2_times;
    pleasure_data.rating_types = rating_types;
    
    ratings_collected = false(1, num_ratings);
    
    % Rating prompt text (Hebrew) - 4-point scale
    rating_prompt_line1 = 'איך המוזיקה גורמת לך להרגיש עכשיו?)';
    
    % Setup keyboard
    KbName('UnifyKeyNames');
    escapeKey = KbName('ESCAPE');
    key1 = KbName('1!');
    key2 = KbName('2@');
    key3 = KbName('3#');
    key4 = KbName('4$');
    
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
                    
                    % Record actual appearance time (music-relative)
                    pleasure_data.rating_appearance_times_actual(end+1) = current_time - metronome_duration;
                    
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
            DrawFormattedText(window, reverse_hebrew(rating_prompt_line1), 'center', centerY - 200, black);
            
            % Draw visual slider at middle with progress
            draw_visual_pleasure_slider(window, windowRect, screenHeight, current_rating_idx, num_ratings);
            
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


function draw_visual_pleasure_slider(window, windowRect, screenHeight, current_trial, total_trials)
% DRAW_VISUAL_PLEASURE_SLIDER - Draw a horizontal slider with 4 points

    screenWidth = windowRect(3);
    black = [0 0 0];
    gray = [128 128 128];
    
    sliderY = screenHeight / 2;
    sliderWidth = screenWidth * 0.6;
    sliderLeft = (screenWidth - sliderWidth) / 2;
    sliderRight = sliderLeft + sliderWidth;
    
    % Draw horizontal line
    Screen('DrawLine', window, gray, sliderLeft, sliderY, sliderRight, sliderY, 3);
    
    labels = {'נטרלי', 'הנאה במידה נמוכה', 'הנאה במידה רבה', 'שיא של הנאה'};
    
    for i = 1:4
        if i == 1
            tickX = sliderLeft;
        elseif i == 4
            tickX = sliderRight;
        else
            tickX = sliderLeft + (i-1) * sliderWidth / 3;
        end
        
        tickHeight = 20;
        Screen('DrawLine', window, gray, tickX, sliderY - tickHeight/2, tickX, sliderY + tickHeight/2, 3);
        
        Screen('TextSize', window, 40);
        numText = num2str(i);
        [~, ~, textBounds] = DrawFormattedText(window, numText, 0, 0, black);
        textWidth = textBounds(3) - textBounds(1);
        DrawFormattedText(window, numText, tickX - textWidth/2, sliderY - 50, black);
        
        Screen('TextSize', window, 22);
        labelText = reverse_hebrew(labels{i});
        [~, ~, labelBounds] = DrawFormattedText(window, labelText, 0, 0, gray);
        labelWidth = labelBounds(3) - labelBounds(1);
        DrawFormattedText(window, labelText, tickX - labelWidth/2, sliderY + 40, gray);
    end
    
    % Show progress indicator
    if nargin >= 5
        Screen('TextSize', window, 28);
        progress_text = sprintf('%d / %d', current_trial, total_trials);
        DrawFormattedText(window, progress_text, 'center', screenHeight - 60, gray);
    end
end


