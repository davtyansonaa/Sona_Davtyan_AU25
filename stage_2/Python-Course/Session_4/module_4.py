
PASSING_GRADE = 8


class Trainee:
    def __init__(self, name, surname):
        """Initialize a Trainee with name, surname, and default attributes."""
        self.name = name
        self.surname = surname
        self.visited_lectures = 0
        self.done_home_tasks = 0
        self.missed_lectures = 0
        self.missed_home_tasks = 0
        self.mark = 0

    def visit_lecture(self):
        """Add 1 point for visiting a lecture."""
        self.visited_lectures += 1
        self._add_points(1)

    def do_homework(self):
        """Add 2 points for completing homework."""
        self.done_home_tasks += 2
        self._add_points(2)

    def miss_lecture(self):
        """Subtract 1 point for missing a lecture."""
        self.missed_lectures -= 1
        self._subtract_points(1)

    def miss_homework(self):
        """Subtract 2 points for missing homework."""
        self.missed_home_tasks -= 2
        self._subtract_points(2)

    def _add_points(self, points: int):
        """Add points to mark, ensuring it doesn't exceed 10."""
        self.mark = min(self.mark + points, 10)

    def _subtract_points(self, points: int):
        """Subtract points from mark, ensuring it doesn't go below 0."""
        self.mark = max(self.mark - points, 0)

    def is_passed(self):
        """Check if the trainee has passed and print appropriate message."""
        if self.mark >= PASSING_GRADE:
            print("Good job!")
        else:
            missing_points = PASSING_GRADE - self.mark
            print(f"You need to get {missing_points} more points. Try to do your best!")

    def __str__(self):
        """Return a formatted string representation of the trainee's status."""
        status = (
            f"Trainee {self.name.title()} {self.surname.title()}:\n"
            f"done homework {self.done_home_tasks} points;\n"
            f"missed homework {self.missed_home_tasks} points;\n"
            f"visited lectures {self.visited_lectures} points;\n"
            f"missed lectures {self.missed_lectures} points;\n"
            f"current mark {self.mark};\n"
        )
        return status
