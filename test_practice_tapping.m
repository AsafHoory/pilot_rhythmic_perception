function test_practice_tapping()
% TEST_PRACTICE_TAPPING - Simple tapping test
% Filename format: "Name_XXXbpm_YYbeats.wav" (e.g., "Practice_130BPM_16beats.wav")

    clc;
    close all;
    sca;
    
    dirs = get_directories();
    config = get_experiment_config();
    volume = 0.5;
    
    fprintf('\n=== TAPPING TEST ===\n\n');
    
    % Connect MIDI
    fprintf('Connecting to MIDI...\n');
    try
        midi_device = mididevice(1);
        disp(midi_device);
    catch ME
        fprintf('ERROR: %s\n', ME.message);
        return;
    end
    
    % Setup PTB
    PsychDebugWindowConfiguration(0, 0.5);
    Screen('Preference', 'SkipSyncTests', 1);
    Screen('Preference', 'VisualDebugLevel', 1);
    Screen('Preference', 'SuppressAllWarnings', 1);
    
    try
        screenNumber = max(Screen('Screens'));
        [window, windowRect] = Screen('OpenWindow', screenNumber, [255 255 255]);
        Screen('TextFont', window, 'Arial');
        HideCursor(window);
        
        practice_files = dir(fullfile(dirs.practice, '*.wav'));
        if isempty(practice_files)
            error('No practice files found');
        end
        
        show_ptb_text(window, windowRect, 'TAPPING TEST\n\nPress SPACE to begin', true, 40);
        
        for p = 1:length(practice_files)
            % Load audio
            practice_path = fullfile(practice_files(p).folder, practice_files(p).name);
            [y, Fs] = audioread(practice_path);
            if size(y, 2) > 1
                y = y(:, 1);
            end
            
            % Extract BPM and beats from filename
            [~, name, ~] = fileparts(practice_files(p).name);
            name_lower = lower(name);
            
            % Get BPM
            bpm_match = regexp(name_lower, '(\d+)\s*bpm', 'tokens');
            if ~isempty(bpm_match)
                bpm = str2double(bpm_match{1}{1});
            else
                bpm = 120;
            end
            
            % Get beat count
            beats_match = regexp(name_lower, '(\d+)\s*beats', 'tokens');
            if ~isempty(beats_match)
                num_beats = str2double(beats_match{1}{1});
            else
                num_beats = [];
            end
            
            ibi = 60 / bpm;
            
            fprintf('\n====================================\n');
            fprintf('File: %s\n', practice_files(p).name);
            fprintf('BPM: %d, Beats: %s, IBI: %.0f ms\n', bpm, num2str(num_beats), ibi*1000);
            fprintf('====================================\n');
            
            show_ptb_text(window, windowRect, sprintf('File %d/%d\n\nPress SPACE', p, length(practice_files)), true, 40);
            
            % Setup audio
            InitializePsychSound(1);
            pahandle = PsychPortAudio('Open', [], 1, 1, Fs, 1);
            PsychPortAudio('Volume', pahandle, volume);
            PsychPortAudio('FillBuffer', pahandle, y');
            
            % Calculate stop time
            if ~isempty(num_beats)
                stop_time = num_beats * ibi;
            else
                stop_time = length(y) / Fs;
            end
            fprintf('Audio will stop at %.2f s\n', stop_time);
            
            % Re-connect MIDI
            clear midi_device;
            midi_device = mididevice(1);
            midireceive(midi_device);
            
            % Start audio
            start_time = PsychPortAudio('Start', pahandle, 1, 0, 1);
            
            tap_times = [];
            last_tap = -1;
            debounce_time = 0.100;
            centerX = windowRect(3)/2;
            centerY = windowRect(4)/2;
            
            % Main loop
            running = true;
            while running
                current_time = GetSecs - start_time;
                
                % Stop if reached beat limit
                if current_time >= stop_time
                    break;
                end
                
                % Stop if audio ended
                audio_status = PsychPortAudio('GetStatus', pahandle);
                if ~audio_status.Active
                    break;
                end
                
                % Draw
                Screen('FillRect', window, [255 255 255]);
                Screen('DrawLine', window, [0 0 0], centerX-40, centerY, centerX+40, centerY, 6);
                Screen('DrawLine', window, [0 0 0], centerX, centerY-40, centerX, centerY+40, 6);
                Screen('TextSize', window, 28);
                DrawFormattedText(window, sprintf('Taps: %d', length(tap_times)), 'center', centerY+100, [0 150 0]);
                Screen('Flip', window);
                
                % Read MIDI with debouncing
                msgs = midireceive(midi_device);
                if ~isempty(msgs)
                    if (current_time - last_tap) > debounce_time
                        tap_times(end+1) = current_time;
                        last_tap = current_time;
                    end
                end
                
                % Escape
                [keyDown, ~, keyCode] = KbCheck(-1);
                if keyDown && keyCode(KbName('ESCAPE'))
                    ShowCursor;
                    sca;  % Close PsychToolbox window
                    error('User aborted experiment (ESC pressed)');
                end
                
                WaitSecs(0.001);
            end
            
            PsychPortAudio('Stop', pahandle);
            PsychPortAudio('Close', pahandle);
            
            % Print tap times
            fprintf('\n--- YOUR TAP TIMES ---\n');
            for t = 1:length(tap_times)
                fprintf('Tap %2d: %.3f s  (%.0f ms)\n', t, tap_times(t), tap_times(t)*1000);
            end
            
            % Print ground truth
            fprintf('\n--- GROUND TRUTH ---\n');
            if ~isempty(num_beats)
                for b = 1:num_beats
                    fprintf('Beat %2d: %.3f s  (%.0f ms)\n', b, (b-1)*ibi, (b-1)*ibi*1000);
                end
            else
                beat = 1;
                beat_time = 0;
                while beat_time < stop_time
                    fprintf('Beat %2d: %.3f s  (%.0f ms)\n', beat, beat_time, beat_time*1000);
                    beat = beat + 1;
                    beat_time = beat_time + ibi;
                end
            end
            
            % ITI
            if length(tap_times) > 1
                iti = diff(tap_times);
                fprintf('\n--- INTER-TAP INTERVALS ---\n');
                fprintf('Mean: %.0f ms (expected: %.0f ms)\n', mean(iti)*1000, ibi*1000);
            end
            
            show_ptb_text(window, windowRect, 'Done!\n\nPress SPACE', true, 40);
        end
        
        ShowCursor;
        sca;
        
    catch ME
        ShowCursor;
        sca;
        rethrow(ME);
    end
end
