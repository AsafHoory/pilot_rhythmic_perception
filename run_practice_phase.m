function practice_data = run_practice_phase(window, windowRect, dirs, config, volume)
% RUN_PRACTICE_PHASE - Practice phase before main experiment
%
% Filename formats:
%   - Without metronome: "Practice1_no_metronome_130BPM_20beats.wav"
%   - With metronome: "Practice1_with_metronome_20beats_130BPM.wav"
%
% Rating practice: Uses ONE file without metronome
% Tapping practice: Uses ALL files - first with_metronome, then no_metronome
%
% Inputs:
%   window      - PTB window pointer
%   windowRect  - Screen rectangle
%   dirs        - Directory paths struct
%   config      - Experiment configuration struct
%   volume      - Calibrated volume level
%
% Output:
%   practice_data - Struct with practice rating and tapping data

    % Initialize output
    practice_data = struct();
    practice_data.rating = struct();
    practice_data.tapping = struct();

    %% === LOAD AND CATEGORIZE PRACTICE STIMULI ===
    all_practice_files = dir(fullfile(dirs.practice, '*.wav'));
    
    if isempty(all_practice_files)
        warning('No practice files found in: %s', dirs.practice);
        show_ptb_text(window, windowRect, ...
            'אין קבצי תרגול זמינים.\n\nמדלגים על שלב התרגול.', true, 32);
        return;
    end
    
    % Separate files into with_metronome and no_metronome categories
    no_metronome_files = [];
    with_metronome_files = [];
    no_metronome_count = 0;
    with_metronome_count = 0;
    
    for i = 1:length(all_practice_files)
        filename_lower = lower(all_practice_files(i).name);
        if contains(filename_lower, 'no_metronome')
            no_metronome_count = no_metronome_count + 1;
            no_metronome_files(no_metronome_count).name = all_practice_files(i).name;
            no_metronome_files(no_metronome_count).folder = all_practice_files(i).folder;
        elseif contains(filename_lower, 'with_metronome')
            with_metronome_count = with_metronome_count + 1;
            with_metronome_files(with_metronome_count).name = all_practice_files(i).name;
            with_metronome_files(with_metronome_count).folder = all_practice_files(i).folder;
        end
    end
    
    fprintf('Practice files found:\n');
    fprintf('  - Without metronome: %d files\n', no_metronome_count);
    fprintf('  - With metronome: %d files\n', with_metronome_count);
    
    %% === PRACTICE INTRODUCTION ===
    intro_text = [...
        'כעת נתחיל את שלב התרגול.\n\n' ...
        'בשלב זה נתרגל שתי משימות: משימת דירוג ומשימת קצב.\n\n\n' ...
        'יש ללחוץ על מקש הרווח בשביל להמשיך.'];
    
    show_ptb_text(window, windowRect, intro_text, true, 34);
    
    %% === PRACTICE PART 1: RATING (ONE file without metronome) ===
    rating_instructions = [...
        'תרגול: דירוג הנאה\n\n\n' ...
        'כעת יושמע קטע מוזיקלי קצר.\n\n' ...
        'במהלך ההאזנה, יש לדרג את ההנאה שלך\n' ...
        'באמצעות מקשי המספרים במקלדת (1-4).\n\n\n' ...
        '1 = כלל לא מהנה\n' ...
        '2 = לא מהנה\n' ...
        '3 = מהנה\n' ...
        '4 = מהנה מאוד\n\n\n' ...
        'יש לדרג מהר ככל האפשר כשמופיעה הבקשה.\n\n' ...
        'לפני המוזיקה, יושמעו 8 פעימות מטרונום\n' ...
        'שיעזרו לך בזיהוי הקצב.\n\n' ...
        'יש להתכונן על ידי הכנת היד הימנית על המקשים 1,2,3,4.\n' ...
        'אין תשובה נכונה או לא נכונה, יש לדווח על תחושת ההנאה הסובייקטיבית\n' ...      
        'יש ללחוץ על מקש הרווח בשביל להמשיך'];

    show_ptb_text(window, windowRect, rating_instructions, true, 30);
    
    % Use ONE file without metronome for rating practice
    if no_metronome_count > 0
        rating_file = no_metronome_files(1);  % Use first no_metronome file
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
            rating_num_beats = 20;  % Default
        end
        
        show_ptb_text(window, windowRect, 'יש ללחוץ על רווח בשביל להתחיל', true, 40);
        
        % Run practice rating with only 2 prompts at 0.25 and 0.75 of duration
        % Note: Metronome is now concatenated within the rating function
        pleasure_data = run_practice_rating_trial(y, Fs, window, windowRect, volume, rating_bpm, rating_num_beats);
        
        % Save practice rating data
        practice_data.rating(1).trial = 1;
        practice_data.rating(1).song_name = rating_file.name;
        practice_data.rating(1).song_path = practice_path;
        practice_data.rating(1).bpm = rating_bpm;
        practice_data.rating(1).num_beats = rating_num_beats;
        practice_data.rating(1).has_metronome_in_audio = false;
        practice_data.rating(1).pleasure_ratings = pleasure_data.ratings;
        practice_data.rating(1).pleasure_timestamps = pleasure_data.timestamps;
        practice_data.rating(1).response_times = pleasure_data.response_times;
        valid_ratings = pleasure_data.ratings(~isnan(pleasure_data.ratings));
        if ~isempty(valid_ratings)
            practice_data.rating(1).mean_pleasure = mean(valid_ratings);
        else
            practice_data.rating(1).mean_pleasure = NaN;
        end
        practice_data.rating(1).is_practice = true;
        
        % No feedback for rating practice - just move on
        show_ptb_text(window, windowRect, 'כל הכבוד!\n\n\nסיימת את תרגול הדירוג.', true, 38);
    else
        warning('No "no_metronome" practice files found for rating!');
        show_ptb_text(window, windowRect, 'אין קבצי תרגול לדירוג.\n\nממשיכים לתרגול ההקשה.', true, 32);
    end
    
    %% === INITIALIZE MIDI DEVICE ===
    midi_device = [];
    try
        midi_device = mididevice(1);
        midireceive(midi_device);
        fprintf('MIDI device connected.\n');
    catch ME
        error('Failed to connect to MIDI device: %s', ME.message);
    end
    
    %% === PRACTICE PART 2: TAPPING ===
    % Play ALL files: first with_metronome, then no_metronome for each
    
    repeat_practice = true;
    tapping_trial_counter = 0;
    
    while repeat_practice
        tapping_instructions = [...
            'תרגול: הקשה עם הפעמה\n\n\n' ...
            'מיד יושמעו מספר קטעי מוזיקה קצרים.\n\n' ...
            'יש להקיש יחד עם הפעמה באמצעות מכשיר התגובה.\n\n' ...
            'יש להתאמץ להישאר מסונכרנים עם הפעמה.\n\n\n' ...
            'לפני כל קטע, יושמעו 8 פעימות מטרונום שיעזרו לך בזיהוי הקצב.'];
        
        show_ptb_text(window, windowRect, tapping_instructions, true, 32);
        
        % Create tapping order: with_metronome first, then no_metronome
        tapping_files = [];
        tapping_has_metronome = [];
        file_count = 0;
        
        % Add with_metronome files first
        for i = 1:with_metronome_count
            file_count = file_count + 1;
            tapping_files(file_count).name = with_metronome_files(i).name;
            tapping_files(file_count).folder = with_metronome_files(i).folder;
            tapping_has_metronome(file_count) = true;
        end
        
        % Then add no_metronome files
        for i = 1:no_metronome_count
            file_count = file_count + 1;
            tapping_files(file_count).name = no_metronome_files(i).name;
            tapping_files(file_count).folder = no_metronome_files(i).folder;
            tapping_has_metronome(file_count) = false;
        end
        
        total_tapping_files = file_count;
        fprintf('Tapping practice order: %d with metronome, then %d without metronome\n', ...
            with_metronome_count, no_metronome_count);
        
        for p = 1:total_tapping_files
            current_file = tapping_files(p);
            has_metronome = tapping_has_metronome(p);
            
            % Show transition message when moving from metronome to non-metronome trials
            if p == with_metronome_count + 1 && with_metronome_count > 0
                transition_text = [...
                    'יפה מאוד!\n\n\n' ...
                    'כעת נעלה מעט את הרמה, אל דאגה, זהו רק שלב אימון.\n\n' ...
                    'עשו כמיטב יכולתכם\n\n\n' ...
                    'יש ללחוץ על מקש הרווח בשביל להמשיך.'];
                show_ptb_text(window, windowRect, transition_text, true, 34);
            end
            
            practice_path = fullfile(current_file.folder, current_file.name);
            [y, Fs] = audioread(practice_path);
            if size(y, 2) > 1
                y = y(:, 1);
            end
            
            % Extract BPM and beat count from filename
            [bpm, num_beats] = extract_bpm_and_beats(current_file.name);
            
            if isempty(bpm)
                warning('Could not extract BPM from: %s. Using default 120 BPM.', current_file.name);
                bpm = 120;
            end
            
            if isempty(num_beats)
                warning('Could not extract beat count from: %s. Using default 20 beats.', current_file.name);
                num_beats = 20;
            end
            
            trial_text = sprintf('תרגול %d מתוך %d\n\n\nיש ללחוץ על מקש הרווח בשביל להתחיל', ...
                p, total_tapping_files);
            show_ptb_text(window, windowRect, trial_text, true, 34);
            
            % Re-connect MIDI device before each trial
            clear midi_device;
            midi_device = mididevice(1);
            midireceive(midi_device);
            
            % Show "Get ready" screen and play metronome
            % Note: For tapping practice, metronome is still played separately
            % because participants need to hear it before tapping task
            Screen('FillRect', window, [255 255 255]);
            Screen('TextSize', window, 36);
            DrawFormattedText(window, reverse_hebrew('הקשיבו למטרונום...'), 'center', 'center', [0 0 0]);
            Screen('Flip', window);
            
            % Play metronome (8 beats at the correct BPM)
            play_metronome(bpm, 8, volume, Fs);
            
            % Run practice tapping
            tap_times = run_practice_tapping_trial(window, windowRect, y, Fs, volume, bpm, num_beats, midi_device);
            
            % Save practice tapping data
            tapping_trial_counter = tapping_trial_counter + 1;
            practice_data.tapping(tapping_trial_counter).trial = tapping_trial_counter;
            practice_data.tapping(tapping_trial_counter).song_name = current_file.name;
            practice_data.tapping(tapping_trial_counter).song_path = practice_path;
            practice_data.tapping(tapping_trial_counter).bpm = bpm;
            practice_data.tapping(tapping_trial_counter).num_beats = num_beats;
            practice_data.tapping(tapping_trial_counter).has_metronome_in_audio = has_metronome;
            practice_data.tapping(tapping_trial_counter).tap_times = tap_times;
            practice_data.tapping(tapping_trial_counter).num_taps = length(tap_times);
            practice_data.tapping(tapping_trial_counter).is_practice = true;
            
            % Calculate ground truth beats
            ibi = 60 / bpm;
            if ~isempty(num_beats)
                ground_truth = (0:num_beats-1) * ibi;
            else
                song_duration = length(y) / Fs;
                ground_truth = 0:ibi:song_duration;
            end
            practice_data.tapping(tapping_trial_counter).ground_truth_beats = ground_truth;
            practice_data.tapping(tapping_trial_counter).ibi = ibi;
            
            % Calculate inter-tap intervals
            if length(tap_times) > 1
                practice_data.tapping(tapping_trial_counter).inter_tap_intervals = diff(tap_times);
                practice_data.tapping(tapping_trial_counter).mean_iti = mean(diff(tap_times));
                practice_data.tapping(tapping_trial_counter).std_iti = std(diff(tap_times));
            else
                practice_data.tapping(tapping_trial_counter).inter_tap_intervals = [];
                practice_data.tapping(tapping_trial_counter).mean_iti = NaN;
                practice_data.tapping(tapping_trial_counter).std_iti = NaN;
            end
            
            %% === CALCULATE AND SHOW FEEDBACK ===
            exclude_first = 5;
            exclude_last = 3;
            total_beats = length(ground_truth);
            
            if total_beats > (exclude_first + exclude_last)
                beats_to_analyze = ground_truth((exclude_first + 1):(total_beats - exclude_last));
                num_beats_analyzed = length(beats_to_analyze);
                detection_window = 0.25 * ibi;
                
                detected_beats = 0;
                for b = 1:num_beats_analyzed
                    beat_time = beats_to_analyze(b);
                    if any(tap_times >= (beat_time - detection_window) & tap_times <= (beat_time + detection_window))
                        detected_beats = detected_beats + 1;
                    end
                end
            else
                num_beats_analyzed = total_beats;
                detection_window = 0.25 * ibi;
                detected_beats = 0;
                for b = 1:total_beats
                    beat_time = ground_truth(b);
                    if any(tap_times >= (beat_time - detection_window) & tap_times <= (beat_time + detection_window))
                        detected_beats = detected_beats + 1;
                    end
                end
            end
            
            % Save feedback data
            practice_data.tapping(tapping_trial_counter).detected_beats = detected_beats;
            practice_data.tapping(tapping_trial_counter).beats_analyzed = num_beats_analyzed;
            
            % Show feedback
            feedback_text = sprintf('זיהית %d מתוך %d פעימות', detected_beats, num_beats_analyzed);
            show_ptb_text(window, windowRect, feedback_text, true, 38);
        end
        
        %% === ASK TO REPEAT PRACTICE ===
        repeat_text = [...
            'תרגול ההקשה הושלם!\n\n\n' ...
            'האם ברצונך לחזור על התרגול?\n\n\n' ...
            'יש ללחוץ כ כדי לחזור על התרגול\n' ...
            'יש ללחוץ ל כדי להמשיך לניסוי'];
        
        Screen('FillRect', window, [255 255 255]);
        Screen('TextSize', window, 34);
        DrawFormattedText(window, reverse_hebrew(repeat_text), 'center', 'center', [0 0 0]);
        Screen('Flip', window);
        
        KbName('UnifyKeyNames');
        fKey = KbName('f');  % כ on Hebrew keyboard
        kKey = KbName('k');  % ל on Hebrew keyboard
        
        ListenChar(2);
        FlushEvents('keyDown');
        WaitSecs(0.2);
        
        waiting = true;
        while waiting
            [keyIsDown, ~, keyCode] = KbCheck;
            if keyIsDown
                if keyCode(fKey)
                    repeat_practice = true;
                    waiting = false;
                elseif keyCode(kKey)
                    repeat_practice = false;
                    waiting = false;
                end
            end
            WaitSecs(0.01);
        end
        
        while KbCheck, WaitSecs(0.01); end
        ListenChar(0);
        WaitSecs(0.2);
    end
    
    %% === PRACTICE COMPLETE ===
    complete_text = [...
        'התרגול הושלם!\n\n\n' ...
        'כעת ניתן להתחיל בניסוי!\n\n\n' ...
        'יש ללחוץ על מקש הרווח כשברצונך להתחיל.'];
    
    show_ptb_text(window, windowRect, complete_text, true, 36);
