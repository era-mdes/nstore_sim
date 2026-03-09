function iok=backspac(nchar);
% --- backspac ---
% This function prints "backspace" character <nchar> times.
% This is useful for producing non-scrolling lines of output.
% Note that printing characters to screen has an overhead so this
% should be used vary sparingly. However, it is a comfort to the user to 
% see that a process is still going!
% -------------------------------------------------------------------------

if (nchar>0)
   for ichar=1:nchar
      fprintf('\b');
   end
end

iok=0;

end