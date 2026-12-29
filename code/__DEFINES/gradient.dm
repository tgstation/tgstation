#define rgb_gradient(index, args...) gradient(args, index = index)
#define hsl_gradient(index, args...) gradient(args, space = COLORSPACE_HSL, index = index)
#define hsv_gradient(index, args...) gradient(args, space = COLORSPACE_HSV, index = index)
