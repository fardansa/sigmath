"""Ubah notasi matematika MVP menjadi teks tutur sebelum masuk ke TTS."""
import re

_SMALL = ("nol", "satu", "dua", "tiga", "empat", "lima", "enam",
          "tujuh", "delapan", "sembilan", "sepuluh", "sebelas")


class UnsupportedSpeechNotation(ValueError):
    pass


def integer_words(n: int) -> str:
    if n < 0:
        return "negatif " + integer_words(-n)
    if n < 12:
        return _SMALL[n]
    if n < 20:
        return _SMALL[n - 10] + " belas"
    if n < 100:
        q, r = divmod(n, 10)
        return _SMALL[q] + " puluh" + (" " + integer_words(r) if r else "")
    if n < 1000:
        q, r = divmod(n, 100)
        return ("seratus" if q == 1 else _SMALL[q] + " ratus") + (
            " " + integer_words(r) if r else "")
    if n < 1000000:
        q, r = divmod(n, 1000)
        return ("seribu" if q == 1 else integer_words(q) + " ribu") + (
            " " + integer_words(r) if r else "")
    return " ".join(_SMALL[int(d)] for d in str(n))


def _number(raw: str) -> str:
    return integer_words(int(re.sub(r"\s+", "", raw)))


_SIGNED = r"[+-]?\s*\d+"


def speech_text(text: str) -> str:
    """Hanya salinan untuk suara yang berubah. Notasi layar tetap utuh."""
    text = text.translate(str.maketrans({"−": "-", "–": "-", "﹣": "-", "－": "-",
                                        "＋": "+", "＝": "="}))
    text = text.replace(r"\left", "").replace(r"\right", "")
    text = text.replace("$", "")
    text = re.sub(r"\bpasangan\s*\(\s*x\s*,\s*y\s*\)", "pasangan koordinat x dan y", text, flags=re.I)
    text = re.sub(r"\bkoordinat\s*\(\s*x\s*,\s*y\s*\)(?:-nya)?", "koordinat titik tersebut", text, flags=re.I)
    text = re.sub(r"\(\s*x\s*,\s*y\s*\)", "pasangan koordinat x dan y", text)
    # Koordinat harus diproses sebelum koma desimal dan angka tunggal.
    coordinate = rf"\(\s*({_SIGNED})\s*,\s*({_SIGNED})\s*\)"
    text = re.sub(coordinate, lambda m: (
        f"titik dengan koordinat {_number(m[1])} koma {_number(m[2])}"
    ), text)
    text = re.sub(r"\btitik titik dengan koordinat", lambda m: m[0].split()[0] + " dengan koordinat", text, flags=re.IGNORECASE)
    text = re.sub(r"(\btitik puncak) titik dengan koordinat", r"\1 memiliki koordinat", text, flags=re.IGNORECASE)
    text = re.sub(r"(\btitik puncaknya) titik dengan koordinat", r"\1 berada pada koordinat", text, flags=re.I)
    # Terima variasi notasi yang umum di blueprint, termasuk spasi setelah caret.
    power = r"(?:\^\s*\{\s*([23])\s*\}|\^\s*([23])|\*\*\s*([23])|[ˆ＾]\s*([23])|([²³]))"
    def exponent(m):
        value = next(g for g in m.groups()[1:] if g is not None)
        return m[1] + (" kuadrat" if value in ("2", "²") else " pangkat tiga")
    text = re.sub(r"([a-zA-Z])\s*" + power, exponent, text)
    # Operator pengurangan berbeda dari tanda bilangan negatif.
    operand = r"(?:\bkuadrat|\btiga|\b[xy]|\d)"
    text = re.sub(rf"({operand})\s*-\s*(?=\d)", r"\1 dikurangi ", text)
    text = re.sub(rf"({operand})\s*\+\s*(?=\d)", r"\1 ditambah ", text)
    text = re.sub(r"\b([xy])\s*-\s*([xy])\b", r"\1 dikurangi \2", text)
    text = re.sub(r"\b([xy])\s*\+\s*([xy])\b", r"\1 ditambah \2", text)
    text = text.replace("=", " sama dengan ")
    # Koma tanpa spasi di luar pasangan koordinat adalah desimal.
    text = re.sub(r"(?<![\w.,])(-\s*\d+|\d+)[,.](\d+)(?![\d,])",
                  lambda m: f"{_number(m[1])} koma " +
                  " ".join(_SMALL[int(d)] for d in m[2]), text)
    text = re.sub(r"(?<!\w)-\s*(\d+)",
                  lambda m: "negatif " + _number(m[1]), text)
    text = re.sub(r"(?<!\w)\+\s*(\d+)",
                  lambda m: "positif " + _number(m[1]), text)
    text = re.sub(r"(?<!\w)\d+(?!\w)", lambda m: _number(m[0]), text)
    # Jangan kirim simbol matematika yang belum dikenali ke mesin suara.
    if re.search(r"[\d^*+ˆ＾²³⁰¹⁴⁵⁶⁷⁸⁹=\\]|(?<![a-zA-Z])-|-(?![a-zA-Z])|[()]\s*[,−-]|[,−-]\s*[()]", text):
        raise UnsupportedSpeechNotation("Notasi narasi belum didukung untuk suara.")
    return re.sub(r"\s+", " ", text).strip()
