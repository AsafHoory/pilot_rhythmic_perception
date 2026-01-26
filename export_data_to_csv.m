function export_data_to_csv(output_folder, results_base, rating_data, tapping_data, ExperimentInfo, practice_data)
% EXPORT_DATA_TO_CSV - Export experiment data to CSV files
%
% Creates CSV files:
%   1. *_rating_data.csv - Continuous pleasure ratings (one row per time sample)
%   2. *_tapping_data.csv - Tap times with BPM and ground truth beats
%   3. *_summary.csv - Summary statistics per trial
%
% Inputs:
%   output_folder   - Directory to save CSV files
%   results_base    - Base filename (e.g., 'participant1_session1')
%   rating_data     - Struct array from Part 1
%   tapping_data    - Struct array from Part 2
%   ExperimentInfo  - Experiment info struct
%   practice_data   - (Optional) Struct with practice rating and tapping data

    fprintf('\nExporting data to CSV...\n');
    
    participant = ExperimentInfo.participant;
    session = ExperimentInfo.session;
    
    % Check if practice data was provided
    has_practice = nargin >= 6 && ~isempty(practice_data) && isstruct(practice_data);
    
    %% === 1. EXPORT RATING DATA (Long format) ===
    % One row per rating sample - includes practice data
    rating_csv_path = fullfile(output_folder, [results_base '_rating_data.csv']);
    
    % Build rating data table
    rating_rows = {};
    row_idx = 1;
    
    % Add practice rating data first
    if has_practice && isfield(practice_data, 'rating') && ~isempty(practice_data.rating)
        for i = 1:length(practice_data.rating)
            if isfield(practice_data.rating(i), 'pleasure_ratings') && ~isempty(practice_data.rating(i).pleasure_ratings)
                n_samples = length(practice_data.rating(i).pleasure_ratings);
                for s = 1:n_samples
                    rating_rows{row_idx, 1} = participant;
                    rating_rows{row_idx, 2} = session;
                    rating_rows{row_idx, 3} = practice_data.rating(i).trial;
                    rating_rows{row_idx, 4} = practice_data.rating(i).song_name;
                    rating_rows{row_idx, 5} = practice_data.rating(i).pleasure_timestamps(s);
                    rating_rows{row_idx, 6} = practice_data.rating(i).pleasure_ratings(s);
                    
                    % Add rating appearance times for practice
                    rating_rows{row_idx, 7} = NaN;  % planned (practice uses fixed times)
                    rating_rows{row_idx, 8} = true;  % is_practice
                    rating_rows{row_idx, 9} = 'practice';  % rating_type
                    rating_rows{row_idx, 10} = NaN;  % actual (not tracked in practice)
                    row_idx = row_idx + 1;
                end
            end
        end
    end
    
    % Add main experiment rating data
    for i = 1:length(rating_data)
        if isfield(rating_data(i), 'pleasure_ratings') && ~isempty(rating_data(i).pleasure_ratings)
            n_samples = length(rating_data(i).pleasure_ratings);
            for s = 1:n_samples
                rating_rows{row_idx, 1} = participant;
                rating_rows{row_idx, 2} = session;
                rating_rows{row_idx, 3} = rating_data(i).trial;
                rating_rows{row_idx, 4} = rating_data(i).song_name;
                rating_rows{row_idx, 5} = rating_data(i).pleasure_timestamps(s);
                rating_rows{row_idx, 6} = rating_data(i).pleasure_ratings(s);
                
                % Add rating appearance times (planned and actual)
                if isfield(rating_data(i), 'rating_appearance_times_planned') && s <= length(rating_data(i).rating_appearance_times_planned)
                    rating_rows{row_idx, 7} = rating_data(i).rating_appearance_times_planned(s);
                else
                    rating_rows{row_idx, 7} = NaN;
                end
                
                if isfield(rating_data(i), 'rating_appearance_times_actual') && s <= length(rating_data(i).rating_appearance_times_actual)
                    rating_rows{row_idx, 10} = rating_data(i).rating_appearance_times_actual(s);
                else
                    rating_rows{row_idx, 10} = NaN;
                end
                
                rating_rows{row_idx, 8} = false;  % is_practice
                
                % Add rating type (plus2 or minus2)
                if isfield(rating_data(i), 'rating_types') && s <= length(rating_data(i).rating_types)
                    rating_rows{row_idx, 9} = rating_data(i).rating_types{s};
                else
                    rating_rows{row_idx, 9} = 'unknown';
                end
                
                row_idx = row_idx + 1;
            end
        end
    end
    
    if ~isempty(rating_rows)
        rating_table = cell2table(rating_rows, 'VariableNames', ...
            {'participant', 'session', 'trial', 'song_name', 'timestamp_sec', 'pleasure_rating', 'rating_appearance_planned_sec', 'is_practice', 'rating_type', 'rating_appearance_actual_sec'});
        writetable(rating_table, rating_csv_path);
        fprintf('  Saved: %s\n', rating_csv_path);
    else
        fprintf('  Warning: No rating data to export\n');
    end
    
    %% === 2. EXPORT TAPPING DATA (Long format) ===
    % One row per tap event - includes BPM and ground truth
    tapping_csv_path = fullfile(output_folder, [results_base '_tapping_data.csv']);
    
    tap_rows = {};
    row_idx = 1;
    
    % Add practice tapping data first
    if has_practice && isfield(practice_data, 'tapping') && ~isempty(practice_data.tapping)
        for i = 1:length(practice_data.tapping)
            trial_data = practice_data.tapping(i);
            
            % Extract BPM from filename if not already in struct
            if isfield(trial_data, 'bpm') && ~isempty(trial_data.bpm)
                bpm = trial_data.bpm;
            else
                [bpm, ~] = extract_bpm_and_beats_from_name(trial_data.song_name);
            end
            
            % Get num_beats
            if isfield(trial_data, 'num_beats') && ~isempty(trial_data.num_beats)
                num_beats = trial_data.num_beats;
            else
                [~, num_beats] = extract_bpm_and_beats_from_name(trial_data.song_name);
            end
            
            % Calculate ground truth
            if ~isempty(bpm) && ~isempty(num_beats)
                ibi = 60 / bpm;
                ground_truth_str = format_ground_truth((0:num_beats-1) * ibi, num_beats);
            else
                ground_truth_str = '';
            end
            
            if isfield(trial_data, 'tap_times') && ~isempty(trial_data.tap_times)
                n_taps = length(trial_data.tap_times);
                for t = 1:n_taps
                    tap_rows{row_idx, 1} = participant;
                    tap_rows{row_idx, 2} = session;
                    tap_rows{row_idx, 3} = trial_data.trial;
                    tap_rows{row_idx, 4} = trial_data.song_name;
                    tap_rows{row_idx, 5} = bpm;
                    tap_rows{row_idx, 6} = num_beats;
                    tap_rows{row_idx, 7} = t;  % tap number
                    tap_rows{row_idx, 8} = trial_data.tap_times(t);
                tap_rows{row_idx, 9} = ground_truth_str;
                tap_rows{row_idx, 10} = true;  % is_practice
                
                % Add difficulty rating (only for main experiment, not practice)
                tap_rows{row_idx, 11} = NaN;
                
                row_idx = row_idx + 1;
                end
            else
                % Record trial with no taps
                tap_rows{row_idx, 1} = participant;
                tap_rows{row_idx, 2} = session;
                tap_rows{row_idx, 3} = trial_data.trial;
                tap_rows{row_idx, 4} = trial_data.song_name;
                tap_rows{row_idx, 5} = bpm;
                tap_rows{row_idx, 6} = num_beats;
                tap_rows{row_idx, 7} = 0;
                tap_rows{row_idx, 8} = NaN;
                tap_rows{row_idx, 9} = ground_truth_str;
                tap_rows{row_idx, 10} = true;
                tap_rows{row_idx, 11} = NaN;
                row_idx = row_idx + 1;
            end
        end
    end
    
    % Add main experiment tapping data
    for i = 1:length(tapping_data)
        trial_data = tapping_data(i);
        
        % Extract BPM from filename if not already in struct
        if isfield(trial_data, 'bpm') && ~isempty(trial_data.bpm)
            bpm = trial_data.bpm;
        else
            [bpm, ~] = extract_bpm_and_beats_from_name(trial_data.song_name);
        end
        
        % Get num_beats
        if isfield(trial_data, 'num_beats') && ~isempty(trial_data.num_beats)
            num_beats = trial_data.num_beats;
        else
            [~, num_beats] = extract_bpm_and_beats_from_name(trial_data.song_name);
        end
        
        % Calculate ground truth
        if ~isempty(bpm) && ~isempty(num_beats)
            ibi = 60 / bpm;
            ground_truth_str = format_ground_truth((0:num_beats-1) * ibi, num_beats);
        else
            ground_truth_str = '';
        end
        
        if isfield(trial_data, 'tap_times') && ~isempty(trial_data.tap_times)
            n_taps = length(trial_data.tap_times);
            for t = 1:n_taps
                tap_rows{row_idx, 1} = participant;
                tap_rows{row_idx, 2} = session;
                tap_rows{row_idx, 3} = trial_data.trial;
                tap_rows{row_idx, 4} = trial_data.song_name;
                tap_rows{row_idx, 5} = bpm;
                tap_rows{row_idx, 6} = num_beats;
                tap_rows{row_idx, 7} = t;  % tap number
                tap_rows{row_idx, 8} = trial_data.tap_times(t);
                tap_rows{row_idx, 9} = ground_truth_str;
                tap_rows{row_idx, 10} = false;  % is_practice
                
                % Add difficulty rating (same for all taps in a trial)
                if isfield(trial_data, 'difficulty_rating')
                    tap_rows{row_idx, 11} = trial_data.difficulty_rating;
                else
                    tap_rows{row_idx, 11} = NaN;
                end
                
                row_idx = row_idx + 1;
            end
        else
            % Record trial with no taps
            tap_rows{row_idx, 1} = participant;
            tap_rows{row_idx, 2} = session;
            tap_rows{row_idx, 3} = trial_data.trial;
            tap_rows{row_idx, 4} = trial_data.song_name;
            tap_rows{row_idx, 5} = bpm;
            tap_rows{row_idx, 6} = num_beats;
            tap_rows{row_idx, 7} = 0;
            tap_rows{row_idx, 8} = NaN;
            tap_rows{row_idx, 9} = ground_truth_str;
            tap_rows{row_idx, 10} = false;
            
            % Add difficulty rating
            if isfield(trial_data, 'difficulty_rating')
                tap_rows{row_idx, 11} = trial_data.difficulty_rating;
            else
                tap_rows{row_idx, 11} = NaN;
            end
            
            row_idx = row_idx + 1;
        end
    end
    
    if ~isempty(tap_rows)
        tapping_table = cell2table(tap_rows, 'VariableNames', ...
            {'participant', 'session', 'trial', 'song_name', 'bpm', 'num_beats', 'tap_number', 'tap_time_sec', 'ground_truth_beats', 'is_practice', 'difficulty_rating'});
        writetable(tapping_table, tapping_csv_path);
        fprintf('  Saved: %s\n', tapping_csv_path);
    else
        fprintf('  Warning: No tapping data to export\n');
    end
    
    %% === 3. EXPORT SUMMARY DATA (One row per trial) ===
    summary_csv_path = fullfile(output_folder, [results_base '_summary.csv']);
    
    summary_rows = {};
    row_idx = 1;
    
    % Add practice tapping summary
    if has_practice && isfield(practice_data, 'tapping') && ~isempty(practice_data.tapping)
        for i = 1:length(practice_data.tapping)
            trial_data = practice_data.tapping(i);
            summary_rows{row_idx, 1} = participant;
            summary_rows{row_idx, 2} = session;
            summary_rows{row_idx, 3} = trial_data.trial;
            summary_rows{row_idx, 4} = trial_data.song_name;
            
            % BPM
            if isfield(trial_data, 'bpm')
                summary_rows{row_idx, 5} = trial_data.bpm;
            else
                summary_rows{row_idx, 5} = NaN;
            end
            
            % Num beats
            if isfield(trial_data, 'num_beats') && ~isempty(trial_data.num_beats)
                summary_rows{row_idx, 6} = trial_data.num_beats;
            else
                summary_rows{row_idx, 6} = NaN;
            end
            
            % Num taps
            if isfield(trial_data, 'num_taps')
                summary_rows{row_idx, 7} = trial_data.num_taps;
            else
                summary_rows{row_idx, 7} = 0;
            end
            
            % Mean ITI
            if isfield(trial_data, 'mean_iti')
                summary_rows{row_idx, 8} = trial_data.mean_iti;
            else
                summary_rows{row_idx, 8} = NaN;
            end
            
            % Std ITI
            if isfield(trial_data, 'std_iti')
                summary_rows{row_idx, 9} = trial_data.std_iti;
            else
                summary_rows{row_idx, 9} = NaN;
            end
            
            summary_rows{row_idx, 10} = NaN;  % mean_pleasure (not for tapping)
            summary_rows{row_idx, 11} = true;  % is_practice
            summary_rows{row_idx, 12} = NaN;  % difficulty_rating (not for practice)
            
            row_idx = row_idx + 1;
        end
    end
    
    % Get max number of trials from main experiment
    n_rating_trials = length(rating_data);
    n_tapping_trials = length(tapping_data);
    n_trials = max(n_rating_trials, n_tapping_trials);
    
    for i = 1:n_trials
        summary_rows{row_idx, 1} = participant;
        summary_rows{row_idx, 2} = session;
        summary_rows{row_idx, 3} = i;  % trial
        
        % Song name
        if i <= n_tapping_trials && isfield(tapping_data(i), 'song_name')
            summary_rows{row_idx, 4} = tapping_data(i).song_name;
        elseif i <= n_rating_trials && isfield(rating_data(i), 'song_name')
            summary_rows{row_idx, 4} = rating_data(i).song_name;
        else
            summary_rows{row_idx, 4} = '';
        end
        
        % BPM
        if i <= n_tapping_trials && isfield(tapping_data(i), 'bpm')
            summary_rows{row_idx, 5} = tapping_data(i).bpm;
        else
            summary_rows{row_idx, 5} = NaN;
        end
        
        % Num beats
        if i <= n_tapping_trials && isfield(tapping_data(i), 'num_beats') && ~isempty(tapping_data(i).num_beats)
            summary_rows{row_idx, 6} = tapping_data(i).num_beats;
        else
            summary_rows{row_idx, 6} = NaN;
        end
        
        % Tapping columns
        if i <= n_tapping_trials && isfield(tapping_data(i), 'num_taps')
            summary_rows{row_idx, 7} = tapping_data(i).num_taps;
            summary_rows{row_idx, 8} = tapping_data(i).mean_iti;
            summary_rows{row_idx, 9} = tapping_data(i).std_iti;
        else
            summary_rows{row_idx, 7} = NaN;
            summary_rows{row_idx, 8} = NaN;
            summary_rows{row_idx, 9} = NaN;
        end
        
        % Rating columns
        if i <= n_rating_trials && isfield(rating_data(i), 'mean_pleasure')
            summary_rows{row_idx, 10} = rating_data(i).mean_pleasure;
        else
            summary_rows{row_idx, 10} = NaN;
        end
        
        summary_rows{row_idx, 11} = false;  % is_practice
        
        % Difficulty rating (from tapping)
        if i <= n_tapping_trials && isfield(tapping_data(i), 'difficulty_rating')
            summary_rows{row_idx, 12} = tapping_data(i).difficulty_rating;
        else
            summary_rows{row_idx, 12} = NaN;
        end
        
        row_idx = row_idx + 1;
    end
    
    if ~isempty(summary_rows)
        summary_table = cell2table(summary_rows, 'VariableNames', ...
            {'participant', 'session', 'trial', 'song_name', 'bpm', 'num_beats', ...
             'num_taps', 'mean_iti_sec', 'std_iti_sec', 'mean_pleasure', 'is_practice', 'difficulty_rating'});
        writetable(summary_table, summary_csv_path);
        fprintf('  Saved: %s\n', summary_csv_path);
    else
        fprintf('  Warning: No summary data to export\n');
    end
    
    fprintf('CSV export complete.\n');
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


function gt_str = format_ground_truth(beats, num_beats)
% Format ground truth beats as a semicolon-separated string
% Limits to exactly num_beats

    if isempty(beats) || isempty(num_beats)
        gt_str = '';
        return;
    end
    
    % Limit to specified number of beats
    beats = beats(1:min(length(beats), num_beats));
    
    % Format as string with 3 decimal places
    gt_str = sprintf('%.3f;', beats);
    gt_str = gt_str(1:end-1);  % Remove trailing semicolon
end
