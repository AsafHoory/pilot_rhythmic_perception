%% ====== GENERATE SONG LIST ======
function song_list = generate_song_list(wav_folder, n_songs, repeats)
% GENERATE_SONG_LIST - Load all stimuli files from folder
%
% If n_songs is empty or 0, loads ALL .wav files from the folder.
% Otherwise, loads first n_songs files.

    wav_files = dir(fullfile(wav_folder, '*.wav'));
    
    if isempty(wav_files)
        error('No .wav files found in: %s', wav_folder);
    end
    
    % If n_songs not specified or 0, use all files
    if nargin < 2 || isempty(n_songs) || n_songs == 0
        n_songs = length(wav_files);
    end
    
    % Check if enough files
    if length(wav_files) < n_songs
        warning('Requested %d songs but only %d available. Using all.', n_songs, length(wav_files));
        n_songs = length(wav_files);
    end

    selected_files = wav_files(1:n_songs);
    song_paths = fullfile({selected_files.folder}, {selected_files.name});
    song_durations = zeros(1, n_songs);

    fprintf('Loading %d stimuli files:\n', n_songs);
    for i = 1:n_songs
        [y, Fs] = audioread(song_paths{i});
        song_durations(i) = length(y)/Fs;
        fprintf('  %d. %s (%.1fs)\n', i, selected_files(i).name, song_durations(i));
    end

    repeated_list = repmat(song_paths, 1, repeats);
    randomized_list = repeated_list(randperm(length(repeated_list)));

    song_list.selected_songs = song_paths;
    song_list.n_songs = n_songs;
    song_list.repeats = repeats;
    song_list.randomized_list = randomized_list;
    song_list.durations = song_durations;
    
    fprintf('Total trials: %d songs × %d repeats = %d\n', n_songs, repeats, length(randomized_list));
end
