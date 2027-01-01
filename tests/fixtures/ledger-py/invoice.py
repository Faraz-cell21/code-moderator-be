from pricing import discount


def total(items: list[int]) -> int:
    subtotal = sum(items)
    return subtotal - discount(subtotal)
