function run_practice_only()
% RUN_PRACTICE_ONLY - Standalone practice phase
%
% Run only the practice phase (rating and tapping practice).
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
    fprintf('=== PRACTICE PHASE ===\n\n');
    
    % Get participant info using GUI
    prompt = {'Subject Number:', 'Session Number:'};
    dlgtitle = 'Practice Phase';
    dims = [1 50];
    definput = {'practice', '1'};
    
    valid_input = false;
    while ~valid_input
        answer = inputdlg(prompt, dlgtitle, dims, definput);
        
        if isempty(answer)
            error('Practice cancelled by user.');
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
    
    %% ====== LOAD CALIBRATED VOLUME ======
    calibration_file = fullfile(dirs.results, 'calibration_volume.mat');
    if exist(calibration_file, 'file')
        load(calibration_file, 'volume');
        fprintf('Loaded calibrated volume: %.2f\n', volume);
    else
        volume = 0.5;
        fprintf('No calibration found. Using default volume: %.2f\n', volume);
    end
    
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
        show_ptb_text(window, windowRect, 'שלב התרגול', true, 48);
        
        %% ====== PRACTICE PHASE ======
        % Create params structure for tapping practice
        params.blank_time = config.blank_time;
        params.volume = volume;
        
        % Initialize practice data structure
        practice_data = struct();
        
        % Run rating practice
        practice_data.rating = run_rating_practice(window, windowRect, dirs, config, volume);
        
        % Run tapping practice
        practice_data.tapping = run_tapping_practice(window, windowRect, dirs, config, volume, params);
        
        %% ====== SAVE PRACTICE DATA ======
        results_base = sprintf('%s_session%d_practice', participant_id, session);
        practice_file = fullfile(dirs.results, [results_base '.mat']);
        save(practice_file, 'practice_data', '-v7.3');
        
        fprintf('\nPractice complete!\n');
        fprintf('Data saved to: %s\n', practice_file);
        
        %% ====== COMPLETION MESSAGE ======
        show_ptb_text(window, windowRect, 'התרגול הושלם!\n\nתודה רבה.', true, 40);
        
        %% ====== CLEANUP ======
        ShowCursor;
        sca;
        
    catch ME
        ShowCursor;
        sca;
        
        fprintf('\n!!! ERROR OCCURRED !!!\n');
        fprintf('Error message: %s\n', ME.message);
        fprintf('Error in: %s (line %d)\n', ME.stack(1).name, ME.stack(1).line);
        
        rethrow(ME);
    end
end





