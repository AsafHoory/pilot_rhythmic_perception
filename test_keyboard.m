% TEST_KEYBOARD - Simple keyboard test to diagnose issues
% Run this to check if keyboard is working with PsychToolbox

clc;
fprintf('=== KEYBOARD TEST ===\n\n');

KbName('UnifyKeyNames');

% Test 1: Basic KbCheck
fprintf('TEST 1: Basic KbCheck\n');
fprintf('Press any key within 5 seconds...\n');

startTime = GetSecs;
keyDetected = false;
while (GetSecs - startTime) < 5
    [keyIsDown, ~, keyCode] = KbCheck;
    if keyIsDown
        pressedKeys = find(keyCode);
        fprintf('  KEY DETECTED! Key code(s): %s\n', num2str(pressedKeys));
        keyDetected = true;
        break;
    end
    WaitSecs(0.01);
end

if ~keyDetected
    fprintf('  NO KEY DETECTED!\n');
end

% Wait for release
while KbCheck, WaitSecs(0.01); end
WaitSecs(0.5);

% Test 2: KbCheck with device -1
fprintf('\nTEST 2: KbCheck with device -1\n');
fprintf('Press any key within 5 seconds...\n');

startTime = GetSecs;
keyDetected = false;
while (GetSecs - startTime) < 5
    [keyIsDown, ~, keyCode] = KbCheck(-1);
    if keyIsDown
        pressedKeys = find(keyCode);
        fprintf('  KEY DETECTED! Key code(s): %s\n', num2str(pressedKeys));
        keyDetected = true;
        break;
    end
    WaitSecs(0.01);
end

if ~keyDetected
    fprintf('  NO KEY DETECTED!\n');
end

% Wait for release
while KbCheck, WaitSecs(0.01); end
WaitSecs(0.5);

% Test 3: Check space key specifically
fprintf('\nTEST 3: Press SPACE key within 5 seconds...\n');
spaceKey = KbName('space');
fprintf('  (Space key code is: %d)\n', spaceKey);

startTime = GetSecs;
keyDetected = false;
while (GetSecs - startTime) < 5
    [keyIsDown, ~, keyCode] = KbCheck;
    if keyIsDown
        if keyCode(spaceKey)
            fprintf('  SPACE KEY DETECTED!\n');
        else
            fprintf('  Other key detected (not space). Codes: %s\n', num2str(find(keyCode)));
        end
        keyDetected = true;
        break;
    end
    WaitSecs(0.01);
end

if ~keyDetected
    fprintf('  NO KEY DETECTED!\n');
end

fprintf('\n=== TEST COMPLETE ===\n');

if keyDetected
    fprintf('\nKeyboard is WORKING. The issue might be in the experiment code.\n');
else
    fprintf('\nKeyboard NOT detected. Try:\n');
    fprintf('  1) Run MATLAB as Administrator\n');
    fprintf('  2) Disconnect MIDI device\n');
    fprintf('  3) Click on MATLAB command window before pressing keys\n');
end
