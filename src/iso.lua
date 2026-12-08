local I = {w=64,h=32}
function I.project(x,y)
 return (x-y)*I.w/2,(x+y)*I.h/2
end
function I.unproject(x,y)
 return x/I.w+y/I.h,y/I.h-x/I.w
end
return I
