function [metronome_audio, metronome_duration] = generate_metronome_audio(bpm, num_beats, sample_rate)
% GENERATE_METRONOME_AUDIO - Generate metronome audio buffer
%
% Creates a metronome click track at the specified BPM without playing it.
% This allows the metronome to be concatenated with other audio.
%
% Inputs:
%   bpm         - Beats per minute
%   num_beats   - Number of beats to generate (default: 8)
%   sample_rate - Audio sample rate (default: 44100)
%
% Outputs:
%   metronome_audio    - Audio buffer as column vector
%   metronome_duration - Duration in seconds

    if nargin < 2 || isempty(num_beats)
        num_beats = 8;
    end
    if nargin < 3 || isempty(sample_rate)
        sample_rate = 44100;
    end
    
    % Calculate inter-beat interval in seconds
    ibi = 60 / bpm;
    
    % Calculate total duration and samples
    total_duration = num_beats * ibi;
    total_samples = round(total_duration * sample_rate);
    
    % Initialize audio buffer
    metronome_buffer = zeros(1, total_samples);
    
    % Generate click sound (short sine wave burst)
    click_duration = 0.02;  % 20ms click
    click_freq = 1000;  % 1000 Hz tone
    t = 0:1/sample_rate:click_duration;

    % Create click with envelope to avoid pops
    envelope = sin(pi * t / click_duration);  % Smooth envelope
    click = sin(2 * pi * click_freq * t) .* envelope;
    
    % Normalize
    click = click / max(abs(click)) * 0.8;
    
    % Place clicks at each beat position (starting at t=0)
    for beat = 0:(num_beats - 1)
        beat_time = beat * ibi;
        beat_sample = round(beat_time * sample_rate) + 1;
        end_sample = min(beat_sample + length(click) - 1, total_samples);
        click_length = end_sample - beat_sample + 1;
        metronome_buffer(beat_sample:end_sample) = click(1:click_length);
    end
    
    % Return as column vector for easy concatenation
    metronome_audio = metronome_buffer(:);
    metronome_duration = total_duration;
end






