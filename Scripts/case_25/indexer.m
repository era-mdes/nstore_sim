
if (indx<10)
   strcmmd= sprintf('save data_00%1d this that',indx);
elseif (indx<100)
   strcmmd= sprintf('save data_0%2d this that',indx);
elseif (indx<1000)
   strcmmd= sprintf('save data_%3d this that',indx);
else
   fprintf('Number too large. Please break out here:');  pause
end

