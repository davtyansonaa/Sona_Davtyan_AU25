# from collections import defaultdict as dd
# from itertools import product
from typing import Any, Dict, List, Tuple


def task_1(data_1: Dict[str, int], data_2: Dict[str, int]):
    """
    Combine two dictionaries, adding values for common keys.
    """
    result = data_1.copy()
    for key, value in data_2.items():
        if key in result:
            result[key] += value
        else:
            result[key] = value
    return result


def task_2():
    """
    Return a dictionary where keys are numbers 1-15 and values are their squares.
    """
    return {i: i ** 2 for i in range(1, 16)}


def task_3(data: Dict[Any, List[str]]):
    """
    Create all combinations of letters from dictionary values.
    """
    if not data:
        return []

    lists = list(data.values())

    # Generate combinations recursively
    def generate_combinations(lists, current=""):
        if not lists:
            return [current]

        result = []
        for letter in lists[0]:
            result.extend(generate_combinations(lists[1:], current + letter))
        return result

    return generate_combinations(lists)


def task_4(data: Dict[str, int]):
    """
    Find the highest 3 values and return corresponding keys.
    """
    if not data:
        return []

    # Sort by value in descending order
    sorted_items = sorted(data.items(), key=lambda x: x[1], reverse=True)

    # Get top 3 keys
    return [key for key, value in sorted_items[:3]]


def task_5(data: List[Tuple[Any, Any]]) -> Dict[str, List[int]]:
    """
    Group a sequence of key-value pairs into a dictionary of lists.
    """
    result = {}
    for key, value in data:
        if key in result:
            result[key].append(value)
        else:
            result[key] = [value]
    return result


def task_6(data: List[Any]):
    """
    Delete repeated elements from list while preserving order.
    """
    seen = set()
    result = []
    for item in data:
        if item not in seen:
            seen.add(item)
            result.append(item)
    return result


def task_7(words: List[str]) -> str:
    """
    Find the longest common prefix string amongst an array of strings.
    """
    if not words:
        return ""

    # Start with the first word as prefix
    prefix = words[0]

    for word in words[1:]:
        # Shrink prefix until it matches the start of current word
        while not word.startswith(prefix):
            prefix = prefix[:-1]
            if not prefix:
                return ""

    return prefix


def task_8(haystack: str, needle: str) -> int:
    """
    Return the index of the first occurrence of needle in haystack.
    """
    if not needle:
        return 0

    # Manual search without using .find() or .index()
    needle_len = len(needle)
    haystack_len = len(haystack)

    for i in range(haystack_len - needle_len + 1):
        if haystack[i:i + needle_len] == needle:
            return i

    return -1
