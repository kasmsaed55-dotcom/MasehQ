from PIL import Image, ImageDraw, ImageFilter

S = 1024
img = Image.new('RGB', (S, S))
d = ImageDraw.Draw(img)
for y in range(S):
    t = y / S
    d.line([(0, y), (S, y)], fill=(int(40 - 30 * t), int(120 - 80 * t), int(230 - 100 * t)))

def layer(box, radius, fill, blur=0):
    global img
    l = Image.new('RGBA', (S, S))
    ImageDraw.Draw(l).rounded_rectangle(box, radius, fill=fill)
    if blur:
        l = l.filter(ImageFilter.GaussianBlur(blur))
    img = Image.alpha_composite(img.convert('RGBA'), l)

layer((270, 220, 800, 870), 60, (0, 0, 0, 120), 30)      # shadow
layer((250, 180, 770, 830), 60, (190, 205, 230, 255))    # page edge
layer((235, 160, 755, 805), 60, (255, 255, 255, 255))    # page
d = ImageDraw.Draw(img)
for y in (290, 370, 450):
    d.rounded_rectangle((320, y, 670, y + 32), 16, fill=(160, 180, 215))
d.ellipse((370, 530, 560, 720), outline=(20, 86, 200), width=48)
d.line((520, 680, 610, 765), fill=(20, 86, 200), width=48)
layer((170, 493, 854, 517), 12, (0, 230, 255, 120), 18)  # scan glow
layer((190, 499, 834, 511), 6, (0, 220, 255, 255))
img.convert('RGB').save('assets/icon.png')
