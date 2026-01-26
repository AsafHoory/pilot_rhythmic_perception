function pleasure_data = get_discrete_pleasure_rating(audio_data, sample_rate, window, windowRect, volume, bpm, num_beats)
% GET_DISCRETE_PLEASURE_RATING - Discrete pleasure rating with keyboard
%
% Plays audio while showing fixation cross. At specific times (middle of
% each of 10 parts), prompts participant to rate pleasure using keyboard (1-5).
%
% Inputs:
%   audio_data   - Audio waveform (mono)
%   sample_rate  - Audio sample rate (Hz)
%   window       - PTB window pointer
%   windowRect   - Screen rectangle [0 0 width height]
%   volume       - Audio volume 0-1 (default: 0.5)
%   bpm          - Beats per minute (from filename)
%   num_beats    - Number of beats (from filename)
%
% Output:
%   pleasure_data - Struct with fields:
%                   .ratings         - Array of pleasure values (1-5)
%                   .timestamps      - Array of rating prompt times (seconds)
%                   .response_times  - Array of response times (seconds from prompt)
%                   .rating_parts    - Which part (1-10) each rating corresponds to

    % Get screen dimensions
    screenWidth = windowRect(3);
    screenHeight = windowRect(4);
    centerX = screenWidth / 2;
    centerY = screenHeight / 2;
    
    % Colors
    white = [255 255 255];
    black = [0 0 0];
    gray = [100 100 100];
    
    % Calculate expected song duration from BPM and beats
    ibi = 60 / bpm;  % Inter-beat interval in seconds
    expected_duration = num_beats * ibi;
    
    % Calculate ACTUAL song duration from audio file (to handle sample rate differences)
    actual_audio_duration = length(audio_data) / sample_rate;
    
    % Use actual duration for loop timing (prevents early exit)
    song_duration = max(expected_duration, actual_audio_duration);
    
    % Generate metronome audio at the SAME sample rate as the audio file
    [metronome_audio, metronome_duration] = generate_metronome_audio(bpm, 8, sample_rate);
    
    % Rating appearance times - Beat-based timing
    % Plus2: 2 seconds AFTER beats [1, 21, 41, 61, 81]
    % Minus2: 2 seconds BEFORE beats [21, 41, 61, 81, 101 (end)]
    
    % Target beats for plus2 timing (beginning and every 20 beats)
    plus2_beat_nums = [1, 21, 41, 61, 81];
    
    % Calculate beat times (beat N starts at time (N-1) * IBI)
    plus2_beat_times = (plus2_beat_nums - 1) * ibi;
    
    % Plus2: 2 seconds AFTER each target beat
    plus2_times = plus2_beat_times + 2.0;
    
    % Minus2: 2 seconds BEFORE beats [21, 41, 61, 81, 101]
    minus2_beat_nums = [21, 41, 61, 81, 101];
    minus2_beat_times = (minus2_beat_nums - 1) * ibi;
    minus2_times = minus2_beat_times - 2.0;
    
    % Add jitter to plus2 and minus2 times (2-3 seconds random)
    plus2_times_jittered = plus2_times + rand(size(plus2_times));
    minus2_times_jittered = minus2_times + rand(size(minus2_times));
    
    % Create combined array with 10 ratings (5 plus2 + 5 minus2)
    rating_times_music = zeros(1, 10);
    rating_types = cell(1, 10);
    
    for i = 1:5
        rating_times_music(2*i - 1) = plus2_times_jittered(i);
        rating_types{2*i - 1} = 'plus2';
        rating_times_music(2*i) = minus2_times_jittered(i);
        rating_types{2*i} = 'minus2';
    end
    
    % Sort chronologically while preserving type labels
    [rating_times_music, sort_idx] = sort(rating_times_music);
    rating_types = rating_types(sort_idx);
    
    num_parts = 10;  % 5 plus2 + 5 minus2
    
    % Shift by metronome duration for actual playback timing
    rating_times = rating_times_music + metronome_duration;
    
    fprintf('Expected duration: %.2f seconds (based on %d beats at %d BPM)\n', expected_duration, num_beats, bpm);
    fprintf('Actual audio duration: %.2f seconds (from file at %d Hz)\n', actual_audio_duration, sample_rate);
    fprintf('Loop duration: %.2f seconds\n', song_duration);
    fprintf('IBI: %.4f seconds\n', ibi);
    fprintf('Number of rating prompts: %d (5 plus2 + 5 minus2)\n', num_parts);
    fprintf('Plus2 times (2-3s after beats %s): ', mat2str(plus2_beat_nums));
    fprintf('%.3f ', plus2_times_jittered);
    fprintf('\nMinus2 times (2-3s before beats %s): ', mat2str(minus2_beat_nums));
    fprintf('%.3f ', minus2_times_jittered);
    fprintf('\n');
    
    % Initialize data storage with pre-allocated arrays
    % Pre-fill with NaN/defaults to avoid missing data if loop ends early
    pleasure_data.ratings = NaN(1, num_parts);
    pleasure_data.timestamps = NaN(1, num_parts);
    pleasure_data.response_times = NaN(1, num_parts);
    pleasure_data.rating_parts = 1:num_parts;
    pleasure_data.rating_appearance_times_planned = rating_times_music;  % Planned trigger times
    pleasure_data.rating_appearance_times_actual = NaN(1, num_parts);  % Actual appearance times
    pleasure_data.metronome_duration = metronome_duration;  % Store for data analysis
    
    % Store timing vectors separately for analysis
    pleasure_data.plus2_times = plus2_times;
    pleasure_data.minus2_times = minus2_times;
    pleasure_data.rating_types = rating_types;  % Cell array with 'plus2' or 'minus2' for each rating
    
    % Track which ratings have been collected
    ratings_collected = false(1, num_parts);
    
    % Default volume if not specified
    if nargin < 5 || isempty(volume)
        volume = 0.5;
    end
    
    % Rating prompt text (Hebrew) - 4-point scale
    rating_prompt_line1 = 'איך המוזיקה גורמת לך להרגיש עכשיו?';
    
    % Setup keyboard
    KbName('UnifyKeyNames');
    escapeKey = KbName('ESCAPE');
    key1 = KbName('1!');
    key2 = KbName('2@');
    key3 = KbName('3#');
    key4 = KbName('4$');
    % Also support numpad keys
    try
        numpad1 = KbName('1');
        numpad2 = KbName('2');
        numpad3 = KbName('3');
        numpad4 = KbName('4');
    catch
        numpad1 = key1;
        numpad2 = key2;
        numpad3 = key3;
        numpad4 = key4;
    end
    
    % Use PsychPortAudio for reliable playback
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
    current_rating_part = 0;
    prompt_start_time = 0;
    rating_timeout = 3.0;  % Maximum time to wait for rating (seconds)
    
    % Main loop - runs for metronome + song duration
    total_duration = metronome_duration + song_duration;
    
    % Audio-anchored timing: track audio playback position
    while (GetSecs - start_time) < total_duration
        % Use both system time and audio status for robust timing
        current_time = GetSecs - start_time;
        
        % Get audio playback status (for debugging drift)
        audio_status = PsychPortAudio('GetStatus', pahandle);
        if audio_status.Active
            % Audio is still playing - use playback position if available
            % This helps detect sample rate mismatches
            if isfield(audio_status, 'PositionSecs')
                audio_position = audio_status.PositionSecs;
            else
                audio_position = current_time;
            end
        else
            % Audio finished early - continue with system time
            audio_position = current_time;
        end
        
        % Check if we should show a rating prompt
        % Use audio_position for timing (more accurate than system clock)
        if ~showing_rating_prompt
            for part = 1:num_parts
                if ~ratings_collected(part) && audio_position >= rating_times(part)
                    % Start showing rating prompt for this part
                    showing_rating_prompt = true;
                    current_rating_part = part;
                    prompt_start_time = GetSecs;
                    
                    % Record actual appearance time (music-relative)
                    pleasure_data.rating_appearance_times_actual(part) = audio_position - metronome_duration;
                    
                    fprintf('Showing rating prompt for part %d at system time %.2f (audio pos %.2f)\n', ...
                        part, current_time, audio_position);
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
            
            % Draw visual slider at quarter height (instead of bottom)
            draw_visual_pleasure_slider(window, windowRect, screenHeight);
            
            % Check for keyboard response
            [keyIsDown, ~, keyCode] = KbCheck(-1);
            
            rating_value = 0;
            if keyIsDown
                if keyCode(key1) || keyCode(numpad1)
                    rating_value = 1;
                elseif keyCode(key2) || keyCode(numpad2)
                    rating_value = 2;
                elseif keyCode(key3) || keyCode(numpad3)
                    rating_value = 3;
                elseif keyCode(key4) || keyCode(numpad4)
                    rating_value = 4;
                elseif keyCode(escapeKey)
                    ShowCursor;
                    sca;  % Close PsychToolbox window
                    error('User aborted experiment (ESC pressed)');
                end
            end
            
            % If valid rating received or timeout
            response_time = GetSecs - prompt_start_time;
            if rating_value > 0
                % Record the rating (use array indexing to avoid NaNs)
                pleasure_data.ratings(current_rating_part) = rating_value;
                % Store timestamp relative to MUSIC START (subtract metronome duration)
                pleasure_data.timestamps(current_rating_part) = rating_times(current_rating_part) - metronome_duration;
                pleasure_data.response_times(current_rating_part) = response_time;
                % rating_parts and rating_appearance_times already pre-filled
                
                ratings_collected(current_rating_part) = true;
                showing_rating_prompt = false;
                
                fprintf('Part %d: Rating = %d, Response time = %.3f sec\n', ...
                    current_rating_part, rating_value, response_time);
                
                % Show only the rating number briefly (feedback)
                Screen('FillRect', window, white);
                Screen('TextSize', window, 80);
                DrawFormattedText(window, num2str(rating_value), 'center', 'center', black);
                Screen('Flip', window);
                WaitSecs(0.5);  % Show for 0.5 seconds
                
                % Wait for key release before continuing
                while KbCheck(-1)
                    WaitSecs(0.01);
                end
                
            elseif response_time > rating_timeout
                % Timeout - record timestamp when prompt appeared
                pleasure_data.timestamps(current_rating_part) = rating_times(current_rating_part) - metronome_duration;
                % ratings, response_times already NaN, appearance_times already pre-filled
                
                ratings_collected(current_rating_part) = true;
                showing_rating_prompt = false;
                
                fprintf('Part %d: TIMEOUT (no response within %.1f sec)\n', ...
                    current_rating_part, rating_timeout);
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
        
        % Flip to screen
        Screen('Flip', window);
        
        % Check for escape key (when not showing prompt)
        if ~showing_rating_prompt
            [~, ~, keyCode] = KbCheck(-1);
            if keyCode(escapeKey)
                ShowCursor;
                sca;  % Close PsychToolbox window
                error('User aborted experiment (ESC pressed)');
            end
        end
        
        WaitSecs(0.016);  % ~60 fps
    end
    
    % Stop and close audio
    PsychPortAudio('Stop', pahandle);
    PsychPortAudio('Close', pahandle);
    
    % Report summary
    fprintf('\n=== Rating Summary ===\n');
    fprintf('Total ratings collected: %d / %d\n', sum(~isnan(pleasure_data.ratings)), num_parts);
    if ~isempty(pleasure_data.ratings)
        valid_ratings = pleasure_data.ratings(~isnan(pleasure_data.ratings));
        if ~isempty(valid_ratings)
            fprintf('Mean rating: %.2f\n', mean(valid_ratings));
            fprintf('Mean response time: %.3f sec\n', nanmean(pleasure_data.response_times));
        end
    end
