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
    
    % Rating appearance times (10 prompts throughout the excerpt)
    % CRITICAL: Based on BPM and beats, NOT file duration
    % This ensures ratings align with musical structure, not silence/padding
    num_parts = 10;
    
    % Calculate rating times using MUSICAL GRID (BPM-based)
    beats_per_section = num_beats / num_parts;  % e.g., 100 beats / 10 = 10 beats per section
    
    % Rating appears at the MIDDLE of each beat section
    % Example: 100 beats total, 10 sections → ratings at beats 5, 15, 25, 35, ...
    rating_times_music = zeros(1, num_parts);
    for i = 1:num_parts
        % Middle beat of this section
        middle_beat = (i - 0.5) * beats_per_section;  % (0.5*10=5, 1.5*10=15, 2.5*10=25, ...)
        % Convert beats to seconds
        rating_times_music(i) = middle_beat * ibi;  % ibi = 60/bpm
    end
    
    % Shift by metronome duration for actual playback timing
    rating_times = rating_times_music + metronome_duration;
    
    fprintf('Expected duration: %.2f seconds (based on %d beats at %d BPM)\n', expected_duration, num_beats, bpm);
    fprintf('Actual audio duration: %.2f seconds (from file at %d Hz)\n', actual_audio_duration, sample_rate);
    fprintf('Loop duration: %.2f seconds\n', song_duration);
    fprintf('Number of rating prompts: %d\n', num_parts);
    fprintf('Beats per section: %.1f\n', beats_per_section);
    fprintf('Rating times (BPM-based, music-relative, seconds): ');
    fprintf('%.4f ', rating_times_music);
    fprintf('\n');
    
    % Initialize data storage with pre-allocated arrays
    % Pre-fill with NaN/defaults to avoid missing data if loop ends early
    pleasure_data.ratings = NaN(1, num_parts);
    pleasure_data.timestamps = NaN(1, num_parts);
    pleasure_data.response_times = NaN(1, num_parts);
    pleasure_data.rating_parts = 1:num_parts;
    pleasure_data.rating_appearance_times = rating_times_music;  % Pre-fill with expected times
    pleasure_data.metronome_duration = metronome_duration;  % Store for data analysis
    
    % Track which ratings have been collected
    ratings_collected = false(1, num_parts);
    
    % Default volume if not specified
    if nargin < 5 || isempty(volume)
        volume = 0.5;
    end
    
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
    % Also support numpad keys
    try
        numpad1 = KbName('1');
        numpad2 = KbName('2');
        numpad3 = KbName('3');
        numpad4 = KbName('4');
        numpad5 = KbName('5');
    catch
        numpad1 = key1;
        numpad2 = key2;
        numpad3 = key3;
        numpad4 = key4;
        numpad5 = key5;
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
            DrawFormattedText(window, reverse_hebrew(rating_prompt_line1), 'center', centerY - 80, black);
            
            Screen('TextSize', window, 28);
            DrawFormattedText(window, reverse_hebrew(rating_prompt_line2), 'center', centerY - 20, gray);
            DrawFormattedText(window, reverse_hebrew(rating_prompt_line3), 'center', centerY + 20, gray);
            
            % Show keyboard numbers
            Screen('TextSize', window, 50);
            DrawFormattedText(window, '1    2    3    4    5', 'center', centerY + 100, black);
            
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
                elseif keyCode(key5) || keyCode(numpad5)
                    rating_value = 5;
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

