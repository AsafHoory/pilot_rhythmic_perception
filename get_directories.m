function dirs = get_directories()
% GET_DIRECTORIES - Returns all directory paths for the experiment
%
% Output:
%   dirs - Struct with all directory paths:
%          .base        - Base experiment folder
%          .stimuli     - Folder containing WAV files
%          .results     - Folder for saving results
%          .questions   - Folder containing rating images
%          .practice    - Folder containing practice excerpts

    % Base experiment folder - dynamically get the directory of this script
    dirs.base = fileparts(mfilename('fullpath'));
    
    % Stimuli folder (WAV files)
    dirs.stimuli = fullfile(dirs.base, 'Stimuli');
    
    % Practice folder (practice excerpts)
    dirs.practice = fullfile(dirs.base, 'Practice_stimuli');
    
    % Practice experimenter folder (experimenter demonstration)
    dirs.practice_experimenter = fullfile(dirs.base, 'practice_experimenter');
    
    % Calibration folder (WAV files)
    dirs.Calibration_stimuli = fullfile(dirs.base, 'Calibration_stimuli');
    
    % Results folder (output data)
    dirs.results = fullfile(dirs.base, 'Results');
    
    % Questions folder (rating images)
    dirs.questions = fullfile(dirs.base, 'Questions');
    
    % Verify/create folders
    if ~exist(dirs.stimuli, 'dir')
        warning('Stimuli folder not found: %s', dirs.stimuli);
    end
   
    if ~exist(dirs.practice, 'dir')
        mkdir(dirs.practice);
        fprintf('Created practice folder: %s\n', dirs.practice);
    end
    
    if ~exist(dirs.Calibration_stimuli, 'dir')
        mkdir(dirs.Calibration_stimuli);
        fprintf('Created calibration folder: %s\n', dirs.Calibration_stimuli);
    end
    
    if ~exist(dirs.results, 'dir')
        mkdir(dirs.results);
        fprintf('Created results folder: %s\n', dirs.results);
    end
end

