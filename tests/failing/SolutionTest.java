import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class SolutionTest {

    private final Solution solution = new Solution();

    @Test
    void addsPositiveNumbers() {
        assertEquals(5, solution.add(2, 3));
    }
}
