function reversed_text = reverse_hebrew(text)
% REVERSE_HEBREW - Reverse Hebrew text for correct display in PsychToolbox
%
% PsychToolbox's DrawFormattedText doesn't properly handle RTL languages.
% This function reverses the text so it displays correctly.
% Numbers and special characters are preserved in correct order.
%
% Input:
%   text - String containing Hebrew text (can include \n for newlines)
%
% Output:
%   reversed_text - Reversed text that will display correctly

    if isempty(text)
        reversed_text = text;
        return;
    end
    
    % Replace literal '\n' with a placeholder, then split
    placeholder = char(1);  % Use a rare character as placeholder
    text_with_placeholder = strrep(text, '\n', placeholder);
    
    % Split by placeholder
    lines = strsplit(text_with_placeholder, placeholder);
    
    % Reverse each line while preserving numbers
    reversed_lines = cell(size(lines));
    for i = 1:length(lines)
        reversed_lines{i} = reverse_line_smart(lines{i});
    end
    
    % Join back with actual newline character (what DrawFormattedText expects)
    reversed_text = strjoin(reversed_lines, '\n');
end

function result = reverse_line_smart(line)
% Reverse a line while preserving number sequences and fixing parentheses
    
    if isempty(line)
        result = line;
        return;
    end
    
    % First, reverse the entire line
    reversed = fliplr(line);
    
    % Swap parentheses (they get flipped in RTL)
    reversed = strrep(reversed, '(', char(2));  % temp placeholder
    reversed = strrep(reversed, ')', '(');
    reversed = strrep(reversed, char(2), ')');
    
    % Find and fix number sequences (including %, -, .)
    % Numbers get reversed when we flip, so we need to un-reverse them
    result = '';
    i = 1;
    while i <= length(reversed)
        % Check if current char is part of a number sequence
        if is_number_char(reversed(i))
            % Collect the entire number sequence
            num_start = i;
            while i <= length(reversed) && is_number_char(reversed(i))
                i = i + 1;
            end
            % Reverse this number sequence back to original order
            num_seq = reversed(num_start:i-1);
            result = [result, fliplr(num_seq)];
        else
            result = [result, reversed(i)];
            i = i + 1;
        end
    end
end

function tf = is_number_char(c)
% Check if character is part of a number (digit, %, -, ., or space between numbers)
    tf = (c >= '0' && c <= '9') || c == '%' || c == '-' || c == '.' || c == ':';
end

