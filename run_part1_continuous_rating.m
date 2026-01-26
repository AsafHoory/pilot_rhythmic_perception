function rating_data = run_part1_continuous_rating(window, windowRect, song_list, params)
% RUN_PART1_CONTINUOUS_RATING - Part 1 of the experiment
%
% Discrete pleasure rating while listening to music.
% Participant uses keyboard (1-4) to rate pleasure at specific intervals.
% Rating prompts appear in the middle of each of 10 parts of each excerpt.
%
% Inputs:
%   window      - PTB window pointer
%   windowRect  - Screen rectangle
%   song_list   - Struct with song information
%   params      - Experiment parameters struct
%
% Output:
%   rating_data - Struct array with rating data for each trial

    % #region agent log
    try
        fid = fopen('c:\Users\LENOVO\Desktop\thesis\pilot_rhythmic_perception\.cursor\debug.log', 'a');
        fprintf(fid, '%s\n', jsonencode(struct('location', 'run_part1_continuous_rating.m:17', 'message', 'Function entry', 'data', struct('has_window', ~isempty(window), 'has_params', ~isempty(params)), 'timestamp', posixtime(datetime('now')), 'sessionId', 'debug-session', 'hypothesisId', 'H5')));
        fclose(fid);
    catch
    end
    % #endregion

    % Initialize output
    rating_data = struct;
    
    % #region agent log
    try
        fid = fopen('c:\Users\LENOVO\Desktop\thesis\pilot_rhythmic_perception\.cursor\debug.log', 'a');
        fprintf(fid, '%s\n', jsonencode(struct('location', 'run_part1_continuous_rating.m:20', 'message', 'Before string concatenation', 'data', struct('rating_data_initialized', isstruct(rating_data)), 'timestamp', posixtime(datetime('now')), 'sessionId', 'debug-session', 'hypothesisId', 'H2')));
        fclose(fid);
    catch
    end
    % #endregion
    
    % Instructions for Part 1
    instructions_part1 =  [...
        'חלק 1: דירוג הנאה\n\n\n' ...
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
    
    
    % #region agent log
    try
        fid = fopen('c:\Users\LENOVO\Desktop\thesis\pilot_rhythmic_perception\.cursor\debug.log', 'a');
        fprintf(fid, '%s\n', jsonencode(struct('location', 'run_part1_continuous_rating.m:34', 'message', 'After string concatenation', 'data', struct('instructions_created', ~isempty(instructions_part1), 'instructions_size', size(instructions_part1)), 'timestamp', posixtime(datetime('now')), 'sessionId', 'debug-session', 'hypothesisId', 'H1')));
        fclose(fid);
    catch
    end
    % #endregion
    
    show_ptb_text(window, windowRect, instructions_part1, true, 30);
    
    % Ready screen
    ready_text = 'יש להכין את יד ימין על הספרות 1, 2, 3, 4';
    show_ptb_text(window, windowRect, ready_text, true, 32);
    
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
        
        % Extract BPM and num_beats from filename
        [~, songName, ~] = fileparts(songPath);
        
        % Pre-extract BPM and beats for trimming
        [bpm_pre, num_beats_pre] = extract_bpm_and_beats_from_name(songName);
        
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
        
        % Check if this is a tempo-changing stimulus
        is_tempo_change_straight = contains(lower(songName), 'tempochange_straight');
        is_tempo_change_inverted = contains(lower(songName), 'tempochange_inverted');
        is_tempo_change = is_tempo_change_straight || is_tempo_change_inverted;
        
        if is_tempo_change
            % Special handling for tempo-changing stimuli
            if is_tempo_change_straight
                bpm = 48;  % Starting BPM for metronome (slow start)
                % Rating times: 2000ms after each tempo transition (straight version)
                custom_rating_times = [2.000, 17.000, 26.000, 32.000, 41.000];  % seconds
                fprintf('Song %d: %s (TEMPO CHANGE STRAIGHT - ratings at 2s, 17s, 26s, 32s, 41s)\n', i, songName);
            else
                bpm = 240;  % Starting BPM for metronome (fast start)
                % Rating times: 2000ms after each tempo transition (inverted version)
                custom_rating_times = [2.000, 8.000, 17.000, 23.000, 32.000];  % seconds
                fprintf('Song %d: %s (TEMPO CHANGE INVERTED - ratings at 2s, 8s, 17s, 23s, 32s)\n', i, songName);
            end
            num_beats = 84;
            
            % Music duration from actual ground truth (include final beat to 45.000s)
            song_duration = 45.000;
        else
            % Standard stimulus
            [bpm, num_beats] = extract_bpm_and_beats_from_name(songName);
            if isempty(bpm)
                bpm = 120;
            end
            custom_rating_times = [];  % Use default 10-part division
            
            % Calculate song duration
            if ~isempty(num_beats)
                song_duration = num_beats * (60 / bpm);
            else
                song_duration = length(y) / Fs;
            end
        end
        
        % Show pre-trial instruction
        pretrial_text = ['יש להתמקד בצלב אשר יופיע במרכז המסך.\n' ...
                        'יש ללחוץ על מקש הרווח בשביל להתחיל.'];
        show_ptb_text(window, windowRect, pretrial_text, true, 32);
        
        % Show fixation before song
        show_ptb_fixation(window, windowRect, params.blank_time);
                
        % Run discrete rating (keyboard-based, use calibrated volume if available)
        % Note: Metronome is now concatenated within the rating function
        if isfield(params, 'volume')
            volume = params.volume;
        else
            volume = 0.5;
        end
        
        if is_tempo_change
            % Use custom rating times for tempo-change stimuli (Glass)
            pleasure_data = get_discrete_pleasure_rating_custom(y, Fs, window, windowRect, volume, custom_rating_times, song_duration, bpm, true, songName);
        else
            % Standard rating with 3 prompts per level (plus2, middle, minus2)
            pleasure_data = get_discrete_pleasure_rating(y, Fs, window, windowRect, volume, bpm, num_beats);
        end
        
        % Save trial data
        rating_data(i).trial = i;
        rating_data(i).song_path = songPath;
        rating_data(i).song_name = songName;
        rating_data(i).bpm = bpm;
        rating_data(i).num_beats = num_beats;
        rating_data(i).is_tempo_change = is_tempo_change;
        rating_data(i).pleasure_ratings = pleasure_data.ratings;
        rating_data(i).pleasure_timestamps = pleasure_data.timestamps;
        rating_data(i).response_times = pleasure_data.response_times;
        if isfield(pleasure_data, 'rating_parts')
            rating_data(i).rating_parts = pleasure_data.rating_parts;
        end
        valid_ratings = pleasure_data.ratings(~isnan(pleasure_data.ratings));
        if ~isempty(valid_ratings)
            rating_data(i).mean_pleasure = mean(valid_ratings);
        else
            rating_data(i).mean_pleasure = NaN;
        end
        rating_data(i).trial_duration = GetSecs - trial_start;
        
        % Brief break screen between songs
        if i < length(song_list.randomized_list)
            break_msg = sprintf('קטע מוסיקלי %d מתוך %d הושלם.\n\n\nיש ללחוץ על מקש הרווח בשביל להתקדם לקטע הבא.', ...
                i, length(song_list.randomized_list));
            show_ptb_text(window, windowRect, break_msg, true, 36);
        end
    end
    
    % Part 1 complete message
    completion_text = [...
        'חלק 1 הושלם!\n\n\n' ...
        'סיימת את משימת הדירוג.\n\n\n' ...
        'יש ללחוץ על מקש הרווח בשביל להמשיך.'];
    show_ptb_text(window, windowRect, completion_text, true, 38);
end


function [bpm, num_beats] = extract_bpm_and_beats_from_name(filename)
% Extract BPM and beat count from filename
% Handles both formats: "130BPM" and "BPM130"

    if isempty(filename)
        bpm = [];
        num_beats = [];
        return;
    end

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



