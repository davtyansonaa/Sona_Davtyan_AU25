import os
import re
from collections import Counter
from pathlib import Path
from random import choice, seed
from typing import List, Union

import requests
from requests.exceptions import RequestException

S5_PATH = Path(os.path.realpath(__file__)).parent

PATH_TO_NAMES = S5_PATH / "names.txt"
PATH_TO_SURNAMES = S5_PATH / "last_names.txt"
PATH_TO_OUTPUT = S5_PATH / "sorted_names_and_surnames.txt"
PATH_TO_TEXT = S5_PATH / "random_text.txt"
PATH_TO_STOP_WORDS = S5_PATH / "stop_words.txt"

def task_1():
    seed(1)

    with open(PATH_TO_NAMES, 'r') as f:
        names = sorted(
            name.strip().lower() for name in f.readlines() if name.strip()
        )

    with open(PATH_TO_SURNAMES, 'r') as f:
        surnames = [surname.strip() for surname in f.readlines() if surname.strip()]

    with open(PATH_TO_OUTPUT, 'w') as f:
        for name in names:
            random_surname = choice(surnames)
            f.write(f"{name} {random_surname}\n")


def task_2(top_k: int):
    with open(PATH_TO_STOP_WORDS, 'r') as f:
        stop_words = set(word.strip().lower() for word in f.readlines())

    with open(PATH_TO_TEXT, 'r') as f:
        text = f.read()

    words = []
    for word in re.findall(r'[a-zA-Z]+', text):
        clean_word = word.lower()
        if clean_word and clean_word not in stop_words:
            words.append(clean_word)

    word_counts = Counter(words)
    return word_counts.most_common(top_k)


def task_3(url: str):
    headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'}

    try:
        response = requests.get(url, headers=headers, timeout=10)
    except RequestException:
        raise RequestException()

    if response.status_code != 200:
        raise RequestException()

    return response


def task_4(data: List[Union[int, str, float]]):
    total = 0
    for item in data:
        try:
            total += item
        except TypeError:
            total += float(item)

    if isinstance(total, float) and total.is_integer():
        return int(total)

    return total


def task_5():
    try:
        first, second = input().split()
        first = float(first)
        second = float(second)

        result = first / second

        if result.is_integer():
            print(int(result))
        else:
            print(round(result, 3))

    except ZeroDivisionError:
        print("Can't divide by zero")
    except ValueError:
        print("Entered value is wrong")