end


function draw_visual_pleasure_slider(window, windowRect, screenHeight, current_trial, total_trials)
% DRAW_VISUAL_PLEASURE_SLIDER - Draw a horizontal slider with 4 points

    screenWidth = windowRect(3);
    black = [0 0 0];
    gray = [128 128 128];
    
    % Slider position at middle of screen
    sliderY = screenHeight / 2;
    
    % Slider dimensions
    sliderWidth = screenWidth * 0.6;  % 60% of screen width
    sliderLeft = (screenWidth - sliderWidth) / 2;
    sliderRight = sliderLeft + sliderWidth;
    
    % Draw horizontal line
    Screen('DrawLine', window, gray, sliderLeft, sliderY, sliderRight, sliderY, 3);
    
    % Labels for 4 levels
    labels = {'נטרלי', 'הנאה במידה נמוכה', 'הנאה במידה רבה', 'שיא של הנאה'};
    
    % Draw 4 tick marks and labels
    for i = 1:4
        % Calculate position along slider
        if i == 1
            tickX = sliderLeft;
        elseif i == 4
            tickX = sliderRight;
        else
            tickX = sliderLeft + (i-1) * sliderWidth / 3;
        end
        
        % Draw vertical tick mark
        tickHeight = 20;
        Screen('DrawLine', window, gray, tickX, sliderY - tickHeight/2, tickX, sliderY + tickHeight/2, 3);
        
        % Draw number above tick
        Screen('TextSize', window, 40);
        numText = num2str(i);
        [~, ~, textBounds] = DrawFormattedText(window, numText, 0, 0, black);
        textWidth = textBounds(3) - textBounds(1);
        DrawFormattedText(window, numText, tickX - textWidth/2, sliderY - 50, black);
        
        % Draw label below tick
        Screen('TextSize', window, 22);
        labelText = reverse_hebrew(labels{i});
        [~, ~, labelBounds] = DrawFormattedText(window, labelText, 0, 0, gray);
        labelWidth = labelBounds(3) - labelBounds(1);
        DrawFormattedText(window, labelText, tickX - labelWidth/2, sliderY + 40, gray);
    end
    
    % Show progress indicator at bottom
    if nargin >= 5
        Screen('TextSize', window, 28);
        progress_text = sprintf('%d / %d', current_trial, total_trials);
        DrawFormattedText(window, progress_text, 'center', screenHeight - 60, gray);
    end
end

