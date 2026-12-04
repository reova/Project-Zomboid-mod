"""Draw a small, legible typography cover for the Workshop staging package."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
root=Path(__file__).resolve().parents[1]
im=Image.new('RGB',(768,768),'#16242b');d=ImageDraw.Draw(im)
font='C:/Windows/Fonts/msyhbd.ttc'
regular='C:/Windows/Fonts/msyh.ttc'
d.rounded_rectangle((38,38,730,730),radius=40,fill='#1c3038',outline='#527f77',width=3)
d.rounded_rectangle((220,96,416,176),radius=20,fill='#72bc9e')
d.rounded_rectangle((190,144,580,354),radius=27,fill='#72bc9e')
d.rounded_rectangle((224,198,548,326),radius=12,fill='#203c42')
for y,w in [(227,204),(264,166),(301,126)]:
    d.line((261,y,261+w,y),fill='#d9f3e8',width=10)
def centered(text,y,size,bold=True,fill='#f2f6ee'):
    f=ImageFont.truetype(font if bold else regular,size)
    box=d.textbbox((0,0),text,font=f)
    d.text(((768-(box[2]-box[0]))/2,y),text,font=f,fill=fill)
centered('中文模组',396,81)
centered('备注与分类',501,81)
centered('八大分类 · 自由修改',637,34,False,'#a9cfc0')
im.resize((256,256),Image.Resampling.LANCZOS).save(root/'preview.png',optimize=True)
print('Workshop cover: preview.png, 256 x 256')
