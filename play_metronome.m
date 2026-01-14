function play_metronome(bpm, num_beats, volume, sample_rate)
% PLAY_METRONOME - Play a metronome at the specified BPM
%
% Plays a short click sound at regular intervals to guide the participant
% to the tempo before the actual excerpt begins.
%
% Inputs:
%   bpm         - Beats per minute
%   num_beats   - Number of beats to play (default: 8)
%   volume      - Volume level 0-1 (default: 0.5)
%   sample_rate - Audio sample rate (default: 44100)

    if nargin < 2 || isempty(num_beats)
        num_beats = 8;
    end
    if nargin < 3 || isempty(volume)
        volume = 0.5;
    end
    if nargin < 4 || isempty(sample_rate)
        sample_rate = 44100;
    end
    
    % Calculate inter-beat interval in seconds
    ibi = 60 / bpm;
    
    % Calculate total duration and samples
    total_duration = num_beats * ibi;
    total_samples = round(total_duration * sample_rate);
    
    % Initialize audio buffer
    metronome_audio = zeros(1, total_samples);
    
    % Generate click sound (short sine wave burst)
    click_duration = 0.02;  % 20ms click
    click_freq = 1000;  % 1000 Hz tone
    t = 0:1/sample_rate:click_duration;  % t = כל כמה זמן יש דגימה של הסאונד
   

    % Create click with envelope to avoid pops
    envelope = sin(pi * t / click_duration);  % Smooth envelope
    click = sin(2 * pi * click_freq * t) .* envelope; % Finelize the envelope
    
    % Normalize
    click = click / max(abs(click)) * 0.8; %Conrol the volume
    
    % Place clicks at each beat position (starting at t=0)
    for beat = 0:(num_beats - 1)
        beat_time = beat * ibi;
        beat_sample = round(beat_time * sample_rate) + 1; % המרת זמן הפעמה (שניות) למספר דגימה (אינדקס) במערך הסאונד
        end_sample = min(beat_sample + length(click) - 1, total_samples); %הסוף שלה
        click_length = end_sample - beat_sample + 1;
        metronome_audio(beat_sample:end_sample) = click(1:click_length);
    end
    
    % Initialize audio
    InitializePsychSound(1); 
    pahandle = PsychPortAudio('Open', [], 1, 1, sample_rate, 1); % [] -> the sound card of the computer
    PsychPortAudio('Volume', pahandle, volume); 
    PsychPortAudio('FillBuffer', pahandle, metronome_audio); % לקחת את הדגימות שהכנו של המרטונום
    
    % Play metronome
    PsychPortAudio('Start', pahandle, 1, 0, 1);
    
    % Wait for playback to complete
    WaitSecs(total_duration);
    
    % Stop and close
    PsychPortAudio('Stop', pahandle);
    PsychPortAudio('Close', pahandle);
end

