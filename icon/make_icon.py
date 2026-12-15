import sys
from PIL import Image, ImageDraw, ImageFont
font_path, out_dir = sys.argv[1], sys.argv[2]
G = 64
img = Image.new("RGBA", (G, G), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
BLUE=(0,0,0xAA,255); GRAY=(0xAA,0xAA,0xAA,255); WHITE=(255,255,255,255)
BLACK=(0,0,0,255); DGRAY=(0x55,0x55,0x55,255); CYAN=(0,0xAA,0xAA,255)
NAVY=(0,0,0x80,255); LGRAY=(0xC0,0xC0,0xC0,255)
x0,y0,x1,y1 = 1,6,62,57          # fenetre
# ombre portee
# bord facon Windows 3.x / 95
d.rectangle([x0,y0,x1,y1], fill=LGRAY)
d.line([x0,y0,x1,y0], fill=WHITE); d.line([x0,y0,x0,y1], fill=WHITE)
d.line([x0,y1,x1,y1], fill=BLACK); d.line([x1,y0,x1,y1], fill=BLACK)
d.line([x0+1,y1-1,x1-1,y1-1], fill=DGRAY); d.line([x1-1,y0+1,x1-1,y1-1], fill=DGRAY)
# barre de titre
d.rectangle([x0+2,y0+2,x1-2,y0+7], fill=NAVY)
for bx in (x1-8, x1-14):          # deux boutons
    d.rectangle([bx,y0+3,bx+4,y0+6], fill=LGRAY)
    d.line([bx,y0+6,bx+4,y0+6], fill=BLACK); d.line([bx+4,y0+3,bx+4,y0+6], fill=BLACK)
d.rectangle([x0+3,y0+3,x0+6,y0+6], fill=LGRAY)   # menu systeme
d.line([x0+4,y0+4,x0+5,y0+4], fill=BLACK)
# ecran bleu
sx0,sy0,sx1,sy1 = x0+2,y0+9,x1-2,y1-2
d.rectangle([sx0,sy0,sx1,sy1], fill=BLUE)
# texte VGA, sans lissage
f = ImageFont.truetype(font_path, 16)
txt = Image.new("1", (G, 16), 0)
ImageDraw.Draw(txt).text((0,0), "C:\\>ED", font=f, fill=1)
tx, ty = sx0+1, sy0+4
for yy in range(16):
    for xx in range(48):
        if txt.getpixel((xx,yy)): img.putpixel((tx+xx, ty+yy), GRAY)
# curseur souligne blanc
cx = tx+48
d.rectangle([cx, ty+13, cx+6, ty+14], fill=WHITE)
# barre d'etat cyan
d.rectangle([sx0,sy1-3,sx1,sy1], fill=CYAN)
img.save(out_dir+"/icon64.png")
big = img.resize((1024,1024), Image.NEAREST)
big.save(out_dir+"/icon1024.png")
# ICNS : chaque taille par plus proche voisin
sizes=[16,32,64,128,256,512,1024]
imgs=[img.resize((s,s), Image.NEAREST) for s in sizes]
imgs[-1].save(out_dir+"/ED.icns", append_images=imgs[:-1])
