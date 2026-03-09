function iok=traj_plots(Xmat, Pmat, Lmat, Dmat, Uvec, Cvec, Svec)
% --- traj_plots ---
% This function allows the user to make certain plots of the trajectories
% that have emerged.
% -------------------------------------------------------------------------

iwhich=99;
nhrs = size(Xmat,1);
indx = (1:nhrs).';
NSto = size(Xmat,2);
while (iwhich > 0)
  fprintf('\n\n Which plot to show ? \n');
  for iSto=1:NSto
     fprintf(' Enter %4d to see power and fill level plots',iSto);
     fprintf(' for store #%4d \n',iSto);
  end
  fprintf(' Enter 1001 to plot total losses at storage inputs \n');
  fprintf(' Enter 1002 to plot total self-discharge losses \n');
  fprintf(' Enter 1003 to plot unmet demand \n');
  fprintf(' Enter 1004 to plot curtailed energy \n');
  fprintf(' Enter 1005 to plot slack at each hour \n'); 
  iwhich = input(' Please enter option here: ');
  if (iwhich <= 0)
     fprintf(' User decided not to see (further) plot \n');
  else
     if (iwhich <= NSto)
        Xvec = Xmat(:,iwhich);
        Pvec = Pmat(:,iwhich);
        subplot(2,1,1);
        plot(indx,Xvec);  grid on;
        xlabel(' Time (hrs) -> ');
        ylabel(' Store fill level (GWh) -> ');
        titlstr = sprintf('Fill level of store #%3d vs. time',iSto);
        title(titlstr);
        subplot(2,1,2);
        plot(indx,Pvec);  grid on;
        xlabel(' Time (hrs) -> ');
        ylabel(' Store power level (GW) -> ');
        titlstr = sprintf('Power into store #%3d vs. time',iSto);
        title(titlstr);
     elseif (iwhich==1001)
        Lvec = Lmat*(ones(NSto,1));  % Sum losses at storage inputs.
        subplot(2,1,1);
        plot(indx,cumsum(Lvec));  grid on;
        xlabel(' Time (hrs) -> ');
        ylabel(' Cumulative input losses (GWh) -> ');
        title(' Cumulative losses at storage input vs. time');
        subplot(2,1,2);
        plot(indx,Lvec);  grid on;
        xlabel(' Time (hrs) -> ');
        ylabel(' Hourly loss rate (GW) -> ');
        title(' Hourly losses at storage input vs. time');
     elseif (iwhich==1002)
        Dvec = Dmat*(ones(NSto,1));  % Sum self-discharge losses.
        subplot(2,1,1);
        plot(indx,cumsum(Dvec));  grid on;
        xlabel(' Time (hrs) -> ');
        ylabel(' Cumulative losses (GWh) -> ');
        title(' Cumulative self-discharge losses vs. time');
        subplot(2,1,2);
        plot(indx,Dvec);  grid on;
        xlabel(' Time (hrs) -> ');
        ylabel(' Hourly loss rate (GW) -> ');
        title(' Hourly self-discharge losses vs. time');
     elseif (iwhich==1003)
        subplot(2,1,1);
        plot(indx,cumsum(Uvec));  grid on;
        xlabel(' Time (hrs) -> ');
        ylabel(' Cumulative unmet demand (GWh) -> ');
        title(' Cumulative unmet demand vs. time');
        subplot(2,1,2);
        plot(indx,Uvec);  grid on;
        xlabel(' Time (hrs) -> ');
        ylabel(' Hourly unmet demand (GW) -> ');
        title(' Hourly unmet demand vs. time');
     elseif (iwhich==1004)
        subplot(2,1,1);
        plot(indx,cumsum(Cvec));  grid on;
        xlabel(' Time (hrs) -> ');
        ylabel(' Curtailed energy (GWh) -> ');
        title(' Cumulative curtained energy vs. time');
        subplot(2,1,2);
        plot(indx,Cvec);  grid on;
        xlabel(' Time (hrs) -> ');
        ylabel(' Curtailed power (GW) -> ');
        title(' Power curtailed vs. time');
     elseif (iwhich==1005)
        clf;                       % Previous plot may have had 2 graphs!
        plot(indx,Svec);  grid on;
        xlabel(' Time (hrs) -> ');
        ylabel(' Slack (GW) -> ');
        title(' System Slack vs. time');
     end
  end
end

iok = 0;

end