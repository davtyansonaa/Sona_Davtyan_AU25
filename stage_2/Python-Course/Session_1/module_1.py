from typing import List


def task_1(array: List[int], target: int) -> List[int]:
    """
    Find two numbers in the array that add up to the target.
    No nested loops allowed.
    """
    seen = set()
    for num in array:
        complement = target - num
        if complement in seen:
            return [complement, num]
        seen.add(num)
    return []


def task_2(number: int) -> int:
    """
    Reverse the digits of an integer.
    String operations are strictly forbidden.
    """
    sign = -1 if number < 0 else 1
    number = abs(number)
    reversed_num = 0

    while number > 0:
        remainder = number % 10
        reversed_num = (reversed_num * 10) + remainder
        number //= 10

    return sign * reversed_num


def task_3(array: List[int]) -> int:
    """
    Find the first duplicate element from left to right.
    No additional containers (lists, dicts, sets, etc.) or .index allowed.
    Uses Floyd's Cycle-Finding algorithm or index-marking.
    """
    # Using index marking since elements are between 1 and n inclusively
    for num in array:
        abs_num = abs(num)
        if array[abs_num - 1] < 0:
            return abs_num
        array[abs_num - 1] = -array[abs_num - 1]

    return -1


def task_4(string: str) -> int:
    """
    Convert a Roman numeral string to an integer.
    """
    roman_map = {"I": 1, "V": 5, "X": 10, "L": 50, "C": 100, "D": 500, "M": 1000}

    total = 0
    prev_value = 0

    for char in reversed(string):
        current_value = roman_map[char]
        if current_value < prev_value:
            total -= current_value
        else:
            total += current_value
        prev_value = current_value

    return total


def task_5(array: List[int]) -> int:
    """
    Find the smallest number in the array.
    The min() function is forbidden.
    """
    if not array:
        return 0

    smallest = array[0]
    for num in array:
        if num < smallest:
            smallest = num

    return smallest