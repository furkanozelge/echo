extends RefCounted

## Sanity check that the test runner itself discovers and executes tests.

func test_true_is_true() -> bool:
	return true

func test_basic_arithmetic() -> bool:
	return 2 + 2 == 4