end


function [bpm, num_beats] = extract_bpm_and_beats(filename)
% Extract BPM and beat count from filename
% Handles both formats: "130BPM" and "BPM130"

    [~, name, ~] = fileparts(filename);
    name_lower = lower(name);
    
    % Extract BPM - handle both "130bpm" and "bpm130" formats
    bpm_match = regexp(name_lower, '(\d+)\s*bpm', 'tokens');  % Format: 130BPM
    if ~isempty(bpm_match)
        bpm = str2double(bpm_match{1}{1});
    else
        % Try alternate format: BPM130
        bpm_match = regexp(name_lower, 'bpm\s*(\d+)', 'tokens');
        if ~isempty(bpm_match)
            bpm = str2double(bpm_match{1}{1});
        else
            bpm = [];
        end
    end
    
    % Extract beat count - handle both "100beats" and "beats100" formats
    beats_match = regexp(name_lower, '(\d+)\s*beats', 'tokens');
    if ~isempty(beats_match)
        num_beats = str2double(beats_match{1}{1});
    else
        % Try alternate format: beats100
        beats_match = regexp(name_lower, 'beats\s*(\d+)', 'tokens');
        if ~isempty(beats_match)
            num_beats = str2double(beats_match{1}{1});
        else
            num_beats = [];
        end
    end
