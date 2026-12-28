% Comparative study of LMS, NLMS and RLS for adaptive noise cancellation
clear; 
close all; 
clc;
rng(1);
fs = 8000; 
N = 3*fs; 
runs = 20;
names = {'LMS','NLMS','RLS'};
h1 = [0.8 -0.4 0.2 0.1 -0.05];      % noise path, first half
h2 = [-0.5 0.6 -0.3 0.2 0.1];       % noise path after sudden change

%% Experiment 1: convergence and tracking (path changes halfway)
mse = zeros(N,3);
for r = 1:runs
    [s,x,d] = make_data(N, fs, 0, h1, h2);
    for a = 1:3
        e = anc(x, d, a, 16);
        mse(:,a) = mse(:,a) + (e - s).^2 / runs;
    end
end
figure;
semilogy((0:N-1)/fs, filter(ones(100,1)/100, 1, mse));
legend(names); grid on; xlabel('Time (s)'); ylabel('Residual squared error');
title('Convergence and tracking (path changes at 1.5 s)');

%% Experiment 2: SNR improvement versus input SNR
snr_in = -10:5:10;
gain = zeros(numel(snr_in),3);
for i = 1:numel(snr_in)
    [s,x,d] = make_data(N, fs, snr_in(i), h1, h1);
    for a = 1:3
        e = anc(x, d, a, 16);
        gain(i,a) = snr_db(s, e) - snr_db(s, d);
    end
end
disp('SNR improvement (dB): input SNR, LMS, NLMS, RLS');
disp([snr_in' gain]);
figure; plot(snr_in, gain, '-o'); legend(names); grid on;
xlabel('Input SNR (dB)'); ylabel('SNR improvement (dB)');

%% Experiment 3: effect of filter length
taps = [2 4 8 16 32 64];
res = zeros(numel(taps),3);
[s,x,d] = make_data(N, fs, 0, h1, h1);
for i = 1:numel(taps)
    for a = 1:3
        res(i,a) = snr_db(s, anc(x, d, a, taps(i)));
    end
end
disp('Output SNR (dB): taps, LMS, NLMS, RLS');
disp([taps' res]);
figure; plot(taps, res, '-o'); legend(names); grid on;
xlabel('Number of taps'); ylabel('Output SNR (dB)');

%% Functions
function [s,x,d] = make_data(N, fs, snr, h1, h2)
    t = (0:N-1)'/fs;
    s = sin(2*pi*200*t) + 0.5*sin(2*pi*450*t);
    x = randn(N,1);
    v1 = filter(h1,1,x); v2 = filter(h2,1,x);
    v = [v1(1:N/2); v2(N/2+1:N)];
    g = sqrt(mean(s.^2) / (mean(v.^2) * 10^(snr/10)));
    d = s + g*v;
end

function e = anc(x, d, alg, M)
    w = zeros(M,1); u = zeros(M,1); e = zeros(size(d));
    P = 100*eye(M); lambda = 0.999;
    for n = 1:numel(d)
        u = [x(n); u(1:M-1)];
        e(n) = d(n) - w.'*u;
        switch alg
            case 1                       % LMS
                w = w + 0.005*e(n)*u;
            case 2                       % NLMS
                w = w + 0.05*e(n)*u/(1e-6 + u.'*u);
            case 3                       % RLS
                k = P*u/(lambda + u.'*P*u);
                w = w + k*e(n);
                P = (P - k*(u.'*P))/lambda;
                P = (P + P.')/2;         % keeps P symmetric
        end
    end
end

function q = snr_db(s, y)
    i = numel(s) - 7999 : numel(s);      % last 1 second
    q = 10*log10(sum(s(i).^2) / sum((y(i)-s(i)).^2));
end
