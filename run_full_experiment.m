
function run_full_experiment()
% RUN_FULL_EXPERIMENT - Main experiment script
%
% This experiment consists of two parts:
%   Part 1: Continuous Pleasure Rating
%           - Listen to music and rate pleasure (1-5) using mouse slider
%           - Rating is recorded every 1 second
%    
%   Part 2: Tapping with the Beat
%           - Listen to same music and tap along with the rhythm
%           - No pleasure rating, just tapping
%
% Uses Psychtoolbox for stimulus presentation (no MATLAB figures).

    %% ====== INITIALIZATION ======
    clc;
    close all;
    sca;  % Close any open PTB windows
    
    % Add all subfolders to MATLAB path
    rootDir = fileparts(mfilename('fullpath'));
    addpath(genpath(rootDir));
    
    % Get all directories and configuration
    dirs = get_directories();
    config = get_experiment_config();
    
    %% ====== GET EXPERIMENTER INPUT ======
    fprintf('=== BEAT EXPERIMENT ===\n\n');
    
    % Get participant info using GUI dialog
    prompt = {'Subject Number:', 'Session Number:'};
    dlgtitle = 'Beat Experiment - Subject Information';
    dims = [1 50];
    definput = {'', '1'};
    
    valid_input = false;
    while ~valid_input
        answer = inputdlg(prompt, dlgtitle, dims, definput);
        
        % Check if user cancelled
        if isempty(answer)
            error('Experiment cancelled by user.');
        end
        
        % Extract values
        participant_id = strtrim(answer{1});
        session_str = strtrim(answer{2});
        
        % Validate participant ID
        if isempty(participant_id)
            uiwait(msgbox('Subject Number cannot be empty. Please try again.', 'Invalid Input', 'error'));
            continue;
        end
        
        % Validate and convert session number
        session = str2double(session_str);
        if isnan(session) || session < 1 || mod(session, 1) ~= 0
            uiwait(msgbox('Session Number must be a positive integer. Please try again.', 'Invalid Input', 'error'));
            continue;
        end
        
        valid_input = true;
    end
    
    fprintf('Subject ID: %s\n', participant_id);
    fprintf('Session: %d\n', session);
    
    % Experiment parameters - use directories and config
    params.wav_folder = dirs.stimuli;
    params.log_folder = dirs.results;
    params.participant_id = participant_id;
    params.session = session;
    params.n_songs = config.n_songs;
    params.repeats = config.repeats;
    params.blank_time = config.blank_time;
    
    %% ====== GENERATE SONG LIST ======
    fprintf('\nLoading songs...\n');
    song_list = generate_song_list(params.wav_folder, params.n_songs, params.repeats);
    fprintf('Loaded %d songs with %d repeats = %d total trials per part.\n', ...
        params.n_songs, params.repeats, length(song_list.randomized_list));
    
    %% ====== SAVE EXPERIMENT INFO ======
    ExperimentInfo.participant = participant_id;
    ExperimentInfo.session = session;
    ExperimentInfo.params = params;
    ExperimentInfo.song_list = song_list;
    ExperimentInfo.start_time = datetime('now');
    
    % Create results filename
    results_base = sprintf('%s_session%d', participant_id, session);
    
    % Ensure results folder exists
    if ~exist(params.log_folder, 'dir')
        mkdir(params.log_folder);
    end
    
    % Save experiment info
    save(fullfile(params.log_folder, [results_base '_info.mat']), 'ExperimentInfo');
    
    %% ====== INITIALIZE PSYCHTOOLBOX ======
    fprintf('\nInitializing display...\n');
    
    % Suppress sync tests for debugging
    Screen('Preference', 'SkipSyncTests', 1);
    Screen('Preference', 'SuppressAllWarnings', 1);
    
    try
        % Get screen number (usually 0 for primary display)
        screenNumber = max(Screen('Screens'));
        
        % Define colors
        white = WhiteIndex(screenNumber);
        black = BlackIndex(screenNumber);
        
        % Open window (now with transparency enabled)
        [window, windowRect] = Screen('OpenWindow', screenNumber, white);
        
        % Set text properties - use font that supports Hebrew
        Screen('TextFont', window, 'Arial');
        Screen('TextSize', window, 36);
        Screen('TextStyle', window, 0);  % Normal style for better Hebrew rendering
        
        % Enable alpha blending for smooth graphics
        Screen('BlendFunction', window, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');
        
        % Hide cursor initially
        HideCursor(window);
        
        %% ====== WELCOME SCREEN ======
        % Screen 1: Welcome title (large)
        show_ptb_text(window, windowRect, 'ברוכים הבאים לניסוי.', true, 52);
        
        % Screen 2: Experiment overview
        overview_text = [...
            'בניסוי יושמעו מספר קטעים מוזיקליים.\n\n' ...
            'במהלך הניסוי נבקש ממך לדרג את הנאתך מהקטעים.\n' ...
            'לאחר מכן נבקש ממך לתופף יחד איתם.\n\n\n' ...
            'בכל שאלה שמתעוררת, יש לפנות לנסיין בשביל לקבל מענה.'];
        show_ptb_text(window, windowRect, overview_text, true, 34);
        
        %% ====== SOUND CALIBRATION ======
        if config.has_calibration
            volume = run_sound_calibration(window, windowRect, dirs);
            params.volume = volume;  % Store calibrated volume
        else
            params.volume = 0.5;  % Default volume if calibration is skipped
            fprintf('Calibration skipped. Using default volume: 50%%\n');
        end
        
        %% ====== PART 1: CONTINUOUS RATING ======
        fprintf('\n--- Starting Part 1: Continuous Rating ---\n');
        
        % Run rating practice immediately before rating task
        practice_data = struct();
        practice_data.rating = struct();
        if config.has_practice
            practice_data.rating = run_rating_practice(window, windowRect, dirs, config, volume);
        end
        
        rating_data = run_part1_continuous_rating(window, windowRect, song_list, params);
        
        % Save Part 1 data immediately
        save(fullfile(params.log_folder, [results_base '_part1_rating.mat']), 'rating_data', '-v7.3');
        fprintf('Part 1 data saved.\n');
        
        %% ====== REST PERIOD BETWEEN PARTS ======
        rest_text = [...
            'סיימת את חלק הדירוג!\n\n\n' ...
            'כעת זה הזמן לנוח קצת.\n\n' ...
            'לאחר המנוחה י לקרוא לנסיין.\n\n\n' ...
            'הנסיין יסביר לך על החלק הבא.'];
        
        show_ptb_text(window, windowRect, rest_text, true, 36);

        
        %% ====== PART 2: TAPPING ======
        fprintf('\n--- Starting Part 2: Tapping ---\n');
        
        % Run tapping practice immediately before tapping task
        practice_data.tapping = struct();
        if config.has_practice
            practice_data.tapping = run_tapping_practice(window, windowRect, dirs, config, volume, params);
        end
        
        % Re-randomize song list for Part 2
        song_list.randomized_list = song_list.randomized_list(randperm(length(song_list.randomized_list)));
        
        tapping_data = run_part2_tapping(window, windowRect, song_list, params);
        
        % Save Part 2 data immediately
        save(fullfile(params.log_folder, [results_base '_part2_tapping.mat']), 'tapping_data', '-v7.3');
        fprintf('Part 2 data saved.\n');
        
        %% ====== EXPERIMENT COMPLETE ======
        ExperimentInfo.end_time = datetime('now');
        ExperimentInfo.rating_data = rating_data;
        ExperimentInfo.tapping_data = tapping_data;
        ExperimentInfo.practice_data = practice_data;
        
        % Save complete experiment data
        save(fullfile(params.log_folder, [results_base '_complete.mat']), 'ExperimentInfo', 'rating_data', 'tapping_data', 'practice_data', '-v7.3');
        
        %% ====== EXPORT TO CSV ======
        export_data_to_csv(params.log_folder, results_base, rating_data, tapping_data, ExperimentInfo, practice_data);
        
        % Thank you screen
        thank_you_text = [...
            'הניסוי הושלם!\n\n\n' ...
            'תודה רבה על השתתפותך.\n\n\n' ...
            'יש לעדכן את הנסיין.'];
        
        show_ptb_text(window, windowRect, thank_you_text, true, 42);
        
        %% ====== CLEANUP ======
        ShowCursor;
        sca;  % Screen close all
        
        fprintf('\n=== EXPERIMENT FINISHED ===\n');
        fprintf('Data saved to: %s\n', params.log_folder);
        fprintf('Files created:\n');
        fprintf('  - %s_info.mat\n', results_base);
        fprintf('  - %s_part1_rating.mat\n', results_base);
        fprintf('  - %s_part2_tapping.mat\n', results_base);
        fprintf('  - %s_complete.mat\n', results_base);
        fprintf('  - %s_rating_data.csv\n', results_base);
        fprintf('  - %s_tapping_data.csv\n', results_base);
        fprintf('  - %s_summary.csv\n', results_base);
        
    catch ME
        % Error handling - make sure to close PTB window
        ShowCursor;
        sca;
        
        fprintf('\n!!! ERROR OCCURRED !!!\n');
        fprintf('Error message: %s\n', ME.message);
        fprintf('Error in: %s (line %d)\n', ME.stack(1).name, ME.stack(1).line);
        
        % Try to save any data we have
        try
            save(fullfile(params.log_folder, [results_base '_error_backup.mat']), ...
                'ExperimentInfo', '-v7.3');
            fprintf('Partial data saved to error backup file.\n');
        catch
            fprintf('Could not save backup data.\n');
        end
        
        rethrow(ME);
    end
end

