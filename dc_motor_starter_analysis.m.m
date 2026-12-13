function app = dc_motor_starter_gui
%DC_MOTOR_STARTER_GUI  Ayrı uyarmalı DC motor - kademeli dirençle yol verme
%   analizi için etkileşimli arayüz (dc_motor_starter_analysis scriptinin
%   GUI sürümü).
%
%   Kullanım:
%       >> dc_motor_starter_gui
%
%   Sol paneldeki parametreleri değiştirin ve "Hesapla"ya basın
%   ("Otomatik güncelle" açıkken değeri girip Enter'a basmanız yeterli).
%   Sağdaki sekmelerde scriptteki 4 grafik ve kademe tablosu güncellenir.
%
%   - Grafiği PNG/PDF Kaydet : seçili sekmedeki grafiği dosyaya yazar
%   - Ayrı Pencerede Aç      : seçili grafiği klasik MATLAB figürü olarak açar
%   - Kademe sayısı 1..8 arasında seçilebilir (orijinal tasarım: 3 kademe)
%
%   Gerekli sürüm: MATLAB R2020b veya üstü.

defs  = paramDefs();
lastR = [];

%% ======================= Pencere ve yerleşim ===========================
fig = uifigure('Name', 'DC Motor Kademeli Yol Verme Analizi', ...
    'Position', [50 50 1320 780]);
movegui(fig, 'center');

main = uigridlayout(fig, [1 2]);
main.ColumnWidth = {370, '1x'};
main.Padding     = [8 8 8 8];

% ----------------------------- Sol sütun --------------------------------
left = uigridlayout(main, [4 1]);
left.RowHeight  = {'1x', 98, 58, 225};
left.Padding    = [0 0 0 0];
left.RowSpacing = 6;

% Parametre paneli
pPanel = uipanel(left, 'Title', 'Parametreler', 'FontWeight', 'bold');
groups = unique(defs(:,1), 'stable');
nRows  = size(defs,1) + numel(groups);
pg = uigridlayout(pPanel, [nRows 2]);
pg.ColumnWidth = {'1x', 100};
pg.RowHeight   = repmat({22}, 1, nRows);
pg.RowSpacing  = 4;
pg.Padding     = [8 6 8 6];
pg.Scrollable  = 'on';

fields = struct();
row = 0;
for g = 1:numel(groups)
    row = row + 1;
    h = uilabel(pg, 'Text', groups{g}, 'FontWeight', 'bold', ...
        'FontColor', [0.05 0.32 0.62]);
    h.Layout.Row = row;  h.Layout.Column = [1 2];
    for i = find(strcmp(defs(:,1), groups{g}))'
        row = row + 1;
        lb = uilabel(pg, 'Text', defs{i,3}, 'Tooltip', defs{i,8});
        lb.Layout.Row = row;  lb.Layout.Column = 1;
        key = defs{i,2};
        if strcmp(key, 'n_steps')
            f = uispinner(pg, 'Value', defs{i,4}, ...
                'Limits', [defs{i,5} defs{i,6}], 'Step', 1, ...
                'RoundFractionalValues', 'on');
        else
            f = uieditfield(pg, 'numeric', 'Value', defs{i,4}, ...
                'Limits', [defs{i,5} defs{i,6}], ...
                'LowerLimitInclusive', onOff(defs{i,7}), ...
                'ValueDisplayFormat', '%.6g', 'HorizontalAlignment', 'right');
        end
        f.Tooltip = defs{i,8};
        f.Layout.Row = row;  f.Layout.Column = 2;
        f.ValueChangedFcn = @(~,~) onParamChanged();
        fields.(key) = f;
    end
end

% Butonlar
bg = uigridlayout(left, [3 2]);
bg.RowHeight     = {32, 26, 26};
bg.Padding       = [0 0 0 0];
bg.RowSpacing    = 6;
bg.ColumnSpacing = 6;
btnRun = uibutton(bg, 'Text', 'Hesapla', 'FontWeight', 'bold', 'FontSize', 14, ...
    'BackgroundColor', [0.12 0.45 0.80], 'FontColor', [1 1 1], ...
    'ButtonPushedFcn', @(~,~) runAnalysis());
btnRun.Layout.Row = 1;  btnRun.Layout.Column = [1 2];
uibutton(bg, 'Text', 'Varsayılan Değerler', 'ButtonPushedFcn', @(~,~) resetDefaults());
uibutton(bg, 'Text', 'Grafiği PNG/PDF Kaydet', 'ButtonPushedFcn', @(~,~) exportCurrent());
chkAuto = uicheckbox(bg, 'Text', 'Otomatik güncelle', 'Value', true);
uibutton(bg, 'Text', 'Ayrı Pencerede Aç', 'ButtonPushedFcn', @(~,~) popOut());

% Durum satırı
statusLbl = uilabel(left, 'Text', '', 'WordWrap', 'on', ...
    'VerticalAlignment', 'top', 'FontSize', 11);

% Temel sonuçlar tablosu
rPanel = uipanel(left, 'Title', 'Temel Sonuçlar', 'FontWeight', 'bold');
rg = uigridlayout(rPanel, [1 1], 'Padding', [2 2 2 2]);
resTable = uitable(rg, 'ColumnName', {'Büyüklük', 'Değer'}, 'RowName', {}, ...
    'ColumnWidth', {195, 150}, 'FontSize', 11);

% ------------------------- Sağ taraf: sekmeler --------------------------
tg = uitabgroup(main);
tabNames = {'1 · Moment–Hız Zarfı', '2 · Yol Verme Akımı', ...
            '3 · Verim ve Kayıplar', '4 · Geçici Rejim (Simülasyon)', ...
            '5 · Kademe Tablosu'};
tabs    = gobjects(1, 5);
tabGrid = gobjects(1, 5);
for k = 1:5
    tabs(k) = uitab(tg, 'Title', tabNames{k}, 'BackgroundColor', [1 1 1]);
end
for k = 1:3
    tabGrid(k) = uigridlayout(tabs(k), [1 1], 'Padding', [10 10 10 10], ...
        'BackgroundColor', [1 1 1]);
end
tabGrid(4) = uigridlayout(tabs(4), [2 1], 'Padding', [10 10 10 10], ...
    'BackgroundColor', [1 1 1]);
tabGrid(5) = uigridlayout(tabs(5), [2 1], 'Padding', [14 14 14 14], ...
    'RowHeight', {'1x', 110}, 'BackgroundColor', [1 1 1]);

stageTable = uitable(tabGrid(5), 'RowName', {}, 'FontSize', 13, ...
    'ColumnName', {'Kademe', 'Devredeki toplam direnç [Ω]', ...
                   'Kademe sonunda kesilen direnç [Ω]', ...
                   'Geçiş hızı - statik [rpm]', 'Geçiş anı - simülasyon [s]'});
uilabel(tabGrid(5), 'FontSize', 12, 'VerticalAlignment', 'top', 'Text', { ...
    'Tasarım bağıntıları (geometrik dizi):', ...
    '    R_top,1 = V_a / I_a,max          λ = (R_a / R_top,1)^(1/n)          I_a,min = λ · I_a,max', ...
    '    R_top,k = λ^(k-1) · R_top,1          R_k = R_top,k - R_top,k+1     (R_top,n+1 = R_a)', ...
    'Geçiş hızı: kademe akımının I_a,min değerine düştüğü hız.  Geçiş anı: Euler simülasyonunda kontaktörün kapandığı an.'});

%% ============================ Başlangıç ================================
runAnalysis();

if nargout > 0
    app = struct('Figure', fig, 'Fields', fields, 'TabGroup', tg, ...
        'Tabs', tabs, 'Run', @runAnalysis, 'Results', @getResults, ...
        'Compute', @computeModel, 'SaveFigure', @saveFigure);
end

%% ======================== İç (nested) fonksiyonlar =====================
    function p = readParams()
        p = struct();
        for ii = 1:size(defs,1)
            p.(defs{ii,2}) = fields.(defs{ii,2}).Value;
        end
    end

    function R = getResults()
        R = lastR;
    end

    function onParamChanged()
        if chkAuto.Value
            runAnalysis();
        else
            setStatus('Parametre değişti - sonuçları güncellemek için "Hesapla"ya basın.', 'info');
        end
    end

    function resetDefaults()
        for ii = 1:size(defs,1)
            fields.(defs{ii,2}).Value = defs{ii,4};
        end
        runAnalysis();
    end

    function runAnalysis()
        fig.Pointer = 'watch';
        drawnow;
        restorePointer = onCleanup(@() set(fig, 'Pointer', 'arrow'));
        try
            R = computeModel(readParams());
        catch ME
            setStatus(['Hata: ' ME.message], 'error');
            uialert(fig, ME.message, 'Hesaplama hatası');
            return
        end
        lastR = R;

        plotTorqueSpeed(freshAxes(tabGrid(1), 1), R);
        plotStarter(freshAxes(tabGrid(2), 1), R);
        plotEfficiency(freshAxes(tabGrid(3), 1), R);
        ax4 = freshAxes(tabGrid(4), 2);
        plotTransient(ax4(1), ax4(2), R);
        fillTables(R);

        if isempty(R.warnings)
            setStatus(sprintf('Hesaplama tamamlandı (%s).', ...
                char(datetime('now', 'Format', 'HH:mm:ss'))), 'ok');
        else
            setStatus(strjoin(strcat({'UYARI: '}, R.warnings), newline), 'warn');
        end
    end

    function ax = freshAxes(container, n)
        delete(container.Children);
        ax = gobjects(1, n);
        for jj = 1:n
            ax(jj) = uiaxes(container);
            ax(jj).Layout.Row = jj;
            ax(jj).Layout.Column = 1;
        end
    end

    function fillTables(R)
        d = {
            'Uyarma akımı I_f',        sprintf('%.2f A', R.If_nom)
            'Anma armatür akımı',      sprintf('%.2f A', R.Ia_rated)
            'Anma iç momenti T_ind',   sprintf('%.2f N·m', R.T_ind_nom)
            'Anma zıt EMK E_a',        sprintf('%.1f V', R.Ea_nom)
            'I_a,max / I_a,min',       sprintf('%.2f / %.2f A', R.Ia_max, R.Ia_min)
            'Geometrik oran λ',        sprintf('%.4f', R.lambda)
            };
        for ii = 1:R.n
            d(end+1, :) = {sprintf('Yol verme direnci R_%d', ii), ...
                           sprintf('%.3f Ω', R.R_sec(ii))}; %#ok<AGROW>
        end
        d(end+1, :) = {'Denge hızı (anma V_a)',        fmtRpm(R.fig1.N_eq(1))};
        d(end+1, :) = {'Denge hızı (alan zayıflatma)', fmtRpm(R.fig1.N_eq(4))};
        d(end+1, :) = {'Maksimum verim η_max', ...
                       sprintf('%.2f %% @ %.1f A', R.eff.eta_max, R.eff.Ia_opt)};
        d(end+1, :) = {'Yol alma süresi (%98 hız)',    fmtTime(R.sim.t_run)};
        resTable.Data = d;

        n = R.n;
        s = cell(n+1, 5);
        for ii = 1:n
            s(ii, :) = {sprintf('Kademe %d', ii), sprintf('%.3f', R.R_tot(ii)), ...
                        sprintf('R_%d = %.3f', ii, R.R_sec(ii)), ...
                        sprintf('%.0f', R.N_sw(ii)), fmtTime(R.sim.t_sw(ii))};
        end
        s(n+1, :) = {'Tam gerilim (yalnız R_a)', sprintf('%.3f', R.p.Ra), '-', ...
                     [fmtRpm(R.fig1.N_eq(1)) ' (denge)'], '-'};
        stageTable.Data = s;
    end

    function setStatus(msg, kind)
        switch kind
            case 'ok',    c = [0.00 0.50 0.15];
            case 'warn',  c = [0.80 0.40 0.00];
            case 'error', c = [0.80 0.00 0.00];
            otherwise,    c = [0.25 0.25 0.25];
        end
        statusLbl.Text      = msg;
        statusLbl.FontColor = c;
        statusLbl.Tooltip   = msg;
    end

    function idx = selectedPlot()
        idx = find(tabs == tg.SelectedTab, 1);
        if isempty(lastR)
            uialert(fig, 'Önce bir hesaplama yapın.', 'Bilgi', 'Icon', 'info');
            idx = [];
        elseif idx > 4
            uialert(fig, 'Lütfen önce bir grafik sekmesi (1-4) seçin.', 'Bilgi', 'Icon', 'info');
            idx = [];
        end
    end

    function popOut()
        idx = selectedPlot();
        if ~isempty(idx)
            classicFigure(idx, lastR, 'on');
        end
    end

    function exportCurrent()
        idx = selectedPlot();
        if isempty(idx), return; end
        [fn, pth] = uiputfile({'*.png', 'PNG görüntüsü (*.png)'; ...
                               '*.pdf', 'PDF vektör (*.pdf)'}, ...
                              'Grafiği kaydet', sprintf('Figure%d.png', idx));
        figure(fig);
        if isequal(fn, 0), return; end
        try
            saveFigure(idx, fullfile(pth, fn));
            setStatus(sprintf('Kaydedildi: %s', fullfile(pth, fn)), 'ok');
        catch ME
            uialert(fig, ME.message, 'Kaydetme hatası');
        end
    end

    function saveFigure(idx, file)
        f = classicFigure(idx, lastR, 'off');
        closeFig = onCleanup(@() delete(f));
        exportgraphics(f, file, 'Resolution', 200);
    end
end

%% ========================== Yerel fonksiyonlar ==========================
function defs = paramDefs()
% {grup, alan adı, etiket, varsayılan, alt sınır, üst sınır, alt sınır dahil mi, açıklama}
gM = 'Motor';
gL = 'Yük Modeli:  T_load = T_0 + k·ω²';
gS = 'Yol Verici (Starter)';
gA = 'Analiz Ayarları';
defs = {
 gM, 'P_rated',  'Anma çıkış gücü P [W]',        25000,   0, Inf, false, 'Anma mekanik çıkış gücü'
 gM, 'Va_nom',   'Armatür gerilimi V_a [V]',     400,     0, Inf, false, 'Anma armatür besleme gerilimi'
 gM, 'Vf',       'Uyarma gerilimi V_f [V]',      240,     0, Inf, false, 'Uyarma (alan) sargısı besleme gerilimi'
 gM, 'Rf',       'Uyarma direnci R_f [Ω]',       120,     0, Inf, false, 'Uyarma sargısı direnci'
 gM, 'N_nom',    'Anma hızı N [rpm]',            1500,    0, Inf, false, 'Anma devir sayısı'
 gM, 'Ra',       'Armatür direnci R_a [Ω]',      0.32,    0, Inf, false, 'Armatür devresi direnci'
 gM, 'Kphi_nom', 'Makine sabiti KΦ [V·s/rad]',   2.35,    0, Inf, false, 'Anma akısındaki makine sabiti'
 gM, 'T_loss',   'Dönme kayıp momenti [N·m]',    4.2,     0, Inf, true,  'Sürtünme + vantilasyon kayıp momenti'
 gM, 'J_eq',     'Eşdeğer atalet J [kg·m²]',     1.85,    0, Inf, false, 'Motor + yük eşdeğer eylemsizlik momenti'
 gL, 'T0',       'Kalkış momenti T_0 [N·m]',     15.0,    0, Inf, true,  'Yükün sıfır hızdaki (koparma) momenti'
 gL, 'k_load',   'Yük katsayısı k [N·m·s²/rad²]', 5.65e-3, 0, Inf, true,  'Aerodinamik (pompa/fan) yük katsayısı'
 gS, 'n_steps',  'Kademe sayısı n',              3,       1, 8,   true,  'Harici direnç kademe sayısı'
 gS, 'Ia_ratio', 'I_a,max / I_a,anma oranı',     2.0,     1, 10,  false, 'İzin verilen maksimum yol verme akımı / anma akımı'
 gA, 'fw_pct',   'Alan zayıflatma akısı [%]',    80,      10, 100, true, 'Şekil 1''deki alan zayıflatma eğrisi için KΦ yüzdesi'
 gA, 't_end',    'Simülasyon süresi [s]',        6.0,     0, 120, false, 'Geçici rejim simülasyonunun toplam süresi'
 gA, 'dt_ms',    'Zaman adımı Δt [ms]',          1,       0.01, 50, true, 'Euler integrasyon adımı'
};
end

function R = computeModel(p)
% Tüm hesaplar (orijinal scriptteki bölümler 1-4 + şekil verileri).
toRpm = 60 / (2*pi);
Va    = p.Va_nom;
Kphi  = p.Kphi_nom;
TL    = @(w) p.T0 + p.k_load .* w.^2 + p.T_loss;   % toplam yük momenti
R.p        = p;
R.warnings = {};

% --- 1-2. Anma değerleri
R.If_nom    = p.Vf / p.Rf;
R.w_nom     = p.N_nom / toRpm;
R.T_out_nom = p.P_rated / R.w_nom;
R.T_ind_nom = R.T_out_nom + p.T_loss;
R.Ia_rated  = R.T_ind_nom / Kphi;
R.Ea_nom    = Kphi * R.w_nom;
if R.Ea_nom >= Va
    R.warnings{end+1} = sprintf(['Anma zıt EMK (%.1f V) besleme gerilimine eşit/büyük; ' ...
        'parametreler tutarsız olabilir.'], R.Ea_nom);
end

% --- 3. n kademeli yol verme direnci (tam geometrik dizi)
n        = round(p.n_steps);
R.n      = n;
R.Ia_max = p.Ia_ratio * R.Ia_rated;
R_tot1   = Va / R.Ia_max;
if R_tot1 <= p.Ra
    error(['I_a,max = %.1f A için gereken başlangıç direnci (%.3f Ω), R_a''dan (%.3f Ω) ' ...
           'küçük. Yol verme direncine gerek yok; I_max/I_anma oranını düşürün.'], ...
           R.Ia_max, R_tot1, p.Ra);
end
R.lambda = (p.Ra / R_tot1)^(1 / n);
R.Ia_min = R.lambda * R.Ia_max;
R.R_tot  = R_tot1 * R.lambda.^(0:n-1);      % her kademede devredeki toplam direnç
R_next   = [R.R_tot(2:end) p.Ra];
R.R_sec  = R.R_tot - R_next;                 % R_1 ... R_n
w_sw     = (Va - R.Ia_min * R.R_tot) / Kphi; % akımın I_min'e düştüğü hızlar
R.N_sw   = w_sw * toRpm;

if Kphi * R.Ia_max <= TL(0)
    R.warnings{end+1} = sprintf(['Kalkış momenti (%.1f N·m) yük momentini (%.1f N·m) ' ...
        'yenemiyor - motor dönmez.'], Kphi * R.Ia_max, TL(0));
end
stuck = find(Kphi * R.Ia_min <= TL(w_sw));
if ~isempty(stuck)
    R.warnings{end+1} = sprintf(['Kademe %s: motor, akım I_a,min''e düşmeden dengeye ' ...
        'geliyor; kontaktör geçişi gerçekleşmez.'], strjoin(string(stuck), ', '));
end

% --- Şekil 1: Moment-hız zarfı ve yük kesişimi
Kfw  = p.fw_pct / 100 * Kphi;
Vlev = Va * [1 0.75 0.5 1];
Klev = [Kphi Kphi Kphi Kfw];
w_vec = linspace(0, max(Vlev ./ Klev), 400);
c.N_vec   = w_vec * toRpm;
c.T_load  = TL(w_vec);
c.T_motor = zeros(4, numel(w_vec));
c.w_eq    = nan(1, 4);
for i = 1:4
    c.T_motor(i, :) = Klev(i) * (Vlev(i) - Klev(i) * w_vec) / p.Ra;
    f = @(w) Klev(i) * (Vlev(i) - Klev(i) * w) / p.Ra - TL(w);
    if f(0) > 0
        c.w_eq(i) = fzero(f, [0, Vlev(i) / Klev(i)]);
    end
end
c.N_eq = c.w_eq * toRpm;
c.T_eq = TL(c.w_eq);
c.curveLabel = {sprintf('V_a = %g V (Rated Flux)', Vlev(1)), ...
                sprintf('V_a = %g V (Rated Flux)', Vlev(2)), ...
                sprintf('V_a = %g V (Rated Flux)', Vlev(3)), ...
                sprintf('V_a = %g V (%g%% Field Weakening)', Va, p.fw_pct)};
c.eqName = {sprintf('%gV', Vlev(1)), sprintf('%gV', Vlev(2)), sprintf('%gV', Vlev(3)), 'FW'};
c.T_xmax = ceil(max([2.1 * R.T_ind_nom, 1.15 * c.T_eq]) / 50) * 50;
c.N_ymax = max(c.N_vec);
R.fig1 = c;
if isnan(c.w_eq(1))
    R.warnings{end+1} = 'Anma geriliminde motor-yük denge noktası bulunamadı.';
end

% --- Şekil 2: Statik testere dişi akım-hız yörüngesi
s.N = cell(1, n);  s.I = cell(1, n);  s.I_jump = zeros(1, n);
N_start = 0;
for i = 1:n
    s.N{i}      = linspace(N_start, R.N_sw(i), 50);
    s.I{i}      = (Va - Kphi * s.N{i} / toRpm) / R.R_tot(i);
    s.I_jump(i) = (Va - Kphi * w_sw(i)) / R_next(i);
    N_start     = R.N_sw(i);
end
if ~isnan(c.N_eq(1))
    s.N_final = linspace(R.N_sw(n), c.N_eq(1), 80);
    s.I_final = (Va - Kphi * s.N_final / toRpm) / p.Ra;
else
    s.N_final = [];  s.I_final = [];
end
R.starter = s;

% --- Şekil 3: Verim ve kayıplar
effFun = @(I) dcEff(I, p, R.If_nom);
e.Ia = linspace(0.15, 1.4, 200) * R.Ia_rated;
[e.Eff, e.P_cu_arm, e.P_cu_fld, e.P_rot] = effFun(e.Ia);
[I_opt, negEta] = fminbnd(@(I) -effFun(I), e.Ia(1), e.Ia(end));
e.Ia_opt  = I_opt;
e.eta_max = -negEta;
e.ylimEff = [floor(min(e.Eff) / 10) * 10, min(100, ceil(max(e.Eff) / 5) * 5 + 5)];
e.ylimLoss = ceil(1.2 * max([e.P_cu_arm, e.P_cu_fld + e.P_rot]) / 500) * 0.5;
R.eff = e;

% --- Şekil 4: Geçici rejim (Euler integrasyonu)
dt = p.dt_ms / 1000;
t  = 0:dt:p.t_end;
Nt = numel(t);
if Nt > 2e6
    error('Çok fazla zaman adımı (%d). Simülasyon süresini kısaltın veya Δt''yi büyütün.', Nt);
end
w     = zeros(1, Nt);
Ia_t  = zeros(1, Nt);
R_all = [R.R_tot p.Ra];
stage = 1;
t_sw  = nan(1, n);
for k = 1:Nt-1
    Ia_k    = (Va - Kphi * w(k)) / R_all(stage);
    Ia_t(k) = Ia_k;
    % Akım I_min'e düşünce kontaktör bir sonraki kademeye geçer
    if stage <= n && Ia_k <= R.Ia_min && k > 10
        t_sw(stage) = t(k);
        stage = stage + 1;
    end
    dw_dt = (Kphi * Ia_k - (p.T0 + p.k_load * w(k)^2 + p.T_loss)) / p.J_eq;
    if w(k) <= 0 && dw_dt < 0      % kalkış momenti yetmezse motor durur
        dw_dt = 0;
    end
    w(k+1) = w(k) + dw_dt * dt;
end
Ia_t(Nt) = (Va - Kphi * w(Nt)) / R_all(stage);

t_run = NaN;
if ~isnan(c.w_eq(1))
    kr = find(w >= 0.98 * c.w_eq(1), 1);
    if ~isempty(kr), t_run = t(kr); end
end
if any(isnan(t_sw))
    R.warnings{end+1} = sprintf(['Simülasyon süresinde %d kademeden yalnızca %d tanesi ' ...
        'devreden çıkarıldı.'], n, sum(~isnan(t_sw)));
elseif isnan(t_run)
    R.warnings{end+1} = 'Simülasyon süresi %98 hıza ulaşmak için yetersiz.';
end
R.sim = struct('t', t, 'N', w * toRpm, 'Ia', Ia_t, 't_sw', t_sw, 't_run', t_run);
end

function [Eff, P_cu_arm, P_cu_fld, P_rot] = dcEff(Ia, p, If_nom)
w_op     = (p.Va_nom - Ia * p.Ra) / p.Kphi_nom;
P_cu_arm = Ia.^2 * p.Ra;
P_cu_fld = p.Vf * If_nom * ones(size(Ia));
P_rot    = p.T_loss * w_op;
P_in     = p.Va_nom * Ia + P_cu_fld;
P_out    = P_in - P_cu_arm - P_cu_fld - P_rot;
Eff      = P_out ./ P_in * 100;
end

%% ----------------------------- Çizimler --------------------------------
function plotTorqueSpeed(ax, R)
c  = R.fig1;
st = {'b-', 'c--', 'g-.', 'm-'};  lw = [2 1.8 1.8 2];
mk = {'bo', 'cs', 'gd', 'mp'};    mc = 'bcgm';  ms = [8 8 8 9];
hold(ax, 'on');
h = gobjects(1, 0);  lbl = {};
for i = 1:4
    h(end+1)   = plot(ax, c.T_motor(i, :), c.N_vec, st{i}, 'LineWidth', lw(i)); %#ok<AGROW>
    lbl{end+1} = c.curveLabel{i}; %#ok<AGROW>
end
h(end+1)   = plot(ax, c.T_load, c.N_vec, 'k-', 'LineWidth', 2.4);
lbl{end+1} = 'Total Load Curve (T_{load} + T_{loss})';
for i = 1:4
    if ~isnan(c.N_eq(i))
        h(end+1) = plot(ax, c.T_eq(i), c.N_eq(i), mk{i}, 'MarkerSize', ms(i), ...
            'MarkerFaceColor', mc(i)); %#ok<AGROW>
        lbl{end+1} = sprintf('Eq. %s (%.0f rpm)', c.eqName{i}, c.N_eq(i)); %#ok<AGROW>
    end
end
hold(ax, 'off');
xlim(ax, [0, c.T_xmax]);  ylim(ax, [0, c.N_ymax]);
grid(ax, 'on');  box(ax, 'on');
xlabel(ax, 'Electromagnetic Torque T_{ind} (N\cdotm)', 'FontWeight', 'bold');
ylabel(ax, 'Rotor Speed N (rpm)', 'FontWeight', 'bold');
title(ax, 'Figure 1: DC Motor Speed-Torque Envelope & Pump Load Intersection', 'FontWeight', 'bold');
legend(ax, h, lbl, 'Location', 'northeast');
end

function plotStarter(ax, R)
s = R.starter;  n = R.n;
base = [1 0 0; 0 0 1; 1 0 1; 0 0.6 0.2; 0.9 0.5 0; 0 0.6 0.7; 0.55 0.3 0.1; 0.45 0.45 0.45];
hold(ax, 'on');
h = gobjects(1, 0);  lbl = {};
for i = 1:n
    col = base(i, :);
    h(end+1) = plot(ax, s.N{i}, s.I{i}, '-', 'Color', col, 'LineWidth', 2.2); %#ok<AGROW>
    secs = [{'R_a'}, arrayfun(@(k) sprintf('R_%d', k), i:n, 'UniformOutput', false)];
    lbl{end+1} = sprintf('Step %d (%s)', i, strjoin(secs, ' + ')); %#ok<AGROW>
    h(end+1) = plot(ax, [s.N{i}(end) s.N{i}(end)], [s.I{i}(end) s.I_jump(i)], '--', ...
        'Color', col, 'LineWidth', 1.4); %#ok<AGROW>
    lbl{end+1} = sprintf('Cutout R_%d', i); %#ok<AGROW>
end
if ~isempty(s.N_final)
    h(end+1)   = plot(ax, s.N_final, s.I_final, 'k-', 'LineWidth', 2.2);
    lbl{end+1} = 'Full Voltage (R_a only)';
end
yline(ax, R.Ia_max, 'k:', sprintf('I_{a,max} = %.1f A', R.Ia_max), 'LineWidth', 1.5, ...
    'LabelHorizontalAlignment', 'left');
yline(ax, R.Ia_min, 'k:', sprintf('I_{a,min} = %.1f A', R.Ia_min), 'LineWidth', 1.5, ...
    'LabelHorizontalAlignment', 'left');
hold(ax, 'off');
grid(ax, 'on');  box(ax, 'on');
ylim(ax, [0, 1.15 * R.Ia_max]);
xlabel(ax, 'Motor Speed N (rpm)', 'FontWeight', 'bold');
ylabel(ax, 'Armature Current I_a (A)', 'FontWeight', 'bold');
title(ax, sprintf('Figure 2: Armature Current Trajectory During %d-Step Resistance Starting', n), ...
    'FontWeight', 'bold');
legend(ax, h, lbl, 'Location', 'southeast', 'NumColumns', 1 + (n > 4));
end

function plotEfficiency(ax, R)
e = R.eff;
yyaxis(ax, 'left');
h1 = plot(ax, e.Ia, e.Eff, 'b-', 'LineWidth', 2.3);  hold(ax, 'on');
h2 = plot(ax, e.Ia_opt, e.eta_max, 'bo', 'MarkerSize', 8, 'MarkerFaceColor', 'b');
ylabel(ax, 'Motor Efficiency \eta (%)', 'FontWeight', 'bold');
ylim(ax, e.ylimEff);
yyaxis(ax, 'right');
h3 = plot(ax, e.Ia, e.P_cu_arm / 1000, 'r--', 'LineWidth', 1.8);  hold(ax, 'on');
h4 = plot(ax, e.Ia, (e.P_cu_fld + e.P_rot) / 1000, 'g-.', 'LineWidth', 1.8);
ylabel(ax, 'Power Losses (kW)', 'FontWeight', 'bold');
ylim(ax, [0, e.ylimLoss]);
xline(ax, R.Ia_rated, 'k:', sprintf('I_{a,rated} = %.1f A', R.Ia_rated), 'LineWidth', 1.2);
hold(ax, 'off');
grid(ax, 'on');  box(ax, 'on');
xlabel(ax, 'Armature Current I_a (A)', 'FontWeight', 'bold');
title(ax, 'Figure 3: Efficiency & Loss Breakdown vs. Armature Current', 'FontWeight', 'bold');
legend(ax, [h1 h2 h3 h4], ...
    {sprintf('Efficiency (Peak %.2f%% @ %.1f A)', e.eta_max, e.Ia_opt), 'Optimal Point', ...
     'Armature Copper Loss (I_a^2 R_a)', 'Constant Losses (P_f + P_{rot})'}, 'Location', 'south');
end

function plotTransient(a1, a2, R)
s = R.sim;
N_eq = R.fig1.N_eq(1);
plot(a1, s.t, s.N, 'b-', 'LineWidth', 2);  hold(a1, 'on');
for i = find(~isnan(s.t_sw))
    xline(a1, s.t_sw(i), ':', sprintf('R_%d', i), 'Color', [0.35 0.35 0.35], ...
        'LabelVerticalAlignment', 'bottom');
end
if ~isnan(N_eq)
    yline(a1, N_eq, 'k--', sprintf('N_{eq} = %.0f rpm', N_eq), ...
        'LabelHorizontalAlignment', 'right');
end
hold(a1, 'off');
grid(a1, 'on');  box(a1, 'on');
xlim(a1, [0, s.t(end)]);
ylim(a1, [0, max(100, 1.17 * max([s.N, N_eq]))]);
ylabel(a1, 'Speed N (rpm)', 'FontWeight', 'bold');
title(a1, 'Figure 4: Transient Acceleration & Current Switching Response', 'FontWeight', 'bold');

plot(a2, s.t, s.Ia, 'r-', 'LineWidth', 1.8);  hold(a2, 'on');
yline(a2, R.Ia_max, 'k--', sprintf('I_{a,max} = %.1f A', R.Ia_max), 'LineWidth', 1.2);
yline(a2, R.Ia_min, 'k:',  sprintf('I_{a,min} = %.1f A', R.Ia_min), 'LineWidth', 1.2);
hold(a2, 'off');
grid(a2, 'on');  box(a2, 'on');
xlim(a2, [0, s.t(end)]);
ylim(a2, [0, 1.15 * R.Ia_max]);
xlabel(a2, 'Time t (seconds)', 'FontWeight', 'bold');
ylabel(a2, 'Armature Current I_a (A)', 'FontWeight', 'bold');
end

function f = classicFigure(idx, R, vis)
% Seçili grafiği klasik MATLAB figürüne çizer (ayrı pencere / dışa aktarma).
names = {'Figure 1 - Torque-Speed Envelope', 'Figure 2 - Starter Characteristic', ...
         'Figure 3 - Efficiency & Losses', 'Figure 4 - Transient Run-Up Response'};
f = figure('Color', 'w', 'Name', names{idx}, 'Visible', vis, 'Position', [120 120 1000 640]);
switch idx
    case 1, plotTorqueSpeed(axes(f), R);
    case 2, plotStarter(axes(f), R);
    case 3, plotEfficiency(axes(f), R);
    case 4, plotTransient(subplot(2, 1, 1, 'Parent', f), subplot(2, 1, 2, 'Parent', f), R);
end
end

%% ------------------------------ Yardımcılar ----------------------------
function s = onOff(tf)
if tf, s = 'on'; else, s = 'off'; end
end

function s = fmtTime(x)
if isnan(x), s = 'ulaşılamadı'; else, s = sprintf('%.3f s', x); end
end

function s = fmtRpm(x)
if isnan(x), s = 'denge yok'; else, s = sprintf('%.0f rpm', x); end
end
