# Mojo 1.3.0 — enum, union, guard, multiple except, lambda inference

enum Level(Writable):
    case low
    case high

def describe(level: Level) -> String:
    match level:
        case .low:
            return "low"
        case .high:
            return "high"
        case _:
            return "unknown"

union Shape(Copyable):
    case empty()
    case rect(Int, Int)

def area(shape: Shape) -> Int:
    match shape:
        case .rect(w, h):
            return w * h
        case .empty():
            return 0

def guard_demo(value: Int) -> Int:
    guard value > 0 else:
        return 0
    return value

def comptime_guard_demo[x: Bool]() -> Int:
    comptime guard x else:
        return 0
    return 1

def multi_except():
    try:
        read_input()
        parse_input()
    except IOError as error:
        recover_io(error)
    except ParseError as error:
        report_parse_error(error)
    except as error:
        report_other_error(error)

def guard_case(opt: Optional[Int]) -> Int:
    guard case .some(x) = opt else:
        return 0
    return x

def abi_example() abi(.c):
    pass

def lambda_demo():
    var items = [3, 1, 4, 2, 5]
    sort(items, lambda (a, b): a > b)
    var double = lambda (x: Int): x * 2
    var add = lambda x, y: x + y
