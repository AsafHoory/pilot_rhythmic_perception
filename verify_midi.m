function verify_midi()
% VERIFY_MIDI - Simple test to verify MIDI device is receiving input
%
% Run this before the experiment to confirm MIDI taps are being recorded.
% Tap 5 times on your MIDI device. Each tap should print a message.

fprintf('\n=== MIDI DEVICE VERIFICATION ===\n\n');

% Connect to MIDI device
try
    midi_device = mididevice(1);
    disp('MIDI device connected:');
    disp(midi_device);
catch ME
    fprintf('ERROR: Could not connect to MIDI device.\n');
    fprintf('Message: %s\n', ME.message);
    fprintf('\nMake sure your MIDI device is:\n');
    fprintf('  1. Plugged in via USB\n');
    fprintf('  2. Turned on\n');
    fprintf('  3. Not being used by another application\n');
    return;
end

% Clear any pending messages
midireceive(midi_device);

fprintf('\n>>> TAP YOUR MIDI DEVICE 5 TIMES <<<\n');
fprintf('(Press Ctrl+C to stop early)\n\n');

tap_count = 0;
debounce_time = 0.100;  % 100ms debounce
last_tap_time = -1;
start_time = GetSecs;

while tap_count < 5
    current_time = GetSecs - start_time;
    
    msgs = midireceive(midi_device);
    
    if ~isempty(msgs)
        if (current_time - last_tap_time) > debounce_time
            tap_count = tap_count + 1;
            last_tap_time = current_time;
            fprintf('  TAP %d received at %.3f seconds\n', tap_count, current_time);
        end
    end
    
    % Timeout after 30 seconds
    if current_time > 30
        fprintf('\nTimeout - no more taps detected.\n');
        break;
    end
    
    WaitSecs(0.001);
end

fprintf('\n=== VERIFICATION COMPLETE ===\n');
if tap_count >= 5
    fprintf('SUCCESS! MIDI device is working correctly.\n');
    fprintf('You can now run the experiment with: run_full_experiment\n');
else
    fprintf('Only %d taps detected. Check your MIDI device connection.\n', tap_count);
end
fprintf('\n');

end









