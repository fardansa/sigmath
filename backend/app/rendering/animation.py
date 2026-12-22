"""Template Manim membaca blueprint terverifikasi dan jadwal audio dari render.py."""
import json
import os
from pathlib import Path

from manim import (
    Axes, Create, Dot, FadeIn, FadeOut, Line, Scene, Text, VGroup,
    RoundedRectangle, UP, DOWN, LEFT, RIGHT, ORIGIN, UL, config, smooth,
)

BG = "#F8F5EF"
NAVY = "#17324D"
RED = "#8E241C"
AMBER = "#E9AD42"
MUTED = "#536171"
BORDER = "#DFD8CA"
WHITE = "#FFFFFF"
config.background_color = BG
config.frame_width = 128 / 9
config.frame_height = 8


def label(text, size=30, color=NAVY, width=None):
    obj = Text(str(text), font="Helvetica Neue", font_size=size, color=color)
    if width and obj.width > width:
        obj.scale_to_fit_width(width)
    return obj


def signed(n):
    return str(n).replace("-", "−")


def formula(c):
    return "y = x²" if c == 0 else f"y = x² {'+' if c > 0 else '−'} {abs(c)}"


class QuadraticLesson(Scene):
    def construct(self):
        timeline = json.loads(Path(os.environ["SIGMATH_TIMELINE"]).read_text())
        bp = timeline["blueprint"]
        c = bp["math"]["c"]
        points = bp["math"]["points"]
        example_x = bp["math"].get("example_x", 1)
        example_y = example_x * example_x + c
        brand = label("Σ  sigmath", 25, NAVY).move_to([-5.9, 3.55, 0])
        topic = label("GRAFIK FUNGSI KUADRAT", 17, MUTED).move_to([4.8, 3.55, 0])
        rule = Line([-6.5, 3.14, 0], [6.5, 3.14, 0], color=BORDER, stroke_width=2)
        self.add(brand, topic, rule)
        self.cursor = 0.0
        previous = VGroup()

        for i, scene in enumerate(bp["scenes"]):
            timing = timeline["scenes"][i]
            start, end = timing["start"], timing["end"]
            if previous:
                self.play(FadeOut(previous), run_time=0.3)
                self.cursor += 0.3
            # Semua waktu mengacu pada audio yang sudah dibuat.
            self.wait_until(start)
            display_title = scene["screen_text"].replace("^2", "²").replace(" - ", " − ")
            title = label(f"0{i + 1}  /  {display_title}", 31, RED, 12)
            title.move_to([-0.1, 2.65, 0])
            self.add(title)
            previous = VGroup(title)
            duration = end - start
            if scene["id"] == "substitute":
                operation = (f" + {c}" if c > 0 else f" − {abs(c)}" if c < 0 else "")
                base = f"({signed(example_x)})" if example_x < 0 else str(example_x)
                content = VGroup(
                    label(formula(c), 54, NAVY),
                    label(f"Masukkan x = {signed(example_x)}", 28, MUTED),
                    label(f"y = {base}²{operation} = {signed(example_y)}", 40, RED, 11),
                ).arrange(DOWN, buff=0.45).move_to([0, 0.15, 0])
                self.play_timed(FadeIn(content[0], shift=UP * .12), duration * .14)
                self.wait_until(start + duration * .16)
                self.play_timed(FadeIn(content[1]), duration * .12)
                self.wait_until(start + duration * .42)
                self.play_timed(FadeIn(content[2], shift=UP * .12), duration * .14)
                previous.add(content)
            elif scene["id"] == "table":
                table = VGroup()
                for row in range(2):
                    cells = ["x" if row == 0 else "y"] + [signed(p[row]) for p in points]
                    for col, value in enumerate(cells):
                        box = RoundedRectangle(width=1.75, height=.82, corner_radius=.12,
                            stroke_color=BORDER, stroke_width=1.5,
                            fill_color=("#F8E9E7" if col == 3 else WHITE), fill_opacity=1)
                        text = label(value, 28, RED if col == 3 else NAVY).move_to(box)
                        cell = VGroup(box, text).move_to([(col - 2.5) * 1.82, .55 - row * .95, 0])
                        table.add(cell)
                self.play_timed(FadeIn(table[0:6]), duration * .15)
                self.wait_until(start + duration * .22)
                self.play_timed(FadeIn(table[6:12]), duration * .18)
                previous.add(table)
            elif scene["id"] in ("plot", "curve"):
                ymin, ymax = min(-2, c - 2), max(2, c + 10)
                axes = Axes(x_range=[-3.2, 3.2, 1], y_range=[ymin, ymax, 2],
                    x_length=7.5, y_length=3.65, tips=False,
                    axis_config={"color": NAVY, "stroke_width": 2},
                ).move_to([1.9, .0, 0])
                grid = VGroup()
                for x in range(-3, 4):
                    grid.add(Line(axes.c2p(x, ymin), axes.c2p(x, ymax),
                                  color=BORDER, stroke_width=1))
                    grid.add(label(signed(x), 19, MUTED).next_to(axes.c2p(x, ymin), DOWN, buff=.12))
                for y in range(ymin, ymax + 1, 2):
                    grid.add(Line(axes.c2p(-3.2, y), axes.c2p(3.2, y),
                                  color=BORDER, stroke_width=1))
                    grid.add(label(signed(y), 19, MUTED).next_to(axes.c2p(-3.2, y), LEFT, buff=.1))
                grid.add(label("x", 22, NAVY).next_to(axes.c2p(3.2, 0), RIGHT, buff=.1))
                grid.add(label("y", 22, NAVY).next_to(axes.c2p(0, ymax), UP, buff=.1))
                dots = VGroup(*[Dot(axes.c2p(x, y), radius=.075, color=AMBER) for x, y in points])
                side = VGroup(
                    label(formula(c), 29, RED, 3.5),
                    label("Titik puncak", 20, MUTED),
                    label(f"(0, {signed(c)})", 30, NAVY, 3.5),
                ).arrange(DOWN, buff=.22).move_to([-4.9, .0, 0])
                self.play_timed(FadeIn(grid, axes, side), duration * .16)
                previous.add(grid, axes, side)
                if scene["id"] == "plot":
                    for j, dot in enumerate(dots):
                        self.wait_until(start + duration * (.22 + j * .13))
                        self.play_timed(FadeIn(dot, scale=1.3), duration * .105)
                else:
                    self.add(dots)
                    curve = axes.plot(lambda x: x*x+c, x_range=[-3.1, 3.1],
                                      color=RED, stroke_width=4, use_smoothing=True)
                    self.wait_until(start + duration * .22)
                    self.play_timed(Create(curve, rate_func=smooth), duration * .48)
                    previous.add(curve)
                previous.add(dots)
            elif scene["id"] == "quiz":
                question = label("Jika x = 3, di mana titiknya?", 38, NAVY, 12).move_to([0, .65, 0])
                operation = (f" + {c}" if c > 0 else f" − {abs(c)}" if c < 0 else "")
                calculation = label(f"y = 3²{operation} = {signed(9+c)}", 34, NAVY, 11).move_to([0, -.25, 0])
                answer = label(f"Jawaban  (3, {signed(9+c)})", 36, RED, 10).move_to([0, -1.3, 0])
                self.add(question)
                previous.add(question)
                reveal = timing["reveal"]
                self.wait_until(timing.get("solution", reveal))
                self.play_timed(FadeIn(calculation), .35)
                previous.add(calculation)
                self.wait_until(reveal)
                self.play_timed(FadeIn(answer, shift=UP * .15), .35)
                previous.add(answer)
            self.wait_until(end)

    def wait_until(self, time):
        if time > self.cursor:
            self.wait(time - self.cursor)
            self.cursor = time

    def play_timed(self, animation, duration):
        duration = min(.7, max(.1, duration))
        self.play(animation, run_time=duration)
        self.cursor += duration
