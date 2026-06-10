import time
from typing import List

Matrix = List[List[int]]


def task_1(exp: int):
    def power(base):
        return base ** exp

    return power


def task_2(*args, **kwargs):
    for val in args:
        print(val)
    for val in kwargs.values():
        print(val)


def helper(func):
    def wrapper(*args, **kwargs):
        print("Hi, friend! What's your name?")
        func(*args, **kwargs)
        print("See you soon!")

    return wrapper


@helper
def task_3(name: str):
    print(f"Hello! My name is {name}.")


def timer(func):
    def wrapper(*args, **kwargs):
        start = time.time()
        result = func(*args, **kwargs)
        run_time = time.time() - start
        print(f"Finished {func.__name__} in {run_time:.4f} secs")
        return result

    return wrapper


@timer
def task_4():
    return len([1 for _ in range(0, 10 ** 8)])


def task_5(matrix: Matrix) -> Matrix:
    return [[matrix[r][c] for r in range(len(matrix))] for c in range(len(matrix[0]))]


def task_6(queue: str) -> bool:
    depth = 0
    for ch in queue:
        if ch == '(':
            depth += 1
        elif ch == ')':
            depth -= 1
        if depth < 0:
            return False
    return depth == 0
