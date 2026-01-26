function tapping_data = run_part2_tapping(window, windowRect, song_list, params)
% RUN_PART2_TAPPING - Part 2 of the experiment
%
% Tapping task where participant taps along with the beat.
% Uses MIDI device for tap input.
%
% Filename format: "Name_XXXbpm_YYbeats.wav" (e.g., "Song_130BPM_40beats.wav")
% If beat count is specified, audio stops after that many beats.
%
% Inputs:
%   window      - PTB window pointer
%   windowRect  - Screen rectangle
%   song_list   - Struct with song information
%   params      - Experiment parameters struct
%
% Output:
%   tapping_data - Struct array with tapping data for each trial

    % Initialize output
    tapping_data = struct;
    
    % Instructions for Part 2
    instructions_part2 = [...
        'חלק 2 הקשה עם הפעמה\n\n\n' ...
        'בחלק זה, יושמעו אותם קטעי מוזיקה כמו בחלק הדירוג.\n\n' ...
        'המשימה שלך היא להקיש יחד עם הפעמה.\n\n' ...
        'לפני כל קטע, יושמעו 8 פעימות מטרונום\n' ...
        'שיעזרו לך בזיהוי הפעמה.\n\n' ...
        'יש להשתמש באצבע בשביל להקיש על מכשיר התגובה בסנכרון עם פעמת המוזיקה\n' ...
        'יש לנסות לדייק ככל האפשר בהקשה.'];
    
    show_ptb_text(window, windowRect, instructions_part2, true, 34);
    
    % Ready screen (removed redundant text - pre-trial instruction handles this)
    % show_ptb_text(window, windowRect, ready_text, true, 36);
    
    %% === INITIALIZE MIDI DEVICE ===
    midi_device = [];
    try
        midi_device = mididevice(1);
        midireceive(midi_device);
        fprintf('MIDI device connected.\n');
    catch ME
        error('Failed to connect to MIDI device: %s', ME.message);
    end
    
    KbName('UnifyKeyNames');
    escapeKey = KbName('ESCAPE');
    
    % Loop through songs
    for i = 1:length(song_list.randomized_list)
        trial_start = GetSecs;
        
        % Get song path and load audio
        songPath = song_list.randomized_list{i};
        [y, Fs] = audioread(songPath);
        
        % Convert to mono if stereo
        if size(y, 2) > 1
            y = y(:, 1);
        end
        
        % Extract BPM and beat count from filename
        [~, songName, ~] = fileparts(songPath);
        
        % Pre-extract BPM and beats for trimming
        [bpm_pre, num_beats_pre] = extract_bpm_and_beats(songName);
        
        % Trim audio after the last beat (removes trailing silence)
        if ~isempty(bpm_pre) && ~isempty(num_beats_pre)
            ibi_trim = 60 / bpm_pre;
            original_duration = length(y) / Fs;
            % Cut at last beat + one additional beat duration (to include the last beat fully)
            trim_time = num_beats_pre * ibi_trim;
            trim_samples = round(trim_time * Fs);
            
            if trim_samples < length(y)
                y = y(1:trim_samples);
                fprintf('Song %d: Trimmed audio from %.2fs to %.2fs (removed %.2fs silence)\n', ...
                    i, original_duration, trim_time, original_duration - trim_time);
            end
        end
        
        full_audio_duration = length(y) / Fs;
        
        % Check if this is a special tempo-changing stimulus
        is_tempo_change_straight = contains(lower(songName), 'tempochange_straight');
        is_tempo_change_inverted = contains(lower(songName), 'tempochange_inverted');
        is_tempo_change = is_tempo_change_straight || is_tempo_change_inverted;
        
        if is_tempo_change
            % Special handling for tempo-changing stimuli
            if is_tempo_change_straight
                bpm = 48;  % Starting BPM for metronome
                section_bpms = [48, 80, 120, 160, 160, 240, 240];
            else
                bpm = 240;  % Starting BPM for metronome
                section_bpms = [240, 240, 160, 160, 120, 80, 48];
            end
            
            num_beats = 84;  % Total beats in ground truth
            
            % Music duration = last beat end (last onset 44750 ms + 250 ms IBI)
            music_duration = 45.000;  % Include full last beat
            
            stop_time = music_duration;  % Cut at end of music, not silence
            song_duration = music_duration;
            
            fprintf('Song %d: %s (TEMPO CHANGE %s - start BPM: %d, duration: %.2fs)\n', ...
                i, songName, conditional_str(is_tempo_change_straight, 'STRAIGHT', 'INVERTED'), bpm, music_duration);
        else
            % Standard stimulus - extract from filename
            [bpm, num_beats] = extract_bpm_and_beats(songName);
            
            if isempty(bpm)
                warning('Could not extract BPM from: %s. Using default 120 BPM.', songName);
                bpm = 120;
            end
            
            % Calculate stop time and actual duration
            ibi = 60 / bpm;
            if ~isempty(num_beats)
                stop_time = num_beats * ibi;  % Stop after last beat
                song_duration = stop_time;
            else
                stop_time = full_audio_duration;
                song_duration = full_audio_duration;
            end
            
            fprintf('Song %d: %s (BPM: %d, Beats: %s, Duration: %.1fs)\n', ...
                i, songName, bpm, num2str(num_beats), song_duration);
        end
        
        % Show instruction before trial
        trial_instruction = ['יש להתמקד בצלב אשר יופיע במרכז המסך.\n' ...
                            'יש ללחוץ על מקש הרווח בשביל להתחיל.'];
        show_ptb_text(window, windowRect, trial_instruction, true, 32);
    
        
        % Show fixation before song
        show_ptb_fixation(window, windowRect, params.blank_time);
        
        % Show "Get ready" screen and play metronome
        Screen('FillRect', window, [255 255 255]);
        Screen('TextSize', window, 36);
        DrawFormattedText(window, reverse_hebrew('הקשיבו למטרונום...'), 'center', 'center', [0 0 0]);
        Screen('Flip', window);
        
        % Play metronome (8 beats at the correct BPM)
        if isfield(params, 'volume')
            play_metronome(bpm, 8, params.volume, Fs);
        else
            play_metronome(bpm, 8, 0.5, Fs);
        end
        
        % Setup screen
        centerX = windowRect(3) / 2;
        centerY = windowRect(4) / 2;
        crossLength = 50;
        crossWidth = 8;
        
        % Initialize PsychPortAudio
        InitializePsychSound(1);
        pahandle = PsychPortAudio('Open', [], 1, 1, Fs, 1);
        
        if isfield(params, 'volume')
            PsychPortAudio('Volume', pahandle, params.volume);
        else
            PsychPortAudio('Volume', pahandle, 0.5);
        end
        
        PsychPortAudio('FillBuffer', pahandle, y');
        
        % Initialize tap recording
        tap_times = [];
        
        % Debounce time
        debounce_time = 0.100;  % 100ms
        last_tap_time = -1;
        
        % Re-connect MIDI device before each trial (prevents stale handle)
        clear midi_device;
        midi_device = mididevice(1);
        midireceive(midi_device);
        
        % Start playback and get the ACTUAL start time (when sound truly begins)
        audio_start = PsychPortAudio('Start', pahandle, 1, 0, 1);
        
        % Record taps while audio plays
        running = true;
        while running
            current_time = GetSecs - audio_start;
            
            % Stop if reached beat limit
            if current_time >= stop_time
                running = false;
                break;
            end
            
            % Check if audio ended naturally
            audio_status = PsychPortAudio('GetStatus', pahandle);
            if ~audio_status.Active
                running = false;
                break;
            end
            
            % Draw screen
            Screen('FillRect', window, [255 255 255]);
            
            Screen('DrawLine', window, [0 0 0], ...
                centerX - crossLength, centerY, centerX + crossLength, centerY, crossWidth);
            Screen('DrawLine', window, [0 0 0], ...
                centerX, centerY - crossLength, centerX, centerY + crossLength, crossWidth);
            
            Screen('TextSize', window, 28);
            DrawFormattedText(window, reverse_hebrew('הקישו עם הפעמה'), 'center', centerY + 150, [100 100 100]);
            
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
                PsychPortAudio('Stop', pahandle);
                ShowCursor;
                sca;  % Close PsychToolbox window
                error('User aborted experiment (ESC pressed)');
            end
            
            WaitSecs(0.001);
        end
        
        % Stop and close audio
        PsychPortAudio('Stop', pahandle);
        PsychPortAudio('Close', pahandle);
        
        % Get difficulty rating after each trial
        difficulty_rating = get_tapping_difficulty_rating(window, windowRect);
        
        % Save trial data
        tapping_data(i).trial = i;
        tapping_data(i).song_path = songPath;
        tapping_data(i).song_name = songName;
        tapping_data(i).bpm = bpm;
        tapping_data(i).num_beats = num_beats;
        tapping_data(i).song_duration = song_duration;
        tapping_data(i).trial_duration = GetSecs - trial_start;
        tapping_data(i).tap_times = tap_times;
        tapping_data(i).tap_source = 'MIDI';
        tapping_data(i).num_taps = length(tap_times);
        tapping_data(i).is_tempo_change = is_tempo_change;
        tapping_data(i).difficulty_rating = difficulty_rating;
        
        % Calculate ground truth beats
        if is_tempo_change
            % Special ground truth for tempo-changing stimuli
            tapping_data(i).ground_truth_beats = generate_tempo_change_ground_truth(is_tempo_change_straight);
            tapping_data(i).tempo_change_type = conditional_str(is_tempo_change_straight, 'straight', 'inverted');
            tapping_data(i).tempo_sections = get_tempo_sections(is_tempo_change_straight);
        else
            % Standard ground truth (constant BPM)
            ibi = 60 / bpm;
            if ~isempty(num_beats)
                tapping_data(i).ground_truth_beats = (0:num_beats-1) * ibi;
            else
                tapping_data(i).ground_truth_beats = 0:ibi:song_duration;
            end
            tapping_data(i).tempo_change_type = 'none';
            tapping_data(i).tempo_sections = [];
        end
        
        % Calculate inter-tap intervals
        if tapping_data(i).num_taps > 1
            tapping_data(i).inter_tap_intervals = diff(tapping_data(i).tap_times);
            tapping_data(i).mean_iti = mean(tapping_data(i).inter_tap_intervals);
            tapping_data(i).std_iti = std(tapping_data(i).inter_tap_intervals);
        else
            tapping_data(i).inter_tap_intervals = [];
            tapping_data(i).mean_iti = NaN;
            tapping_data(i).std_iti = NaN;
        end
        
        % Break screen between songs
        if i < length(song_list.randomized_list)
            break_msg = sprintf('קטע מוסיקלי %d מתוך %d הושלם.\n\n\nיש ללחוץ על מקש הרווח בשביל לעבור לקטע הבא.', ...
                i, length(song_list.randomized_list));
            show_ptb_text(window, windowRect, break_msg, true, 36);
        end
    end
    
    % Part 2 complete message
    completion_text = [...
        'חלק 2 הושלם!\n\n\n' ...
        'סיימת את חלק ההקשה!'];
    show_ptb_text(window, windowRect, completion_text, true, 38);
end


function [bpm, num_beats] = extract_bpm_and_beats(filename)
% Extract BPM and beat count from filename
% Handles both formats: "130BPM" and "BPM130"

    name_lower = lower(filename);
    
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


function ground_truth = generate_tempo_change_ground_truth(is_straight)
% GENERATE_TEMPO_CHANGE_GROUND_TRUTH - Generate beat times for tempo-changing stimuli
%
% Uses actual measured beat times (in milliseconds, converted to seconds)
% Straight and inverted versions have different beat timings

    if is_straight
        % STRAIGHT version: slow start → fast end (48 BPM → 240 BPM)
        ground_truth_ms = [0, 1250, 2500, 3750, 5000, 6250, 7500, 8750, 10000, 11250, ...
                           12500, 13750, 15000, 15750, 16500, 17250, 18000, 18750, 19500, 20250, ...
                           21000, 21750, 22500, 23250, 24000, 24500, 25000, 25500, 26000, 26500, ...
                           27000, 27500, 28000, 28500, 29000, 29500, 30000, 30375, 30750, 31125, ...
                           31500, 31875, 32250, 32625, 33000, 33375, 33750, 34125, 34500, 34875, ...
                           35250, 35625, 36000, 36375, 36750, 37125, 37500, 37875, 38250, 38625, ...
                           39000, 39250, 39500, 39750, 40000, 40250, 40500, 40750, 41000, 41250, ...
                           41500, 41750, 42000, 42250, 42500, 42750, 43000, 43250, 43500, 43750, ...
                           44000, 44250, 44500, 44750];
    else
        % INVERTED version: fast start → slow end (240 BPM → 48 BPM)
        ground_truth_ms = [0, 250, 500, 750, 1000, 1250, 1500, 1750, 2000, 2250, ...
                           2500, 2750, 3000, 3250, 3500, 3750, 4000, 4250, 4500, 4750, ...
                           5000, 5250, 5500, 5750, 6000, 6375, 6750, 7125, 7500, 7875, ...
                           8250, 8625, 9000, 9375, 9750, 10125, 10500, 10875, 11250, 11625, ...
                           12000, 12375, 12750, 13125, 13500, 13875, 14250, 14625, 15000, 15500, ...
                           16000, 16500, 17000, 17500, 18000, 18500, 19000, 19500, 20000, 20500, ...
                           21000, 21750, 22500, 23250, 24000, 24750, 25500, 26250, 27000, 27750, ...
                           28500, 29250, 30000, 31250, 32500, 33750, 35000, 36250, 37500, 38750, ...
                           40000, 41250, 42500, 43750];
    end
    
    % Convert to seconds
    ground_truth = ground_truth_ms / 1000;
    
    if is_straight
        fprintf('  Ground truth STRAIGHT: %d beats, duration: %.3f seconds\n', ...
            length(ground_truth), ground_truth(end));
    else
        fprintf('  Ground truth INVERTED: %d beats, duration: %.3f seconds\n', ...
            length(ground_truth), ground_truth(end));
    end
end


function sections = get_tempo_sections(is_straight)
% GET_TEMPO_SECTIONS - Return detailed info about each tempo section
%
% Returns struct array with:
%   .bars - bar range (e.g., [1 4])
%   .beats - beat range (e.g., [1 12])
%   .bpm - tempo for this section
%   .start_time - start time in seconds
%   .end_time - end time in seconds

    beats_per_bar = 3;
    bars_per_section = 4;
    beats_per_section = beats_per_bar * bars_per_section;
    
    if is_straight
        section_bpms = [48, 80, 120, 160, 160, 240, 240];
    else
        section_bpms = [240, 240, 160, 160, 120, 80, 48];
    end
    
    sections = struct('bars', {}, 'beats', {}, 'bpm', {}, 'start_time', {}, 'end_time', {});
    current_time = 0;
    
    for s = 1:length(section_bpms)
        bar_start = (s-1) * bars_per_section + 1;
        bar_end = s * bars_per_section;
        beat_start = (s-1) * beats_per_section + 1;
        beat_end = s * beats_per_section;
        
        bpm = section_bpms(s);
        ibi = 60 / bpm;
        section_duration = beats_per_section * ibi;
        
        sections(s).bars = [bar_start, bar_end];
        sections(s).beats = [beat_start, beat_end];
        sections(s).bpm = bpm;
        sections(s).start_time = current_time;
        sections(s).end_time = current_time + section_duration;
        
        current_time = current_time + section_duration;
    end
end


function result = conditional_str(condition, true_str, false_str)
% Simple conditional string helper
    if condition
        result = true_str;
    else
        result = false_str;
    end
end


function difficulty_rating = get_tapping_difficulty_rating(window, windowRect)
% GET_TAPPING_DIFFICULTY_RATING - Ask participant how hard it was to tap
%
% Shows the question "עד כמה קשה היה לך לתופף עם הקטע" with a slider
%
% Inputs:
%   window      - PTB window pointer
%   windowRect  - Screen rectangle
%
% Output:
%   difficulty_rating - Rating from 1-4 (1=very easy, 4=very hard)

    screenWidth = windowRect(3);
    screenHeight = windowRect(4);
    centerY = screenHeight / 2;
    
    white = [255 255 255];
    black = [0 0 0];
    gray = [128 128 128];
    
    % Question text
    question_text = 'עד כמה קשה היה לך לתופף עם הקטע?';
    
    % Setup keyboard
    KbName('UnifyKeyNames');
    escapeKey = KbName('ESCAPE');
    key1 = KbName('1!');
    key2 = KbName('2@');
    key3 = KbName('3#');
    key4 = KbName('4$');
    
    % Wait for rating
    rated = false;
    difficulty_rating = NaN;
    
    while ~rated
        % Draw screen
        Screen('FillRect', window, white);
        
        % Show question
        Screen('TextSize', window, 40);
        DrawFormattedText(window, reverse_hebrew(question_text), 'center', centerY * 0.3, black);
        
        % Draw slider for difficulty rating
        draw_difficulty_slider(window, windowRect, screenHeight);
        
        Screen('Flip', window);
        
        % Check for keyboard response
        [keyIsDown, ~, keyCode] = KbCheck(-1);
        
        if keyIsDown
            if keyCode(key1)
                difficulty_rating = 1;
                rated = true;
            elseif keyCode(key2)
                difficulty_rating = 2;
                rated = true;
            elseif keyCode(key3)
                difficulty_rating = 3;
                rated = true;
            elseif keyCode(key4)
                difficulty_rating = 4;
                rated = true;
            elseif keyCode(escapeKey)
                ShowCursor;
                sca;
                error('User aborted experiment (ESC pressed)');
            end
        end
        
        WaitSecs(0.016);
    end
    
    % Wait for key release (no feedback shown)
    while KbCheck(-1)
        WaitSecs(0.01);
    end
end


function draw_difficulty_slider(window, windowRect, screenHeight)
% DRAW_DIFFICULTY_SLIDER - Draw horizontal slider for difficulty rating
%
% 1 = קל מאוד (very easy)
% 2 = קל (easy)
% 3 = קשה (hard)
% 4 = קשה מאוד (very hard)

    screenWidth = windowRect(3);
    black = [0 0 0];
    gray = [128 128 128];
    
    sliderY = screenHeight * 0.4;
    sliderWidth = screenWidth * 0.6;
    sliderLeft = (screenWidth - sliderWidth) / 2;
    sliderRight = sliderLeft + sliderWidth;
    
    % Draw horizontal line
    Screen('DrawLine', window, gray, sliderLeft, sliderY, sliderRight, sliderY, 3);
    
    % Labels for 4 levels (reversed: 1=easy, 4=hard)
    labels = {'קל מאוד', 'קל', 'קשה', 'קשה מאוד'};
    
    % Draw 4 tick marks and labels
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
