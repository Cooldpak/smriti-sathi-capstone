"""Transparent prototype rules for engagement personalization, not diagnosis."""
from typing import Optional
def performance_score(accuracy: float, response_time: float, error_rate: float) -> float:
    values = (accuracy, response_time, error_rate)
    if any(not isinstance(v, (int, float)) or not 0 <= v <= 1 for v in values):
        raise ValueError("accuracy, response time, and error rate must be in [0, 1]")
    return .5 * accuracy + .3 * (1 - response_time) + .2 * (1 - error_rate)

def next_level(score: float, previous_score: Optional[float], level: int) -> int:
    if not 1 <= level <= 10 or not 0 <= score <= 1:
        raise ValueError("level must be 1..10 and score must be in [0, 1]")
    if score >= .8 and previous_score is not None and previous_score >= .8:
        return min(10, level + 1)
    if score < .5:
        return max(1, level - 1)
    return level
