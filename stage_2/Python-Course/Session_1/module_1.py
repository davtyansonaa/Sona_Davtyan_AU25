from typing import List


def task_1(array: List[int], target: int) -> List[int]:
    """
    Find two numbers that sum to target using a hash map approach.
    No nested loops allowed.
    """
    seen = {}
    for num in array:
        complement = target - num
        if complement in seen:
            return [complement, num]
        seen[num] = True
    return []


def task_2(number: int) -> int:
    """
    Reverse the digits of a number without using string operations.
    """
    reversed_num = 0
    abs_num = abs(number)

    while abs_num > 0:
        digit = abs_num % 10
        reversed_num = reversed_num * 10 + digit
        abs_num //= 10

    return reversed_num if number >= 0 else -reversed_num


def task_3(array: List[int]) -> int:
    """
    Find the first duplicate number (reading left to right).
    No additional containers allowed, no .index() method.
    """
    if not array:
        return -1

    # Use the array itself as a marker by negating values at indices
    for num in array:
        index = abs(num) - 1  # Convert to 0-based index
        if array[index] < 0:
            # Already visited, found duplicate
            result = abs(num)
            # Restore the array
            for i in range(len(array)):
                array[i] = abs(array[i])
            return result
        # Mark as visited by negating
        array[index] = -array[index]

    # Restore the array
    for i in range(len(array)):
        array[i] = abs(array[i])

    return -1


def task_4(string: str) -> int:
    """
    Convert Roman numerals to integer.
    """
    roman_values = {
        'I': 1, 'V': 5, 'X': 10, 'L': 50,
        'C': 100, 'D': 500, 'M': 1000
    }

    total = 0
    prev_value = 0

    # Read from right to left
    for char in reversed(string):
        value = roman_values[char]
        if value < prev_value:
            # Subtraction case (like IV = 4)
            total -= value
        else:
            total += value
        prev_value = value

    return total


def task_5(array: List[int]) -> int:
    """
    Find the smallest number without using min().
    """
    if not array:
        return None

    smallest = array[0]
    for num in array[1:]:
        if num < smallest:
            smallest = num

    return smallest
