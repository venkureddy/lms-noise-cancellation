% Bit-accurate fixed-point LMS (matches rtl/lms_filter.v) and word-length study
clear; 
close all; 
clc; 
rng(1);
N = 4000; 
t = (0:N-1)'/8000;
s = 0.25*sin(2*pi*200*t);
x = max(min(0.25*randn(N,1), 0.999), -0.999);
d = s + filter([0.8 -0.4 0.2], 1, x);
M = 16; MU_SHIFT = 4;                      % step size = 2^-4
i = N-1999:N;
q = @(o) 10*log10(sum(s(i).^2)/sum((o(i)-s(i)).^2));

for B = [8 12 16]                          % data word length
    F = B-1; WF = F+8;                     % data / weight fraction bits
    xi = sat(round(x*2^F), B); di = sat(round(d*2^F), B);
    w = zeros(M,1); u = zeros(M,1); e = zeros(N,1);
    for n = 1:N
        u = [xi(n); u(1:M-1)];
        yn = sat(floor((w.'*u)/2^WF), B);
        e(n) = sat(di(n) - yn, B);
        w = sat(w + floor(e(n)*u / 2^(2*F - WF + MU_SHIFT)), WF+1);
    end
    fprintf('%2d-bit: output SNR %.2f dB\n', B, q(e/2^F));
    if B == 16                             % test vectors for Verilog
        save_hex('x.hex', xi); save_hex('d.hex', di);
        save_hex('e.hex', e);
    end
end

function v = sat(v, B)
    v = max(min(v, 2^(B-1)-1), -2^(B-1));
end
function save_hex(name, v)
    f = fopen(name, 'w'); fprintf(f, '%04x\n', mod(v, 65536)); fclose(f);
end
