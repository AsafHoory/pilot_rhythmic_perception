function run_calibration_only()
% RUN_CALIBRATION_ONLY - Standalone sound calibration
%
% Run only the sound calibration phase and save the calibrated volume.
% The volume setting will be saved to Results/calibration_volume.mat

    %% ====== INITIALIZATION ======
    clc;
    close all;
    sca;
    
    % Add all subfolders to MATLAB path
    rootDir = fileparts(mfilename('fullpath'));
    addpath(genpath(rootDir));
    
    % Get directories
    dirs = get_directories();
    
    %% ====== GET INPUT ======
    fprintf('=== SOUND CALIBRATION ===\n\n');
    
    % Get participant info using GUI
    prompt = {'Subject Number (optional):'};
    dlgtitle = 'Sound Calibration';
    dims = [1 50];
    definput = {'calibration'};
    
    answer = inputdlg(prompt, dlgtitle, dims, definput);
    if isempty(answer)
        fprintf('Calibration cancelled.\n');
        return;
    end
    
    participant_id = strtrim(answer{1});
    if isempty(participant_id)
        participant_id = 'calibration';
    end
    
    fprintf('Participant ID: %s\n', participant_id);
    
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
        show_ptb_text(window, windowRect, 'כיול עוצמת השמע', true, 48);
        
        %% ====== SOUND CALIBRATION ======
        volume = run_sound_calibration(window, windowRect, dirs);
        
        %% ====== SAVE CALIBRATION ======
        calibration_file = fullfile(dirs.results, 'calibration_volume.mat');
        save(calibration_file, 'volume', 'participant_id');
        
        fprintf('\nCalibration complete!\n');
        fprintf('Calibrated volume: %.2f\n', volume);
        fprintf('Saved to: %s\n', calibration_file);
        
        %% ====== COMPLETION MESSAGE ======
        completion_text = sprintf('כיול הושלם!\n\nעוצמה: %.0f%%\n\nהגדרה זו נשמרה.', volume * 100);
        show_ptb_text(window, windowRect, completion_text, true, 40);
        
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





