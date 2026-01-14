function config = get_experiment_config()
% GET_EXPERIMENT_CONFIG - Define experiment configuration
%
% Output:
%   config - Struct with experiment settings:
%            .n_songs           - Total number of songs in experiment
%            .n_groups          - Number of groups (songs with same characteristics)
%            .songs_per_group   - Number of songs in each group
%            .has_practice      - Whether to include practice phase (true/false)
%            .n_practice        - Number of practice excerpts
%            .blank_time        - Seconds between trials

    %% === SONG CONFIGURATION ===
    config.n_songs = 0;              % 0 = load ALL .wav files from Stimuli folder
    
    %% === CALIBRATION CONFIGURATION ===
    config.has_calibration = true;   % Include sound calibration? (true/false)
    
    %% === PRACTICE CONFIGURATION ===
    config.has_practice = true;      % Include practice phase? (true/false)
    config.n_practice = 1;           % Number of practice excerpts
    
    %% === TIMING CONFIGURATION ===
    config.blank_time = 2;           % Seconds between trials
    
    %% === REPEATS ===
    config.repeats = 1;              % Number of repeats per song
    
    %% === DISPLAY INFO ===
    fprintf('\n=== EXPERIMENT CONFIGURATION ===\n');
    if config.n_songs == 0
        fprintf('Songs: ALL files from Stimuli folder\n');
    else
        fprintf('Songs: %d\n', config.n_songs);
    end
    fprintf('Sound calibration: %s\n', string(config.has_calibration));
    fprintf('Practice phase: %s', string(config.has_practice));
    if config.has_practice
        fprintf(' (%d excerpts)\n', config.n_practice);
    else
        fprintf('\n');
    end
    fprintf('================================\n\n');
end

