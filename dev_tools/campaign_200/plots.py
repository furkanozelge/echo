#!/usr/bin/env python3
"""Data-driven QA artifacts for the 200-level campaign (§44).

Three of the required captures are not screenshots — they are questions about
the campaign's SHAPE that a picture of a level cannot answer:

  DIFFICULTY_CURVE            does difficulty rise, and does it breathe? (§33)
  ECHO_RELEVANCE_CURVE        is the Echo irrelevant for long stretches? (§59)
  MECHANIC_PROGRESSION_MATRIX does any mechanic appear once and vanish? (§15)

All three read dev_tools/campaign_200/campaign_manifest.json, which build.py
emits from the curated specs, so they can never drift from the levels.

Usage:  python3 dev_tools/campaign_200/plots.py
"""

from __future__ import annotations

import json
import os

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.patches import Rectangle  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "dev_tools", "captures", "campaign_200")

# The game's own palette, so the artifacts read as part of the project.
PAPER = "#F6F2E6"
INK = "#2B2622"
MUTED = "#8A8171"
BRONZE = "#C8AB79"
INDIGO = "#232942"
MINT = "#37785D"
CORAL = "#D1524A"

CHAPTERS = ["SPACE", "THE ECHO", "STATE", "TIME", "COMMITMENT",
            "MOTION", "SIGNALS", "CHOREOGRAPHY", "SYNTHESIS", "MASTERY"]


def load():
    with open(os.path.join(HERE, "campaign_manifest.json")) as fh:
        return sorted(json.load(fh), key=lambda lv: lv["campaign_index"])


def _frame(ax, title, subtitle=""):
    ax.set_facecolor(PAPER)
    ax.set_title(title, color=INK, fontsize=15, loc="left", pad=16, weight="bold")
    if subtitle:
        ax.text(0.0, 1.015, subtitle, transform=ax.transAxes,
                color=MUTED, fontsize=9.5, va="bottom")
    for side in ("top", "right"):
        ax.spines[side].set_visible(False)
    for side in ("left", "bottom"):
        ax.spines[side].set_color(MUTED)
    ax.tick_params(colors=MUTED, labelsize=9)


def _chapter_bands(ax, ymax):
    """Alternating chapter bands, so a spike can be read against its chapter."""
    for c in range(10):
        if c % 2 == 0:
            ax.add_patch(Rectangle((c * 20 + 0.5, 0), 20, ymax,
                                   color=INK, alpha=0.035, zorder=0))
        ax.text(c * 20 + 10.5, ymax * 0.97, str(c + 1), ha="center", va="top",
                color=MUTED, fontsize=8, zorder=1)


def difficulty_curve(levels):
    idx = [lv["campaign_index"] for lv in levels]
    reasoning = [lv["reasoning_difficulty"] for lv in levels]
    execution = [lv["execution_difficulty"] for lv in levels]

    fig, ax = plt.subplots(figsize=(15, 5.2), facecolor=PAPER)
    _frame(ax, "Difficulty curve",
           "Reasoning vs execution across all 200 levels. It should rise and BREATHE — "
           "recovery levels after every spike (§33) — and reasoning should lead.")
    _chapter_bands(ax, 5.4)
    ax.plot(idx, reasoning, color=INDIGO, linewidth=1.9, label="reasoning", zorder=3)
    ax.plot(idx, execution, color=BRONZE, linewidth=1.6, label="execution", zorder=2)
    # Capstones are the intended spikes; mark them so a spike can be judged.
    caps = [lv["campaign_index"] for lv in levels if lv["campaign_index"] % 20 == 0]
    ax.scatter(caps, [levels[c - 1]["reasoning_difficulty"] for c in caps],
               s=34, color=MINT, zorder=4, label="chapter capstone")
    ax.set_xlim(0.5, 200.5)
    ax.set_ylim(0, 5.4)
    ax.set_xlabel("campaign level", color=MUTED, fontsize=9)
    ax.set_ylabel("difficulty (1-5)", color=MUTED, fontsize=9)
    legend = ax.legend(frameon=False, loc="lower right", fontsize=9)
    for text in legend.get_texts():
        text.set_color(MUTED)
    fig.tight_layout()
    fig.savefig(os.path.join(OUT, "DIFFICULTY_CURVE.png"), dpi=110, facecolor=PAPER)
    plt.close(fig)


