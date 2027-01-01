from invoice import total


def test_discount_threshold() -> None:
    assert total([9_999]) == 9_999
    assert total([6_000, 4_000]) == 9_500
    assert total([10_001]) == 9_501
