import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class SolutionTest {

    private final Solution solution = new Solution();

    @Test
    void singleCharacterIsPalindrome() {
        assertTrue(solution.isPalindrome("a"));
    }

    @Test
    void simpleWordPalindrome() {
        assertTrue(solution.isPalindrome("racecar"));
        assertTrue(solution.isPalindrome("level"));
    }

    @Test
    void simpleWordNotPalindrome() {
        assertFalse(solution.isPalindrome("hello"));
        assertFalse(solution.isPalindrome("world"));
    }

    @Test
    void caseInsensitive() {
        assertTrue(solution.isPalindrome("Racecar"));
        assertTrue(solution.isPalindrome("RaceCar"));
    }

    @Test
    void ignoresNonAlphanumericCharacters() {
        assertTrue(solution.isPalindrome("A man, a plan, a canal: Panama"));
        assertTrue(solution.isPalindrome("Was it a car or a cat I saw?"));
    }

    @Test
    void emptyStringIsPalindrome() {
        assertTrue(solution.isPalindrome(""));
    }
}
