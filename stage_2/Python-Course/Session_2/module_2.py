from collections import defaultdict as dd
from itertools import product
from typing import Any, Dict, List, Tuple


def task_1(data_1: Dict[str, int], data_2: Dict[str, int]) -> Dict[str, int]:
    """Combine two dictionaries adding values for common keys."""
    result = data_1.copy()
    for key, value in data_2.items():
        result[key] = result.get(key, 0) + value
    return result


def task_2() -> Dict[int, int]:
    """Return a dictionary with keys 1-15 and their squares as values."""
    return {idx: idx**2 for idx in range(1, 16)}


def task_3(data: Dict[Any, List[str]]) -> List[str]:
    """Create and return all combinations of letters from different keys."""
    if not data:
        return []
    # product(*lists) generates combinations from each list in order
    return ["".join(comb) for comb in product(*data.values())]


def task_4(data: Dict[str, int]) -> List[str]:
    """Find the keys corresponding to the highest 3 values."""
    # Sort keys by their associated values in descending order and slice top 3
    return sorted(data, key=data.get, reverse=True)[:3]


def task_5(data: List[Tuple[Any, Any]]) -> Dict[str, List[int]]:
    """Group a sequence of key-value pairs into a dictionary of lists."""
    result = dd(list)
    for key, value in data:
        result[key].append(value)
    return dict(result)


def task_6(data: List[Any]) -> List[Any]:
    """Delete repeated elements from a list while maintaining order or matching set evaluations."""
    # Using a loop/dict pattern preserves insertion order while removing duplicates
    result = []
    for item in data:
        if item not in result:
            result.append(item)
    return result


def task_7(words: List[str]) -> str:
    """Find the longest common prefix string amongst an array of strings."""
    if not words or "" in words:
        return ""

    # Sort the words lexically; the common prefix must belong to the first and last
    words_sorted = sorted(words)
    first, last = words_sorted[0], words_sorted[-1]

    i = 0
    while i < min(len(first), len(last)) and first[i] == last[i]:
        i += 1

    return first[:i]


def task_8(haystack: str, needle: str) -> int:
    """Return the index of the first occurrence of needle in haystack, or -1."""
    return haystack.find(needle)