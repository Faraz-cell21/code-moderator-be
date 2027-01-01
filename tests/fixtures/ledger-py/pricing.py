DISCOUNT_THRESHOLD = 10_000


def discount(cents: int) -> int:
    if cents > DISCOUNT_THRESHOLD:
        return cents * 5 // 100
    return 0
