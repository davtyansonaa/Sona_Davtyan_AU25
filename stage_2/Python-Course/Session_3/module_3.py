import time
from typing import List

Matrix = List[List[int]]


def task_1(exp: int):
    """Power factory using closure"""

    def power(base: int) -> int:
        return base ** exp

    return power


def task_2(*args, **kwargs):
    """Print all positional and keyword arguments"""
    for arg in args:
        print(arg)
    for value in kwargs.values():
        print(value)


def helper(func):
    """Decorator that adds greeting messages"""

    def wrapper(*args, **kwargs):
        print("Hi, friend! What's your name?")
        result = func(*args, **kwargs)
        print("See you soon!")
        return result

    return wrapper


@helper
def task_3(name: str):
    print(f"Hello! My name is {name}.")


def timer(func):
    """Decorator to measure function runtime"""

    def wrapper(*args, **kwargs):
        start = time.time()
        result = func(*args, **kwargs)
        end = time.time()
        run_time = end - start
        print(f"Finished {func.__name__} in {run_time:.4f} secs")
        return result

    return wrapper


@timer
def task_4():
    return len([1 for _ in range(0, 10 ** 8)])


def task_5(matrix: Matrix) -> Matrix:
    """Transpose a 2D matrix"""
    if not matrix:
        return []

    rows = len(matrix)
    cols = len(matrix[0])

    # Create transposed matrix with swapped dimensions
    transposed = [[matrix[r][c] for r in range(rows)] for c in range(cols)]

    return transposed


def task_6(queue: str) -> bool:
    """Check if parentheses string is valid"""
    count = 0

    for char in queue:
        if char == '(':
            count += 1
        elif char == ')':
            count -= 1

        # If count goes negative, we have a closing before opening
        if count < 0:
            return False

    # Valid only if all opened parentheses are closed
    return count == 0
