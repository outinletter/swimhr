# Builds SwimHR App Store ad screenshots (1206x2622) from raw iPhone captures in app-store/screenshots/.
from PIL import Image, ImageDraw, ImageFont
import glob, os
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'screenshots')
FONT = '/System/Library/Fonts/AppleSDGothicNeo.ttc'
BG, TITLE, EYE, SUB = (10, 28, 52), (255, 255, 255), (126, 205, 242), (176, 196, 222)
SETS = {
    'ko': [
        ('raw-1.png', 'SUMMARY', '수영 기록을 한눈에', '거리·시간·페이스·평균 심박을 일·주·월·연으로'),
        ('raw-2.png', 'HEART RATE', '내 심박은 범위 어디쯤?', '최저~최고 심박 막대 위에 평균을 점으로 표시'),
        ('raw-3.png', 'ZONES & RECOVERY', '심박 구간과 회복 심박', '구간별 시간, 세트 후 회복, 랩별 SWOLF'),
    ],
    'en': [
        ('raw-1.png', 'SUMMARY', 'Your swims at a glance', 'Distance, time, pace and heart rate by day, week, month, year'),
        ('raw-2.png', 'HEART RATE', 'Where is your heart rate?', 'A dot on your lowest-to-highest range bar'),
        ('raw-3.png', 'ZONES & RECOVERY', 'Zones and recovery', 'Time in zone, recovery after each set, SWOLF per lap'),
    ],
}
def font(size, idx): return ImageFont.truetype(FONT, size, index=idx)
def fitted(draw, text, size, idx, width):
    while size > 20 and draw.textlength(text, font=font(size, idx)) > width: size -= 2
    return font(size, idx)
def centered(draw, W, y, text, f, fill, spacing=0):
    w = draw.textlength(text, font=f) + spacing * (len(text) - 1)
    x = (W - w) / 2
    for ch in (text if spacing else [text]):
        draw.text((x, y), ch, font=f, fill=fill); x += draw.textlength(ch, font=f) + spacing
for old in glob.glob(os.path.join(D, 'appstore-*.png')): os.remove(old)
for lang, shots in SETS.items():
    for i, (src, eyebrow, title, sub) in enumerate(shots, 1):
        shot = Image.open(os.path.join(D, src)).convert('RGB')
        if src == 'raw-1.png':  # hide the "TestFlight" back label in the status bar
            bgc = shot.getpixel((700, 112))
            ImageDraw.Draw(shot).rectangle((20, 98, 300, 142), fill=bgc)
        W, H = 1206, 2622
        canvas = Image.new('RGB', (W, H), BG)
        d = ImageDraw.Draw(canvas)
        centered(d, W, 150, eyebrow, font(34, 6), EYE, spacing=8)
        centered(d, W, 218, title, fitted(d, title, 92, 6, W - 90), TITLE)
        centered(d, W, 350, sub, fitted(d, sub, 46, 2, W - 90), SUB)
        top, bottom, radius = 480, 70, 70
        sh = H - top - bottom
        sw = round(shot.width * sh / shot.height)
        shot = shot.resize((sw, sh), Image.LANCZOS)
        mask = Image.new('L', (sw, sh), 0)
        ImageDraw.Draw(mask).rounded_rectangle((0, 0, sw - 1, sh - 1), radius=radius, fill=255)
        x = (W - sw) // 2
        d.rounded_rectangle((x - 6, top - 6, x + sw + 5, top + sh + 5), radius=radius + 6, fill=(40, 78, 120))
        canvas.paste(shot, (x, top), mask)
        out = os.path.join(D, f'appstore-{lang}-{i}.png')
        canvas.save(out)
        print(out, canvas.size)
