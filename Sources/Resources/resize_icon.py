from PIL import Image
import os

os.makedirs('AppIcon.iconset', exist_ok=True)
original = Image.open('AppIcon.png').convert('RGBA')

sizes = [1024, 512, 256, 128, 64, 32, 16]
scale = 0.85  # 85% of original size - appropriate margin

for size in sizes:
    new_size = int(size * scale)
    resized = original.resize((new_size, new_size), Image.LANCZOS)
    padded = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    offset = ((size - new_size) // 2, (size - new_size) // 2)
    padded.paste(resized, offset)
    padded.save(f'AppIcon.iconset/icon_{size}x{size}.png')

print('Icons created successfully with 85% scale')