function [rating_times, rating_types] = calculate_glass_rating_times(filename)
% CALCULATE_GLASS_RATING_TIMES - Calculate and validate rating times for Glass stimuli
%
% Generates rating trigger times based on tempo changes in Glass excerpts.
% Validates against ground truth and throws error if mismatch.
%
% Input:
%   filename - String containing filename (must include 'straight' or 'inverted')
%
% Output:
%   rating_times - Vector of times (seconds) when ratings should appear
%
% Time signature: 3/4 (3 beats per bar)
% Duration of one bar = (60 / BPM) * 3

    %% STEP 1: Parse filename to detect condition
    filename_lower = lower(filename);
    
    if contains(filename_lower, 'straight')
        condition = 'straight';
    elseif contains(filename_lower, 'inverted') || contains(filename_lower, 'reverse')
        condition = 'inverted';
    else
        error('Glass filename must contain "straight" or "inverted": %s', filename);
    end
    
    fprintf('Glass condition detected: %s\n', condition);
    
    %% STEP 2: Define BPM structure based on condition
    beats_per_bar = 3;  % 3/4 time signature
    
    if strcmp(condition, 'straight')
        % Straight: Slow -> Fast
        sections = [
            struct('bars', [1, 4], 'bpm', 48);
            struct('bars', [5, 8], 'bpm', 80);
            struct('bars', [9, 12], 'bpm', 120);
            struct('bars', [13, 20], 'bpm', 160);
            struct('bars', [21, 28], 'bpm', 240);
        ];
        ground_truth = [2.0, 13.0, 17.0, 22.0, 26.0, 28.0, 32.0, 37.0, 41.0];
    else
        % Inverted/Reverse: Fast -> Slow
        sections = [
            struct('bars', [1, 8], 'bpm', 240);
            struct('bars', [9, 16], 'bpm', 160);
            struct('bars', [17, 20], 'bpm', 120);
            struct('bars', [21, 24], 'bpm', 80);
            struct('bars', [25, 28], 'bpm', 48);
        ];
        ground_truth = [2.0, 4.0, 8.0, 13.0, 17.0, 19.0, 23.0, 28.0, 32.0];
    end
    
    %% STEP 3: Calculate cumulative time and transition points
    transition_times = [];  % Times when BPM changes
    current_time = 0;
    
    for s = 1:length(sections)
        if s > 1
            % Record transition time (start of this section)
            transition_times(end+1) = current_time;
        end
        
        % Calculate duration of this section
        num_bars = sections(s).bars(2) - sections(s).bars(1) + 1;
        bar_duration = (60 / sections(s).bpm) * beats_per_bar;
        section_duration = num_bars * bar_duration;
        
        current_time = current_time + section_duration;
        
        fprintf('  Section %d: Bars %d-%d at %d BPM, duration %.3fs (cumulative: %.3fs)\n', ...
            s, sections(s).bars(1), sections(s).bars(2), sections(s).bpm, ...
            section_duration, current_time);
    end
    
    fprintf('Transition times: ');
    fprintf('%.3f ', transition_times);
    fprintf('\n');
    
    %% STEP 4: Generate trigger list with jitter (NO end-2 rating)
    triggers = [];
    types = {};
    
    % Start + 2-3s (random jitter)
    triggers(end+1) = 2.0 + rand();
    types{end+1} = 'plus2';
    
    % For each transition: add -2s and +2s triggers with jitter
    for t = 1:length(transition_times)
        triggers(end+1) = transition_times(t) - (2.0 + rand());  % 2-3s before
        types{end+1} = 'minus2';
        triggers(end+1) = transition_times(t) + (2.0 + rand());  % 2-3s after
        types{end+1} = 'plus2';
    end
    
    % Sort chronologically while preserving types
    [rating_times, sort_idx] = sort(triggers);
    rating_types = types(sort_idx);
    
    fprintf('Calculated rating times: ');
    fprintf('%.3f ', rating_times);
    fprintf('\n');
    
    %% STEP 5: Validation against ground truth
    tolerance = 0.01;  % 10ms tolerance for floating point
    
    if length(rating_times) ~= length(ground_truth)
        error('Glass timing validation FAILED: Expected %d triggers, got %d', ...
            length(ground_truth), length(rating_times));
    end
    
    % Check each value
    max_diff = max(abs(rating_times - ground_truth));
    if max_diff > tolerance
        error('Glass timing validation FAILED: Max difference %.3fs exceeds tolerance %.3fs\nExpected: %s\nCalculated: %s', ...
            max_diff, tolerance, mat2str(ground_truth), mat2str(rating_times));
    end
    
    fprintf('✓ Validation PASSED: Calculated times match ground truth (max diff: %.6fs)\n', max_diff);
end
