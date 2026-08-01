import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class SolutionTest {

    private final Solution solution = new Solution();

    @Test
    void returnsNumberAsString() {
        assertEquals("1", solution.fizzBuzz(1));
    }

    @Test
    void returnsFizzForMultipleOfThree() {
        assertEquals("Fizz", solution.fizzBuzz(3));
        assertEquals("Fizz", solution.fizzBuzz(9));
    }

    @Test
    void returnsBuzzForMultipleOfFive() {
        assertEquals("Buzz", solution.fizzBuzz(5));
        assertEquals("Buzz", solution.fizzBuzz(20));
    }

    @Test
    void returnsFizzBuzzForMultipleOfBoth() {
        assertEquals("FizzBuzz", solution.fizzBuzz(15));
        assertEquals("FizzBuzz", solution.fizzBuzz(30));
    }
}