end


function tap_times = run_practice_tapping_trial(window, windowRect, audio_data, sample_rate, volume, bpm, num_beats, midi_device)
% Practice tapping trial with MIDI input - returns tap times

    if nargin < 5 || isempty(volume)
        volume = 0.5;
    end

    centerX = windowRect(3) / 2;
    centerY = windowRect(4) / 2;
    
    ibi = 60 / bpm;
    
    % Calculate stop time based on beat count
    if ~isempty(num_beats)
        stop_time = num_beats * ibi;
    else
        stop_time = length(audio_data) / sample_rate;
    end
    
    % Debounce
    debounce_time = 0.100;
    last_tap_time = -1;
    
    % Initialize audio
    InitializePsychSound(1);
    pahandle = PsychPortAudio('Open', [], 1, 1, sample_rate, 1);
    PsychPortAudio('Volume', pahandle, volume);
    PsychPortAudio('FillBuffer', pahandle, audio_data');
    
    midireceive(midi_device);
    
    % Start audio
    start_time = PsychPortAudio('Start', pahandle, 1, 0, 1);
    
    KbName('UnifyKeyNames');
    escapeKey = KbName('ESCAPE');
    
    tap_times = [];
    
    % Main loop
    running = true;
    while running
        current_time = GetSecs - start_time;
        
        if current_time >= stop_time
            running = false;
            break;
        end
        
        audio_status = PsychPortAudio('GetStatus', pahandle);
        if ~audio_status.Active
            running = false;
            break;
        end
        
        % Draw screen
        Screen('FillRect', window, [255 255 255]);
        
        crossLength = 40;
        crossWidth = 6;
        Screen('DrawLine', window, [0 0 0], ...
            centerX - crossLength, centerY, centerX + crossLength, centerY, crossWidth);
        Screen('DrawLine', window, [0 0 0], ...
            centerX, centerY - crossLength, centerX, centerY + crossLength, crossWidth);
        
        Screen('TextSize', window, 28);
        DrawFormattedText(window, reverse_hebrew('הקישו עם הפעמה'), 'center', centerY + 100, [100 100 100]);
        
        Screen('Flip', window);
        
        % Read MIDI with debouncing
        msgs = midireceive(midi_device);
        if ~isempty(msgs)
            if (current_time - last_tap_time) > debounce_time
                tap_times(end+1) = current_time;
                last_tap_time = current_time;
            end
        end
        
        % Escape key
        [keyDown, ~, keyCode] = KbCheck(-1);
        if keyDown && keyCode(escapeKey)
            ShowCursor;
            sca;  % Close PsychToolbox window
            error('User aborted experiment (ESC pressed)');
        end
        
        WaitSecs(0.001);
    end
    
    PsychPortAudio('Stop', pahandle);
    PsychPortAudio('Close', pahandle);
end


function pleasure_data = run_practice_rating_trial(audio_data, sample_rate, window, windowRect, volume, bpm, num_beats)
% RUN_PRACTICE_RATING_TRIAL - Practice rating with only 2 prompts
%
% Prompts at 0.25 and 0.75 of duration (calculated from BPM and beats)
% No feedback shown after rating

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
    
    % Calculate song duration from BPM and beats
    ibi = 60 / bpm;
    song_duration = num_beats * ibi;
    
    % Rating times: 0.25 and 0.75 of duration (shifted by metronome duration)
    rating_times_music = [0.25 * song_duration, 0.75 * song_duration];
    rating_times = rating_times_music + metronome_duration;
    num_ratings = 2;
    
    fprintf('Practice rating: duration=%.2fs, prompts at %.2fs and %.2fs\n', ...
        song_duration, rating_times(1), rating_times(2));
    
    % Initialize data storage
    pleasure_data.ratings = [];
    pleasure_data.timestamps = [];
    pleasure_data.response_times = [];
    pleasure_data.rating_appearance_times = [];  % When each rating prompt appeared
    
    ratings_collected = false(1, num_ratings);
    
    % Rating prompt text (4-point scale)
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
                    sca;  % Close PsychToolbox window
                    error('User aborted experiment (ESC pressed)');
                end
            end
            
            response_time = GetSecs - prompt_start_time;
            if rating_value > 0
                % Record rating
                pleasure_data.ratings(end+1) = rating_value;
                pleasure_data.timestamps(end+1) = rating_times(current_rating_idx);
                pleasure_data.response_times(end+1) = response_time;
                pleasure_data.rating_appearance_times(end+1) = rating_times_music(current_rating_idx);
                
                ratings_collected(current_rating_idx) = true;
                showing_rating_prompt = false;
                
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
                sca;  % Close PsychToolbox window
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