def echo_relevance_curve(levels):
    idx = [lv["campaign_index"] for lv in levels]
    loops = [lv["target_loops"] for lv in levels]
    required = [lv["echo_required"] for lv in levels]

    fig, ax = plt.subplots(figsize=(15, 4.6), facecolor=PAPER)
    _frame(ax, "Echo relevance",
           "Target loop count per level, and which levels REQUIRE committing one. "
           "A long flat run of Echo-free levels is a stop condition (§59).")
    _chapter_bands(ax, 3.6)
    ax.bar([i for i, r in zip(idx, required) if r],
           [lv for lv, r in zip(loops, required) if r],
           color=INDIGO, width=0.85, label="Echo required", zorder=3)
    ax.bar([i for i, r in zip(idx, required) if not r],
           [max(lv, 0.35) for lv, r in zip(loops, required) if not r],
           color=MUTED, alpha=0.45, width=0.85, label="solvable in one loop", zorder=2)
    ax.set_xlim(0.5, 200.5)
    ax.set_ylim(0, 3.6)
    ax.set_xlabel("campaign level", color=MUTED, fontsize=9)
    ax.set_ylabel("target loops", color=MUTED, fontsize=9)
    legend = ax.legend(frameon=False, loc="upper left", fontsize=9)
    for text in legend.get_texts():
        text.set_color(MUTED)

    longest, run, start, run_start = 0, 0, 0, 0
    for lv in levels:
        if lv["echo_required"]:
            run = 0
        else:
            if run == 0:
                run_start = lv["campaign_index"]
            run += 1
            if run > longest:
                longest, start = run, run_start
    ax.text(0.995, 0.94,
            "longest Echo-free run: %d levels (from %d)" % (longest, start),
            transform=ax.transAxes, ha="right", color=CORAL if longest > 8 else MUTED,
            fontsize=9.5)
    fig.tight_layout()
    fig.savefig(os.path.join(OUT, "ECHO_RELEVANCE_CURVE.png"), dpi=110, facecolor=PAPER)
    plt.close(fig)


def mechanic_progression_matrix(levels):
    mechanics = {}
    for lv in levels:
        for m in lv["primary_mechanics"]:
            mechanics.setdefault(m, []).append(lv["campaign_index"])
    order = sorted(mechanics, key=lambda m: mechanics[m][0])

    fig, ax = plt.subplots(figsize=(15, 0.42 * len(order) + 2.4), facecolor=PAPER)
    _frame(ax, "Mechanic progression matrix",
           "Every appearance of every mechanic. A mechanic that appears once and "
           "never returns is a stop condition (§15, §59); the goal is "
           "INTRO -> REQUIRE -> COMBINE -> MASTERY.")
    for row, m in enumerate(order):
        appearances = mechanics[m]
        ax.plot([appearances[0], appearances[-1]], [row, row],
                color=MUTED, alpha=0.3, linewidth=1, zorder=1)
        ax.scatter(appearances, [row] * len(appearances), s=13,
                   color=BRONZE, zorder=3)
        ax.scatter([appearances[0]], [row], s=42, color=MINT, zorder=4)
        ax.text(-3, row, "%s  (%d)" % (m, len(appearances)), ha="right", va="center",
                color=INK, fontsize=8.5)
    for c in range(1, 10):
        ax.axvline(c * 20 + 0.5, color=MUTED, alpha=0.18, linewidth=0.8, zorder=0)
    ax.set_xlim(-58, 202)
    ax.set_ylim(-1, len(order))
    ax.set_yticks([])
    ax.set_xlabel("campaign level  (green = first appearance)", color=MUTED, fontsize=9)
    ax.spines["left"].set_visible(False)
    fig.tight_layout()
    fig.savefig(os.path.join(OUT, "MECHANIC_PROGRESSION_MATRIX.png"),
                dpi=110, facecolor=PAPER)
    plt.close(fig)
    return order, mechanics


def main():
    os.makedirs(OUT, exist_ok=True)
    levels = load()
    difficulty_curve(levels)
    echo_relevance_curve(levels)
    order, mechanics = mechanic_progression_matrix(levels)

    print("wrote 3 plots to dev_tools/captures/campaign_200/")
    print("levels: %d   mechanics tracked: %d" % (len(levels), len(order)))
    once = [m for m in order if len(mechanics[m]) < 5]
    print("mechanics appearing fewer than 5 times: %s" % (once or "none"))
    echo_levels = sum(1 for lv in levels if lv["echo_required"])
    print("levels requiring a committed Echo: %d/%d" % (echo_levels, len(levels)))


if __name__ == "__main__":
    main()
