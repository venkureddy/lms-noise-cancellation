% NLMS noise cancellation on real audio (built-in choir clip) in filtered noise
clear; 
close all; 
clc; 
rng(1);
load handel;                               % built-in sung audio: y, Fs
s = y/max(abs(y)); 
N = numel(s);
x = randn(N,1);                            % reference noise
v = filter([0.8 -0.4 0.2 0.1 -0.05],1,x);
v = v*sqrt(mean(s.^2)/mean(v.^2));         % 0 dB input SNR
d = s + v;
M = 16; mu = 0.01; w = zeros(M,1); u = zeros(M,1); e = zeros(N,1);
for n = 1:N
    u = [x(n); u(1:M-1)];
    e(n) = d(n) - w.'*u;
    w = w + mu*e(n)*u/(1e-6 + u.'*u);
end
i = Fs:N;                                  % skip first second
q = @(o) 10*log10(sum(s(i).^2)/sum((o(i)-s(i)).^2));
fprintf('Input SNR %.2f dB, output SNR %.2f dB\n', q(d), q(e));
figure;
subplot(3,1,1); plot(s); title('Clean audio');
subplot(3,1,2); plot(d); title('Noisy');
subplot(3,1,3); plot(e); title('NLMS output');
audiowrite('noisy.wav', d/max(abs(d)), Fs);
audiowrite('cleaned.wav', e/max(abs(e)), Fs);
