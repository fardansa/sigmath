import base64
import getpass
import json
import mimetypes
from pathlib import Path

import requests

API_KEY = getpass.getpass("Masukkan API key Netra: ")
URL = "https://api.netraruntime.com/v1/chat/completions"
MODEL = "deepseek/deepseek-v4.1-flash"

headers = {
    "Authorization": f"Bearer {API_KEY}",
    "Content-Type": "application/json",
}

print("\n1. Tes koneksi")
print("2. Tes baca foto")
print("3. Tes blueprint")
choice = input("Pilih tes: ").strip()

if choice == "1":
    content = "Jelaskan kecerdasan buatan dalam satu kalimat bahasa Indonesia."

elif choice == "2":
    path = Path(input("Nama file foto, contoh soal.jpg: ").strip())
    if not path.is_file():
        raise SystemExit("File foto tidak ditemukan.")

    mime = mimetypes.guess_type(path)[0]
    if mime not in ("image/jpeg", "image/png"):
        raise SystemExit("Gunakan JPG atau PNG.")

    image = base64.b64encode(path.read_bytes()).decode()
    content = [
        {
            "type": "text",
            "text": (
                "Baca rumus matematika pada foto. "
                "Kembalikan hanya rumus dalam format y = x^2 - 4. "
                "Jika tidak terbaca, jawab TIDAK_TERBACA."
            ),
        },
        {
            "type": "image_url",
            "image_url": {"url": f"data:{mime};base64,{image}"},
        },
    ]

elif choice == "3":
    content = """
Buat blueprint penjelasan grafik fungsi y = x² - 4
untuk guru matematika dalam bahasa Indonesia.

Kembalikan JSON valid tanpa markdown.
Gunakan lima adegan dengan id:
substitute, table, plot, curve, quiz.

Setiap adegan memiliki:
- id
- narration
- screen_text

Narasi harus alami, ringkas, dan mudah dipahami siswa.
"""

else:
    raise SystemExit("Pilihan tidak valid.")

try:
    response = requests.post(
        URL,
        headers=headers,
        json={
            "model": MODEL,
            "messages": [{"role": "user", "content": content}],
            "max_tokens": 1000 if choice == "3" else 300,
            "reasoning": {"enabled": False},
        },
        timeout=90,
    )

    if response.ok:
        result = response.json()
        print("\nHASIL AI\n")
        print(result["choices"][0]["message"]["content"])
        print("\nPenggunaan token:", result.get("usage"))
    else:
        print("Permintaan gagal. HTTP:", response.status_code)

except requests.RequestException:
    print("Koneksi gagal. Periksa internet dan coba kembali.")