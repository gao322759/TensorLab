function I = im2gray(I)
%IM2GRAY Convert an RGB image to grayscale, leaving 2-D images unchanged.
s = size(I);
n = numel(s);
if n > 2
    if n == 3 && s(3) == 3
        I = rgb2gray(I);
    else
        error('im2gray:invalidThirdDimSize', ...
            'im2gray: truecolor image must be M-by-N-by-3');
    end
end
end
