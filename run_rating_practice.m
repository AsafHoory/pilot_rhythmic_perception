function practice_data = run_rating_practice(window, windowRect, dirs, config, volume)
% RUN_RATING_PRACTICE - Rating practice phase before main rating task
%
% Runs one practice trial for rating
%
% Inputs:
%   window      - PTB window pointer
%   windowRect  - Screen rectangle
%   dirs        - Directory paths struct
%   config      - Experiment configuration struct
%   volume      - Calibrated volume level
%
% Output:
%   practice_data - Struct with practice rating data

    % Initialize output
    practice_data = struct();

    %% === LOAD PRACTICE STIMULI ===
    all_practice_files = dir(fullfile(dirs.practice, '*.wav'));
    
    if isempty(all_practice_files)
        warning('No practice files found in: %s', dirs.practice);
        show_ptb_text(window, windowRect, ...
            'אין קבצי תרגול זמינים.\n\nמדלגים על שלב התרגול.', true, 32);
        return;
    end
    
    % Find files without metronome
    no_metronome_files = [];
    no_metronome_count = 0;
    
    for i = 1:length(all_practice_files)
        filename_lower = lower(all_practice_files(i).name);
        if contains(filename_lower, 'no_metronome')
            no_metronome_count = no_metronome_count + 1;
            no_metronome_files(no_metronome_count).name = all_practice_files(i).name;
            no_metronome_files(no_metronome_count).folder = all_practice_files(i).folder;
        end
    end
    
    fprintf('Rating practice files found: %d files\n', no_metronome_count);
    
    %% === RATING PRACTICE INSTRUCTIONS ===
    rating_instructions = [...
        'תרגול: דירוג הנאה\n\n\n' ...
        'בחלק זה, יושמעו קטעי מוזיקה.\n\n' ...
        'לפני כל קטע, יושמעו 8 פעימות מטרונום.\n\n' ... 
        'במהלך ההאזנה, מעת לעת יופיע מסך בו יהיה עליך לדרג את הנאתך\n' ...
        'יש לדווח כיצד המוזיקה גורמת לך להרגיש ברגע שמופיע המסך בסולם בין (1-4) כאשר:\n' ...
        '1 = נטרלי\n' ...
        '2 = הנאה במידה נמוכה\n' ...
        '3 = הנאה במידה רבה\n' ...
        '4 = שיא של הנאה\n\n\n' ...
        'יש לדרג מהר ככל האפשר כשמופיעה הבקשה.\n' ...
        'אין תשובה נכונה או לא נכונה, יש לדווח על תחושת ההנאה הסובייקטיבית.\n' ...      
        'יש ללחוץ על מקש הרווח בשביל להמשיך.'];
    

    show_ptb_text(window, windowRect, rating_instructions, true, 28);
    
    %% === RUN PRACTICE RATING ===
    if no_metronome_count > 0
        rating_file = no_metronome_files(1);
        practice_path = fullfile(rating_file.folder, rating_file.name);
        [y, Fs] = audioread(practice_path);
        if size(y, 2) > 1
            y = y(:, 1);
        end
        
        % Extract BPM and num_beats from filename
        [rating_bpm, rating_num_beats] = extract_bpm_and_beats(rating_file.name);
        if isempty(rating_bpm)
            rating_bpm = 120;
        end
        if isempty(rating_num_beats)
            rating_num_beats = 20;
        end
        
        % Pre-trial instruction
        pretrial_text = ['יש להתמקד בצלב אשר יופיע במרכז המסך.\n' ...
                        'יש ללחוץ על מקש הרווח בשביל להתחיל.'];
        show_ptb_text(window, windowRect, pretrial_text, true, 32);
                
        % Run practice rating with 2 prompts at 0.25 and 0.75 of duration
        pleasure_data = run_practice_rating_trial(y, Fs, window, windowRect, volume, rating_bpm, rating_num_beats);
        
        % Save practice rating data
        practice_data(1).trial = 1;
        practice_data(1).song_name = rating_file.name;
        practice_data(1).song_path = practice_path;
        practice_data(1).bpm = rating_bpm;
        practice_data(1).num_beats = rating_num_beats;
        practice_data(1).has_metronome_in_audio = false;
        practice_data(1).pleasure_ratings = pleasure_data.ratings;
        practice_data(1).pleasure_timestamps = pleasure_data.timestamps;
        practice_data(1).response_times = pleasure_data.response_times;
        valid_ratings = pleasure_data.ratings(~isnan(pleasure_data.ratings));
        if ~isempty(valid_ratings)
            practice_data(1).mean_pleasure = mean(valid_ratings);
        else
            practice_data(1).mean_pleasure = NaN;
        end
        practice_data(1).is_practice = true;
        
        % Completion message
        show_ptb_text(window, windowRect, 'כל הכבוד!\n\n\nסיימת את תרגול הדירוג.', true, 38);
    else
        warning('No "no_metronome" practice files found for rating!');
        show_ptb_text(window, windowRect, 'אין קבצי תרגול לדירוג.\n\nממשיכים למשימת הדירוג.', true, 32);
    end
