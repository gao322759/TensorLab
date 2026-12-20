I2 = eye(2);
A = [1 2; 3 4];
R = (I2 - 0.05 * A) \ (I2 + 0.05 * A);
fprintf('BACKSLASH_OK %s\n', mat2str(R, 6));
fprintf('INV_OK %s\n', mat2str(inv(I2), 6));
