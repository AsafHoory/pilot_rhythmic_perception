function rating_data = run_part1_continuous_rating(window, windowRect, song_list, params)
% RUN_PART1_CONTINUOUS_RATING - Part 1 of the experiment
%
% Discrete pleasure rating while listening to music.
% Participant uses keyboard (1-5) to rate pleasure at specific intervals.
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

    % Initialize output
    rating_data = struct;
    
    % Instructions for Part 1 (Hebrew - singular masculine)
    instructions_part1 = [...
        'חלק 1: דירוג הנאה\n\n' ...
        'בחלק זה, תקשיב לקטעי מוזיקה.\n\n' ...
        'לפני כל קטע, תשמע 8 פעימות מטרונום\n' ...
        'שיעזרו לך בזיהוי הקצב.\n\n' ...
        'במהלך ההאזנה, תתבקש לדרג את ההנאה שלך\n' ...
        'באמצעות מקשי המספרים במקלדת (1-5).\n\n' ...
        '1 = מוסיקה כלל לא נעימה\n' ...
        '5 = מוסיקה נעימה מאוד\n\n' ...
        'דרג מהר ככל האפשר כשמופיעה הבקשה.'];
    
    show_ptb_text(window, windowRect, instructions_part1, true, 32);
    
    % Ready screen
    show_ptb_text(window, windowRect, 'התכונן...\n\nהשיר הראשון יתחיל בקרוב. לחץ על רווח כדי להתחיל.', true, 40);
    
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
                
        % Run discrete rating (keyboard-based, use calibrated volume if available)
        if isfield(params, 'volume')
            volume = params.volume;
        else
            volume = 0.5;
        end
        
        if is_tempo_change
            % Use custom rating times for tempo-change stimuli
            pleasure_data = get_discrete_pleasure_rating_custom(y, Fs, window, windowRect, volume, custom_rating_times, song_duration);
        else
            % Standard rating with 10-part division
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
            show_ptb_text(window, windowRect, ...
                sprintf('שיר %d מתוך %d הושלם.\n\nלחץ על רווח לשיר הבא.', ...
                i, length(song_list.randomized_list)), true, 32);
        end
    end
    
    % Part 1 complete message
    show_ptb_text(window, windowRect, ...
        'חלק 1 הושלם!\n\nסיימת את משימת הדירוג.\n\nאנא לחץ על רווח להוראות נוספות.', ...
        true, 36);
end


function [bpm, num_beats] = extract_bpm_and_beats_from_name(filename)
% Extract BPM and beat count from filename
% Expected format: "Name_XXXbpm_YYbeats..." (e.g., "song_130BPM_100beats.wav")

    if isempty(filename)
        bpm = [];
        num_beats = [];
        return;
    end

    name_lower = lower(filename);
    
    % Extract BPM
    bpm_match = regexp(name_lower, '(\d+)\s*bpm', 'tokens');
    if ~isempty(bpm_match)
        bpm = str2double(bpm_match{1}{1});
    else
        bpm = [];
    end
    
    % Extract beat count
    beats_match = regexp(name_lower, '(\d+)\s*beats', 'tokens');
    if ~isempty(beats_match)
        num_beats = str2double(beats_match{1}{1});
    else
        num_beats = [];
    end
end



