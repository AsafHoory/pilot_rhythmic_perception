function run_rating_only()
% RUN_RATING_ONLY - Standalone rating phase (Part 1)
%
% Run only the rating phase independently.
% Will load calibrated volume if available, otherwise use default.

    %% ====== INITIALIZATION ======
    clc;
    close all;
    sca;
    
    % Add all subfolders to MATLAB path
    rootDir = fileparts(mfilename('fullpath'));
    addpath(genpath(rootDir));
    
    % Get directories and config
    dirs = get_directories();
    config = get_experiment_config();
    
    %% ====== GET INPUT ======
    fprintf('=== RATING PHASE (PART 1) ===\n\n');
    
    % Get participant info using GUI
    prompt = {'Subject Number:', 'Session Number:'};
    dlgtitle = 'Rating Phase - Subject Information';
    dims = [1 50];
    definput = {'', '1'};
    
    valid_input = false;
    while ~valid_input
        answer = inputdlg(prompt, dlgtitle, dims, definput);
        
        if isempty(answer)
            error('Rating phase cancelled by user.');
        end
        
        participant_id = strtrim(answer{1});
        session_str = strtrim(answer{2});
        
        if isempty(participant_id)
            uiwait(msgbox('Subject Number cannot be empty. Please try again.', 'Invalid Input', 'error'));
            continue;
        end
        
        session = str2double(session_str);
        if isnan(session) || session < 1 || mod(session, 1) ~= 0
            uiwait(msgbox('Session Number must be a positive integer. Please try again.', 'Invalid Input', 'error'));
            continue;
        end
        
        valid_input = true;
    end
    
    fprintf('Subject ID: %s\n', participant_id);
    fprintf('Session: %d\n', session);
    
    %% ====== SETUP PARAMETERS ======
    params.wav_folder = dirs.stimuli;
    params.log_folder = dirs.results;
    params.participant_id = participant_id;
    params.session = session;
    params.n_songs = config.n_songs;
    params.repeats = config.repeats;
    params.blank_time = config.blank_time;
    
    %% ====== LOAD CALIBRATED VOLUME ======
    calibration_file = fullfile(dirs.results, 'calibration_volume.mat');
    if exist(calibration_file, 'file')
        load(calibration_file, 'volume');
        params.volume = volume;
        fprintf('Loaded calibrated volume: %.2f\n', volume);
    else
        params.volume = 0.5;
        fprintf('No calibration found. Using default volume: %.2f\n', params.volume);
    end
    
    %% ====== GENERATE SONG LIST ======
    fprintf('\nLoading songs...\n');
    song_list = generate_song_list(params.wav_folder, params.n_songs, params.repeats);
    fprintf('Loaded %d songs with %d repeats = %d total trials.\n', ...
        params.n_songs, params.repeats, length(song_list.randomized_list));
    
    %% ====== SAVE EXPERIMENT INFO ======
    results_base = sprintf('%s_session%d_rating', participant_id, session);
    
    ExperimentInfo.participant = participant_id;
    ExperimentInfo.session = session;
    ExperimentInfo.params = params;
    ExperimentInfo.song_list = song_list;
    ExperimentInfo.start_time = datetime('now');
    ExperimentInfo.phase = 'rating_only';
    
    if ~exist(params.log_folder, 'dir')
        mkdir(params.log_folder);
    end
    
    save(fullfile(params.log_folder, [results_base '_info.mat']), 'ExperimentInfo');
    
    %% ====== INITIALIZE PSYCHTOOLBOX ======
    fprintf('\nInitializing display...\n');
    
    Screen('Preference', 'SkipSyncTests', 1);
    Screen('Preference', 'SuppressAllWarnings', 1);
    
    try
        screenNumber = max(Screen('Screens'));
        white = WhiteIndex(screenNumber);
        
        [window, windowRect] = Screen('OpenWindow', screenNumber, white);
        
        Screen('TextFont', window, 'Arial');
        Screen('TextSize', window, 36);
        Screen('BlendFunction', window, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');
        
        HideCursor(window);
        
        %% ====== WELCOME ======
        show_ptb_text(window, windowRect, 'חלק 1: דירוג הנאה', true, 48);
        
        %% ====== OPTIONAL: PRACTICE PHASE ======
        % Run rating practice before main task
        practice_data = struct();
        if config.has_practice
            practice_data.rating = run_rating_practice(window, windowRect, dirs, config, params.volume);
        end
        
        %% ====== RATING PHASE ======
        fprintf('\n--- Starting Part 1: Rating ---\n');
        
        rating_data = run_part1_continuous_rating(window, windowRect, song_list, params);
        
        % Save rating data
        save(fullfile(params.log_folder, [results_base '_data.mat']), 'rating_data', '-v7.3');
        fprintf('Rating data saved.\n');
        
        %% ====== EXPORT TO CSV ======
        ExperimentInfo.end_time = datetime('now');
        ExperimentInfo.rating_data = rating_data;
        
        % Create dummy tapping_data for export function
        tapping_data = struct([]);
        
        export_data_to_csv(params.log_folder, results_base, rating_data, tapping_data, ExperimentInfo, practice_data);
        
        %% ====== COMPLETION MESSAGE ======
        show_ptb_text(window, windowRect, 'חלק הדירוג הושלם!\n\nתודה רבה.', true, 40);
        
        %% ====== CLEANUP ======
        ShowCursor;
        sca;
        
        fprintf('\n=== RATING PHASE FINISHED ===\n');
        fprintf('Data saved to: %s\n', params.log_folder);
        fprintf('Files created:\n');
        fprintf('  - %s_info.mat\n', results_base);
        fprintf('  - %s_data.mat\n', results_base);
        fprintf('  - %s_rating_data.csv\n', results_base);
        fprintf('  - %s_summary.csv\n', results_base);
        
    catch ME
        ShowCursor;
        sca;
        
        fprintf('\n!!! ERROR OCCURRED !!!\n');
        fprintf('Error message: %s\n', ME.message);
        fprintf('Error in: %s (line %d)\n', ME.stack(1).name, ME.stack(1).line);
        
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





