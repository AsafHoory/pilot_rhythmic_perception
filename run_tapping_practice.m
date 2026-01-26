function practice_data = run_tapping_practice(window, windowRect, dirs, config, volume, params)
% RUN_TAPPING_PRACTICE - Tapping practice phase before main tapping task
%
% Includes experimenter demonstration followed by participant practice
%
% Inputs:
%   window      - PTB window pointer
%   windowRect  - Screen rectangle
%   dirs        - Directory paths struct
%   config      - Experiment configuration struct
%   volume      - Calibrated volume level
%   params      - Experiment parameters
%
% Output:
%   practice_data - Struct with practice tapping data

    % Initialize output
    practice_data = struct();
    
    %% === EXPERIMENTER DEMONSTRATION ===
    demo_instructions = [...
        'הדגמה של הנסיין\n\n\n' ...
        'כעת הנסיין יבצע הדגמה של ביצוע נכון של המשימה\n' ...
        'עליך לשים לב איך יש להקיש עם הפעמה.\n\n\n' ...
        'יש ללחוץ על מקש הרווח כאשר ברצונך להתחיל.'];
    
    show_ptb_text(window, windowRect, demo_instructions, true, 34);
    
    % Load experimenter demonstration file
    demo_files = dir(fullfile(dirs.practice_experimenter, '*.wav'));
    
    if ~isempty(demo_files)
        demo_file = demo_files(1);  % Use first file
        demo_path = fullfile(demo_file.folder, demo_file.name);
        [y_demo, Fs_demo] = audioread(demo_path);
        if size(y_demo, 2) > 1
            y_demo = y_demo(:, 1);
        end
        
        % Extract BPM from filename
        [demo_bpm, demo_num_beats] = extract_bpm_and_beats(demo_file.name);
        if isempty(demo_bpm)
            demo_bpm = 120;
        end
        if isempty(demo_num_beats)
            demo_num_beats = 20;
        end
        
        % Show "Listen to metronome" screen
        Screen('FillRect', window, [255 255 255]);
        Screen('TextSize', window, 36);
        DrawFormattedText(window, reverse_hebrew('הקשיבו למטרונום...'), 'center', 'center', [0 0 0]);
        Screen('Flip', window);
        
        % Play metronome
        play_metronome(demo_bpm, 8, volume, Fs_demo);
        
        % Play demonstration
        centerX = windowRect(3) / 2;
        centerY = windowRect(4) / 2;
        
        InitializePsychSound(1);
        pahandle = PsychPortAudio('Open', [], 1, 1, Fs_demo, 1);
        PsychPortAudio('Volume', pahandle, volume);
        PsychPortAudio('FillBuffer', pahandle, y_demo');
        PsychPortAudio('Start', pahandle, 1, 0, 1);
        start_time = GetSecs;
        
        ibi = 60 / demo_bpm;
        if ~isempty(demo_num_beats)
            stop_time = demo_num_beats * ibi;
        else
            stop_time = length(y_demo) / Fs_demo;
        end
        
        KbName('UnifyKeyNames');
        escapeKey = KbName('ESCAPE');
        
        while (GetSecs - start_time) < stop_time
            Screen('FillRect', window, [255 255 255]);
            
            % Draw fixation cross
            crossLength = 50;
            crossWidth = 8;
            Screen('DrawLine', window, [0 0 0], ...
                centerX - crossLength, centerY, centerX + crossLength, centerY, crossWidth);
            Screen('DrawLine', window, [0 0 0], ...
                centerX, centerY - crossLength, centerX, centerY + crossLength, crossWidth);
            
            Screen('TextSize', window, 28);
            DrawFormattedText(window, reverse_hebrew('הדגמה - שימו לב איך מקישים'), 'center', centerY + 150, [100 100 100]);
            
            Screen('Flip', window);
            
            % Check for escape
            [keyDown, ~, keyCode] = KbCheck(-1);
            if keyDown && keyCode(escapeKey)
                PsychPortAudio('Stop', pahandle);
                ShowCursor;
                sca;
                error('User aborted experiment (ESC pressed)');
            end
            
            WaitSecs(0.001);
        end
        
        PsychPortAudio('Stop', pahandle);
        PsychPortAudio('Close', pahandle);
        
        demo_complete_text = [...
            'ההדגמה הסתיימה.\n\n\n' ...
            'כעת תתרגלו את המשימה בעצמכם.\n\n\n' ...
            'יש ללחוץ על מקש הרווח בשביל להמשיך.'];
        show_ptb_text(window, windowRect, demo_complete_text, true, 36);
    else
        warning('No experimenter demonstration files found in: %s', dirs.practice_experimenter);
    end
    
    %% === LOAD PARTICIPANT PRACTICE STIMULI ===
    all_practice_files = dir(fullfile(dirs.practice, '*.wav'));
    
    if isempty(all_practice_files)
        warning('No practice files found in: %s', dirs.practice);
        show_ptb_text(window, windowRect, ...
            'אין קבצי תרגול זמינים.\n\nמדלגים על שלב התרגול.', true, 32);
        return;
    end
    
    % Separate files into with_metronome and no_metronome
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
    
    fprintf('Tapping practice files: %d with metronome, %d without\n', ...
        with_metronome_count, no_metronome_count);
    
    %% === INITIALIZE MIDI DEVICE ===
    midi_device = [];
    try
        midi_device = mididevice(1);
        midireceive(midi_device);
        fprintf('MIDI device connected.\n');
    catch ME
        error('Failed to connect to MIDI device: %s', ME.message);
    end
    
    %% === TAPPING PRACTICE ===
    tapping_trial_counter = 0;
        tapping_instructions = [...
            'תרגול: הקשה עם הפעמה\n\n\n' ...
            'מיד יושמעו מספר קטעי מוזיקה קצרים.\n\n' ...
            'יש להקיש יחד עם הפעמה באמצעות מכשיר התגובה.\n\n' ...
            'יש להתאמץ להישאר מסונכרנים עם הפעמה.\n\n\n' ...
            'לפני כל קטע, יושמעו 8 פעימות מטרונום שיעזרו לך בזיהוי הפעמה.'];
        
        show_ptb_text(window, windowRect, tapping_instructions, true, 32);
        
        % Create tapping order: with_metronome first, then no_metronome
        tapping_files = [];
        tapping_has_metronome = [];
        file_count = 0;
        
        for i = 1:with_metronome_count
            file_count = file_count + 1;
            tapping_files(file_count).name = with_metronome_files(i).name;
            tapping_files(file_count).folder = with_metronome_files(i).folder;
            tapping_has_metronome(file_count) = true;
        end
        
        for i = 1:no_metronome_count
            file_count = file_count + 1;
            tapping_files(file_count).name = no_metronome_files(i).name;
            tapping_files(file_count).folder = no_metronome_files(i).folder;
            tapping_has_metronome(file_count) = false;
        end
        
        total_tapping_files = file_count;
        
        for p = 1:total_tapping_files
            current_file = tapping_files(p);
            has_metronome = tapping_has_metronome(p);
            
            % Transition message when moving from metronome to non-metronome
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
            
            [bpm, num_beats] = extract_bpm_and_beats(current_file.name);
            
            if isempty(bpm)
                warning('Could not extract BPM from: %s. Using default 120 BPM.', current_file.name);
                bpm = 120;
            end
            
            if isempty(num_beats)
                warning('Could not extract beat count from: %s. Using default 20 beats.', current_file.name);
                num_beats = 20;
            end
            
            trial_text = sprintf('תרגול %d מתוך %d', p, total_tapping_files);
            show_ptb_text(window, windowRect, trial_text, false, 34);
            WaitSecs(1.0);
            
            % Pre-trial instruction
            pretrial_text = ['יש להתמקד בצלב אשר יופיע במרכז המסך.\n' ...
                            'יש ללחוץ על מקש הרווח בשביל להתחיל.'];
            show_ptb_text(window, windowRect, pretrial_text, true, 32);
            
            % Re-connect MIDI device
            clear midi_device;
            midi_device = mididevice(1);
            midireceive(midi_device);
            
            % Show "Listen to metronome" and play metronome
            Screen('FillRect', window, [255 255 255]);
            Screen('TextSize', window, 36);
            DrawFormattedText(window, reverse_hebrew('הקשיבו למטרונום...'), 'center', 'center', [0 0 0]);
            Screen('Flip', window);
            
            play_metronome(bpm, 8, volume, Fs);
            
            % Run practice tapping trial
            tap_times = run_practice_tapping_trial(window, windowRect, y, Fs, volume, bpm, num_beats, midi_device);
            
            % Save practice data
            tapping_trial_counter = tapping_trial_counter + 1;
            practice_data(tapping_trial_counter).trial = tapping_trial_counter;
            practice_data(tapping_trial_counter).song_name = current_file.name;
            practice_data(tapping_trial_counter).song_path = practice_path;
            practice_data(tapping_trial_counter).bpm = bpm;
            practice_data(tapping_trial_counter).num_beats = num_beats;
            practice_data(tapping_trial_counter).has_metronome_in_audio = has_metronome;
            practice_data(tapping_trial_counter).tap_times = tap_times;
            practice_data(tapping_trial_counter).num_taps = length(tap_times);
            practice_data(tapping_trial_counter).is_practice = true;
            
            % Calculate ground truth beats
            ibi = 60 / bpm;
            if ~isempty(num_beats)
                ground_truth = (0:num_beats-1) * ibi;
            else
                song_duration = length(y) / Fs;
                ground_truth = 0:ibi:song_duration;
            end
            practice_data(tapping_trial_counter).ground_truth_beats = ground_truth;
            practice_data(tapping_trial_counter).ibi = ibi;
            
            % Calculate inter-tap intervals
            if length(tap_times) > 1
                practice_data(tapping_trial_counter).inter_tap_intervals = diff(tap_times);
                practice_data(tapping_trial_counter).mean_iti = mean(diff(tap_times));
                practice_data(tapping_trial_counter).std_iti = std(diff(tap_times));
            else
                practice_data(tapping_trial_counter).inter_tap_intervals = [];
                practice_data(tapping_trial_counter).mean_iti = NaN;
                practice_data(tapping_trial_counter).std_iti = NaN;
            end
            
            % Calculate and show feedback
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
            
            practice_data(tapping_trial_counter).detected_beats = detected_beats;
            practice_data(tapping_trial_counter).beats_analyzed = num_beats_analyzed;
            
            % Show feedback
            feedback_text = sprintf('זיהית %d מתוך %d פעימות', detected_beats, num_beats_analyzed);
            show_ptb_text(window, windowRect, feedback_text, true, 38);
        end
    
    % Practice complete
    complete_text = [...
        'התרגול הושלם!\n\n\n' ...
        'כעת ניתן להתחיל בניסוי!\n\n\n' ...
        'יש ללחוץ על מקש הרווח כשברצונך להמשיך.'];
    
    show_ptb_text(window, windowRect, complete_text, true, 36);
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


function tap_times = run_practice_tapping_trial(window, windowRect, audio_data, sample_rate, volume, bpm, num_beats, midi_device)
% Practice tapping trial with MIDI input

    if nargin < 5 || isempty(volume)
        volume = 0.5;
    end

    centerX = windowRect(3) / 2;
    centerY = windowRect(4) / 2;
    
    ibi = 60 / bpm;
    
    if ~isempty(num_beats)
        stop_time = num_beats * ibi;
    else
        stop_time = length(audio_data) / sample_rate;
    end
    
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
            sca;
            error('User aborted experiment (ESC pressed)');
        end
        
        WaitSecs(0.001);
    end
    
    PsychPortAudio('Stop', pahandle);
    PsychPortAudio('Close', pahandle);
end