end


function [bpm, num_beats] = extract_bpm_and_beats(filename)
    [~, name, ~] = fileparts(filename);
    name_lower = lower(name);
    
    bpm_match = regexp(name_lower, '(\d+)\s*bpm', 'tokens');
    if ~isempty(bpm_match)
        bpm = str2double(bpm_match{1}{1});
    else
        bpm_match = regexp(name_lower, 'bpm\s*(\d+)', 'tokens');
        if ~isempty(bpm_match)
            bpm = str2double(bpm_match{1}{1});
        else
            bpm = [];
        end
    end
    
    beats_match = regexp(name_lower, '(\d+)\s*beats', 'tokens');
    if ~isempty(beats_match)
        num_beats = str2double(beats_match{1}{1});
    else
        beats_match = regexp(name_lower, 'beats\s*(\d+)', 'tokens');
        if ~isempty(beats_match)
            num_beats = str2double(beats_match{1}{1});
        else
            num_beats = [];
        end
    end
end


function pleasure_data = run_practice_rating_trial(audio_data, sample_rate, window, windowRect, volume, bpm, num_beats)
% Practice rating trial with 2 prompts at 0.25 and 0.75 of duration

    screenWidth = windowRect(3);
    screenHeight = windowRect(4);
    centerX = screenWidth / 2;
    centerY = screenHeight / 2;
    
    white = [255 255 255];
    black = [0 0 0];
    gray = [100 100 100];
    
    % Generate metronome audio
    [metronome_audio, metronome_duration] = generate_metronome_audio(bpm, 8, sample_rate);
    
    % Calculate song duration from BPM and beats
    ibi = 60 / bpm;
    song_duration = num_beats * ibi;
    
    % Rating times: 0.25 and 0.75 of duration (shifted by metronome duration)
    rating_times_music = [0.25 * song_duration, 0.75 * song_duration];
    rating_times = rating_times_music + metronome_duration;
    num_ratings = 2;
    
    % Initialize data storage
    pleasure_data.ratings = [];
    pleasure_data.timestamps = [];
    pleasure_data.response_times = [];
    pleasure_data.rating_appearance_times = [];
    
    ratings_collected = false(1, num_ratings);
    
    % Rating prompt text
    rating_prompt_line1 = 'דרגו את ההנאה שלכם (1-4)';
    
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
    
    % Main loop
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
                    break;
                end
            end
        end
        
        % Draw screen
        Screen('FillRect', window, white);
        
        if showing_rating_prompt
            % Show rating prompt
            Screen('TextSize', window, 40);
            DrawFormattedText(window, reverse_hebrew(rating_prompt_line1), 'center', centerY * 0.3, black);
            
            % Draw visual slider
            draw_visual_pleasure_slider_practice(window, windowRect, screenHeight);
            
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
                    sca;
                    error('User aborted experiment (ESC pressed)');
                end
            end
            
            response_time = GetSecs - prompt_start_time;
            if rating_value > 0
                pleasure_data.ratings(end+1) = rating_value;
                pleasure_data.timestamps(end+1) = rating_times(current_rating_idx);
                pleasure_data.response_times(end+1) = response_time;
                pleasure_data.rating_appearance_times(end+1) = rating_times_music(current_rating_idx);
                
                ratings_collected(current_rating_idx) = true;
                showing_rating_prompt = false;
                
                % Show rating briefly
                Screen('FillRect', window, white);
                Screen('TextSize', window, 80);
                DrawFormattedText(window, num2str(rating_value), 'center', 'center', black);
                Screen('Flip', window);
                WaitSecs(0.5);
                
                while KbCheck(-1)
                    WaitSecs(0.01);
                end
                
            elseif response_time > rating_timeout
                pleasure_data.ratings(end+1) = NaN;
                pleasure_data.timestamps(end+1) = rating_times(current_rating_idx);
                pleasure_data.response_times(end+1) = NaN;
                pleasure_data.rating_appearance_times(end+1) = rating_times_music(current_rating_idx);
                
                ratings_collected(current_rating_idx) = true;
                showing_rating_prompt = false;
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
                sca;
                error('User aborted experiment (ESC pressed)');
            end
        end
        
        WaitSecs(0.016);
    end
    
    PsychPortAudio('Stop', pahandle);
    PsychPortAudio('Close', pahandle);
end


function draw_visual_pleasure_slider_practice(window, windowRect, screenHeight)
% Draw horizontal slider for practice

    screenWidth = windowRect(3);
    black = [0 0 0];
    gray = [128 128 128];
    
    sliderY = screenHeight * 0.4;
    sliderWidth = screenWidth * 0.6;
    sliderLeft = (screenWidth - sliderWidth) / 2;
    sliderRight = sliderLeft + sliderWidth;
    
    Screen('DrawLine', window, gray, sliderLeft, sliderY, sliderRight, sliderY, 3);
    
    labels = {'כלל לא מהנה', 'לא מהנה', 'מהנה', 'מהנה מאוד'};
    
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
end
