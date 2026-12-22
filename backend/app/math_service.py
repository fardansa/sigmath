import re

OBJECTIVE = "Mengubah tabel nilai menjadi sketsa grafik fungsi kuadrat"


def parse_formula(raw: str) -> int:
    text = raw.strip().lower().replace("²", "^2").replace("−", "-").replace("–", "-")
    text = re.sub(r"\s+", "", text)
    match = re.fullmatch(r"(?:y=)?x\^2(?:([+-])(\d+))?", text)
    if not match:
        raise ValueError("Gunakan y = x² + c dengan c bilangan bulat −9 sampai 9.")
    sign, value = match.groups()
    c = int(value or 0) * (-1 if sign == "-" else 1)
    if not -9 <= c <= 9:
        raise ValueError("Gunakan y = x² + c dengan c bilangan bulat −9 sampai 9.")
    return c


def formula_for(c: int) -> str:
    return "y = x^2" if c == 0 else f"y = x^2 {'+' if c > 0 else '-'} {abs(c)}"


def math_for(c: int, example_x: int = 1) -> dict:
    if type(example_x) is not int or not -2 <= example_x <= 2:
        raise ValueError('Contoh substitusi harus bilangan bulat dari −2 sampai 2.')
    return {
        "c": c,
        "example_x": example_x,
        "points": [[x, x*x + c] for x in range(-2, 3)],
        "vertex": [0, c],
        "symmetry_x": 0,
        "quiz": {"x": 3, "answer": [3, 9 + c]},
    }


def substitution_narration(c: int, x: int) -> str:
    if type(x) is not int or not -2 <= x <= 2:
        raise ValueError("Contoh substitusi harus bilangan bulat dari −2 sampai 2.")
    operation = (f"Setelah dikurangi {abs(c)}" if c < 0 else
                 f"Setelah ditambah {c}" if c > 0 else "Karena tidak ada konstanta tambahan")
    return (f"Kita mulai dengan mencoba satu nilai x terlebih dahulu. "
            f"Untuk x = {x}, kuadrat nilai x adalah {x*x}. "
            f"{operation}, nilai y adalah {x*x+c}.")


def table_narration(c: int) -> str:
    ys = ", ".join(str(x * x + c) for x in range(-2, 3))
    return (f"Untuk x dari -2 sampai 2, kita peroleh nilai y berturut-turut: {ys}. "
            f"Susun setiap nilai tersebut ke dalam tabel.")
