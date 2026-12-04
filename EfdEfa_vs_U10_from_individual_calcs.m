%% Mon Dec  8 04:38:24 PM CST 2025
%% Last updated 12/4/2026

%% Filename: EfdEfa_vs_U10_from_individual_calcs.m
%% Purpose: Take the Doppler Shift results (still with individual records, organized into files,
%%              one file per U10 bin) and put together, do the final QC, save a .mat file, 
%%              and make a simple plot.
clear

U10=1:30; % I use 4:25 in call_Doppler_shift_Spotter_*.m
POPCUTOFF=45;

%% buoytype=1 is 82% of the dataset and has small freq range
%% buoytype=2 is 18% of the dataset and has large freq range
%% buoytype=3 is both datasets combined
buoytype=2;
freq_wanted=0.4; % test frequency

MINRAT=0.1 % ratio for flagging record as bad
METHOD=1; % determines input .mat file

%% Compute array of E(0.4) of parametric model
grav=9.81;
ft_method=1;    verbose=0;    iplot=0;
for iu=1:length(U10)
  fp=0.13*grav/U10(iu); % PM
  Efpar1(iu)=Holthuijsen_Forristall_spectrum(U10(iu),freq_wanted,fp,ft_method,verbose,iplot);
end

found_at_least_one_file=0;
for iu=1:length(U10)
  disp('%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%')
  disp(['1: iu = ' num2str(iu) ' and U10 = ' num2str(U10(iu))])

  %%  pick the smallest ISKIP
  gotone=0;
  for ISKIP=1:2
    %% NB: the records in these mat files do not have the QC using the parametric model applied yet. We finish that in the current script.
    matfile=['EfDSTF.buoy' num2str(buoytype) '.U10_' sprintf('%2.2d',U10(iu)) '.freq_' num2str(freq_wanted) '.ISKIP_' num2str(ISKIP) '.Method_' num2str(METHOD) '.mat'];
    if exist(matfile)==2
      disp([matfile ' found.'])
      gotone=1;
      MYSKIP(iu)=ISKIP;
      break
    else
      disp([matfile ' not found.'])
    end
    disp(['ISKIP=' num2str(ISKIP)])
  end
  clear ISKIP
  if gotone==0
    disp(['no matfiles found.'])
    if U10(iu)>5 && U10(iu)<12 % we should always have files for this case, so treat it as an error
      error('This is probably an error....stopping to debug')
    end
    EfaEfd_vs_U(iu)=NaN;
    EfDSTF_vs_U(iu)=NaN;
    EfTF_vs_U(iu)=NaN;
    MYSKIP(iu)=NaN;
    num_in_bin(iu)=0;
    EfTF_Q_U{iu}=[NaN NaN NaN];
    EfDSTF_Q_U{iu}=[NaN NaN NaN];
    continue
  end
  clear gotone

  load(matfile,'EfDSTF','EfTF','U10_save')
  U10all=U10_save; clear U10_save
  found_at_least_one_file=1;

  %% Begin QC for cases that are well below expectation derived from parametric model
  %% Interpolate to the U10 of each individual record
  Efparametric=interp1(U10,Efpar1,U10all);
  if length(EfTF)==length(Efparametric) && length(EfDSTF)==length(Efparametric)
    disp('ok')
  else
    error('mismatch')
  end
  RAT1=EfTF./Efparametric;
  RAT2=EfDSTF./Efparametric;
  disp(['%% before QC: length(EfTF) = ' num2str(length(EfTF))])
  %% Remove cases with RAT>MINRAT
  ii=find(RAT1<MINRAT | RAT2<MINRAT);
  U10all(ii)=-1;
  ii=find(U10all>0);
  U10all=U10all(ii);
%  EfaEfdTF=EfaEfdTF(ii);
  EfDSTF=EfDSTF(ii);
  EfTF=EfTF(ii);
  clear ii
  disp(['%% MINRAT = ' num2str(MINRAT) ' ; length(U10all) = ' num2str(length(U10all))])
  %% End QC for cases that are well below expectation derived from parametric model

  num_in_bin(iu)=length(EfTF);
  if num_in_bin(iu) < POPCUTOFF
    EfTF_vs_U(iu)=NaN;
    EfDSTF_vs_U(iu)=NaN;
    EfTF_Q_U{iu}=[NaN NaN NaN];
    EfDSTF_Q_U{iu}=[NaN NaN NaN];
    num_in_bin(iu)=0;    
  else
    EfDSTF_vs_U(iu)=mean(EfDSTF);
    EfDSTF_Q_U{iu}=quantile(EfDSTF,[.25 .50 .75]); % the quartiles
    EfTF_vs_U(iu)=mean(EfTF);
    EfTF_Q_U{iu}=quantile(EfTF,[.25 .50 .75]); % the quartiles
  end
  disp(['2: iu = ' num2str(iu) ' and U10 = ' num2str(U10(iu))])

  clear EfaEfdTF EfDSTF
  disp('%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%')
end
clear iu
if found_at_least_one_file==0
  error('We did not find any files')
end

NN=sum(num_in_bin);
disp(['NN = ' num2str(NN)]);
% buoy type 1 : NN = 1,151,847
% buoy type 2 : NN =   546,817
%% (optional) save for separate plotting
str=['save -v7 EfDSTF_vs_U.buoy' num2str(buoytype) '.freq_' num2str(freq_wanted) '.ISKIP_' num2str(max(MYSKIP)) '.Method_' num2str(METHOD) '.mat U10 MYSKIP EfaEfd_vs_U EfDSTF_vs_U EfTF_vs_U EfDSTF_Q_U EfTF_Q_U num_in_bin'];disp(str);eval(str)

fztitle=15;
lw=3;ms=12;
TSTR=['f= ' num2str(freq_wanted) ' Hz ; buoy type ' num2str(buoytype)];

env = detect_matlab_or_octave();
if env.isOctave
  is_octave=1;
else
  is_octave=0;
end

figure(1),clf,hold off

subplot(2,1,1)
plot(U10,EfaEfd_vs_U,'bx','linewidth',lw,'markersize',ms)
grid on
xlabel('U10 (m/s)')
ylabel('Efa/Efd')
title(TSTR,'fontweight','normal','fontsize',fztitle)
axis([1 25 0 2.5])

subplot(2,1,2)
if is_octave==1
  plot(U10,EfTF_vs_U,'bx','linewidth',lw,U10,EfDSTF_vs_U,'r+','linewidth',lw)
else
  plot(U10,EfTF_vs_U,'bx',U10,EfDSTF_vs_U,'r+','linewidth',lw,'markersize',ms)
end
grid on
xlabel('U10 (m/s)')
ylabel('E(f) (m2/Hz)')
legend('original','Doppler-shifted','location','northwest')
title(TSTR,'fontweight','normal','fontsize',fztitle)
axis([1 25 0 0.12])

pause(0.5)
orient('tall')
pause(0.5)
str=['print -dpng EfaEfd_vs_U.buoy' num2str(buoytype) '.freq_' num2str(freq_wanted) '.ISKIP_' num2str(max(MYSKIP)) '.Method_' num2str(METHOD) '.png'];disp(str);eval(str)
