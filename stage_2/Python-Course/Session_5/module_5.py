#from collections import Counter
import os
from pathlib import Path
from random import choice
from random import seed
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
    """
    Read names and surnames, sort names, assign random surnames,
    and write to output file.
    """
    seed(1)

    # Read names and make them lowercase and sorted
    with open(PATH_TO_NAMES, 'r') as f:
        names = sorted([name.strip().lower() for name in f.readlines()])

    # Read surnames
    with open(PATH_TO_SURNAMES, 'r') as f:
        surnames = [surname.strip() for surname in f.readlines()]

    # Write sorted names with random surnames to output file
    with open(PATH_TO_OUTPUT, 'w') as f:
        for name in names:
            random_surname = choice(surnames)
            f.write(f"{name} {random_surname}\n")


def task_2(top_k: int):
    """
    Read text, remove stop words, and return top K most frequent words.

    Args:
        top_k: Number of top words to return

    Returns:
        List of tuples (word, frequency) for top K words
    """
    # Read stop words
    with open(PATH_TO_STOP_WORDS, 'r') as f:
        stop_words = set(word.strip().lower() for word in f.readlines())

    # Read text
    with open(PATH_TO_TEXT, 'r') as f:
        text = f.read()

    # Extract words: only alphabetic tokens in lowercase
    words = []
    for word in text.split():
        # Remove non-alphabetic characters and convert to lowercase
        clean_word = ''.join(char.lower() for char in word if char.isalpha())
        # Add word if it's not empty and not a stop word
        if clean_word and clean_word not in stop_words:
            words.append(clean_word)

    # Count word frequencies
    word_counts = Counter(words)

    # Return top K most common words
    return word_counts.most_common(top_k)


def task_3(url: str):
    """
    Make a GET request and raise exception if status is not 200.
    """
    response = requests.get(url)
    response.raise_for_status()
    return response


def task_4(data: List[Union[int, str, float]]):
    """
    Sum all elements in data, converting strings to float if needed.

    """
    total = 0
    for item in data:
        try:
            total += item
        except TypeError:
            # Convert string to float and add
            total += float(item)

    return total


def task_5():
    """
    Read two values from input, try to divide first by second,
    and handle exceptions appropriately.
    """
    try:
        first, second = input().split()
        first = float(first)
        second = float(second)

        result = first / second
        print(result)

    except ZeroDivisionError:
        print("Can't divide by zero")
    except ValueError:
        print("Entered value is wrong")



