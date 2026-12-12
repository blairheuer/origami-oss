/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#import <string>

#import <XCTest/XCTest.h>

#import <diamond/utils/string.h>

using namespace diamond::string;

@interface StringUtilsTests : XCTestCase

@end

@implementation StringUtilsTests

- (void)test_startsWith {
  const std::string str1 = "Saturday night plans";
  XCTAssertTrue(starts_with(str1, "Sat"));
  XCTAssertFalse(starts_with(str1, "Sat", 3));
}

- (void)test_endsWith {
  const std::string str1 = "Cats are the best";
  XCTAssertTrue(ends_with(str1, "best"));
  const std::string str2 = "Is this a question";
  XCTAssertFalse(ends_with(str2, "?"));
}

- (void)test_splitTextByToken {
  std::vector<std::string> ex1 = {"a", "b", "c"};
  XCTAssertEqual(
      split_with_token("a-b-c", "-"),
      ex1,
      @"split_with_token(a-b-c, -) must be {a,b,c}");

  std::vector<std::string> ex2 = {"a", "", "c"};
  XCTAssertEqual(
      split_with_token("a--c", "-"),
      ex2,
      @"split_with_token(a--c, -) must be {a,,c}");

  std::vector<std::string> ex3 = {"", "b", ""};
  XCTAssertEqual(
      split_with_token("-b-", "-"),
      ex3,
      @"split_with_token(-b-, -) must be {,b,}");

  std::vector<std::string> ex4 = {"", "", "c", "", ""};
  XCTAssertEqual(
      split_with_token("--c--", "-"),
      ex4,
      @"split_with_token(--c--, -) must be {,,c,,}");

  std::vector<std::string> ex5 = {"a"};
  XCTAssertEqual(
      split_with_token("a", "-"), ex5, @"split_with_token(a, -) must be {a}");

  std::vector<std::string> ex6 = {""};
  XCTAssertEqual(
      split_with_token("", "-"), ex6, @"split_with_token(, -) must be {}");
}

// Previous implementation of split_with_token was using regexp and it was
// giving wrong values when using commong tokens like '.' or '?'
- (void)test_splitTextByRegexToken {
  std::vector<std::string> ex1 = {"3", "1415926"};
  XCTAssertEqual(
      split_with_token("3.1415926", "."),
      ex1,
      @"split_with_token(3.1415926, .) must be {3, 14926}");

  std::vector<std::string> ex2 = {"a", "b", "c"};
  XCTAssertEqual(
      split_with_token("a?b?c", "?"),
      ex2,
      @"split_with_token(a?b?c, ?) must be {a,b,c}");
}

- (void)test_rtrim {
  {
    // Empty string
    const std::string input;
    const std::string expected;
    std::string output = rtrim(input);
    XCTAssertEqual(
        output,
        expected,
        "Output (%s) doesn't match the expected (%s)",
        output.c_str(),
        expected.c_str());
  }

  {
    // Nothing to trim
    const std::string input =
        "  \tThe quick brown fox jumps over the lazy dog.";
    const std::string expected =
        "  \tThe quick brown fox jumps over the lazy dog.";
    std::string output = rtrim(input);
    XCTAssertEqual(
        output,
        expected,
        "Output (%s) doesn't match the expected (%s)",
        output.c_str(),
        expected.c_str());
  }

  {
    // Something to trim
    const std::string input =
        "  \tThe quick brown fox jumps over the lazy dog. \n  ";
    const std::string expected =
        "  \tThe quick brown fox jumps over the lazy dog.";
    std::string output = rtrim(input);
    XCTAssertEqual(
        output,
        expected,
        "Output (%s) doesn't match the expected (%s)",
        output.c_str(),
        expected.c_str());
  }
}

- (void)test_ltrim {
  {
    // Empty string
    const std::string input;
    const std::string expected;
    std::string output = ltrim(input);
    XCTAssertEqual(
        output,
        expected,
        "Output (%s) doesn't match the expected (%s)",
        output.c_str(),
        expected.c_str());
  }

  {
    // Nothing to trim
    const std::string input =
        "The quick brown fox jumps over the lazy dog. \n  ";
    const std::string expected =
        "The quick brown fox jumps over the lazy dog. \n  ";
    std::string output = ltrim(input);
    XCTAssertEqual(
        output,
        expected,
        "Output (%s) doesn't match the expected (%s)",
        output.c_str(),
        expected.c_str());
  }

  {
    // Something to trim
    const std::string input =
        "  \tThe quick brown fox jumps over the lazy dog. \n  ";
    const std::string expected =
        "The quick brown fox jumps over the lazy dog. \n  ";
    std::string output = ltrim(input);
    XCTAssertEqual(
        output,
        expected,
        "Output (%s) doesn't match the expected (%s)",
        output.c_str(),
        expected.c_str());
  }
}

- (void)test_trim {
  {
    // Empty string
    const std::string input;
    const std::string expected;
    std::string output = trim(input);
    XCTAssertEqual(
        output,
        expected,
        "Output (%s) doesn't match the expected (%s)",
        output.c_str(),
        expected.c_str());
  }

  {
    // Nothing to trim
    const std::string input = "The quick brown fox jumps over the lazy dog.";
    const std::string expected = "The quick brown fox jumps over the lazy dog.";
    std::string output = trim(input);
    XCTAssertEqual(
        output,
        expected,
        "Output (%s) doesn't match the expected (%s)",
        output.c_str(),
        expected.c_str());
  }

  {
    // Something to left trim
    const std::string input =
        "  \tThe quick brown fox jumps over the lazy dog.";
    const std::string expected = "The quick brown fox jumps over the lazy dog.";
    std::string output = trim(input);
    XCTAssertEqual(
        output,
        expected,
        "Output (%s) doesn't match the expected (%s)",
        output.c_str(),
        expected.c_str());
  }

  {
    // Something to right trim
    const std::string input =
        "The quick brown fox jumps over the lazy dog. \n  ";
    const std::string expected = "The quick brown fox jumps over the lazy dog.";
    std::string output = trim(input);
    XCTAssertEqual(
        output,
        expected,
        "Output (%s) doesn't match the expected (%s)",
        output.c_str(),
        expected.c_str());
  }

  {
    // Something to left and right trim
    const std::string input =
        "  \tThe quick brown fox jumps over the lazy dog. \n  ";
    const std::string expected = "The quick brown fox jumps over the lazy dog.";
    std::string output = trim(input);
    XCTAssertEqual(
        output,
        expected,
        "Output (%s) doesn't match the expected (%s)",
        output.c_str(),
        expected.c_str());
  }
}

- (void)test_double_escape {
  const std::string escaped =
      double_escape("\"this\" is a test\nthis is the second\tline");
  const std::string expected = R"("this" is a test\nthis is the second\tline)";
  XCTAssertEqual(escaped, expected);
}

- (void)test_escape_double_quotes {
  const std::string escaped = escape_double_quotes(R"("this" is a test)");
  const std::string expected = R"(\"this\" is a test)";
  XCTAssertEqual(escaped, expected);
}

- (void)test_file_extension {
  XCTAssertTrue(file_extension("image.png") == "png");
  XCTAssertTrue(file_extension("image.JPEG") == "JPEG");
  XCTAssertTrue(
      file_extension("very long name with@#$@ chars.origami") == "origami");

  XCTAssertTrue(file_extension("fileName").empty());
  XCTAssertTrue(file_extension("fileName.").empty());
  XCTAssertTrue(file_extension("").empty());

  XCTAssertTrue(file_extension("file.with...dots.txt") == "txt");
}

- (void)test_removeWhiteSpaces {
  const std::string input1 = R"( The quick brown fox jumps over the lazy dog.
This is another line  and this is separated by a tab.
)";
  const std::string input2 =
      " The quick brown fox jumps over the lazy dog.\nThis is another line\tand this is separated by a tab.";
  const std::string expected =
      "Thequickbrownfoxjumpsoverthelazydog.Thisisanotherlineandthisisseparatedbyatab.";
  {
    std::string output = remove_whitespaces(input1);
    XCTAssertEqual(
        output,
        expected,
        "Output (%s) doesn't match the expected (%s)",
        output.c_str(),
        expected.c_str());
  }
  {
    std::string output = remove_whitespaces(input2);
    XCTAssertEqual(
        output,
        expected,
        "Output (%s) doesn't match the expected (%s)",
        output.c_str(),
        expected.c_str());
  }
}

- (void)test_removeWhiteSpacesEmpty {
  const std::string input;
  std::string output = remove_whitespaces(input);
  XCTAssertEqual(
      output,
      input,
      "Output (%s) doesn't match the expected (%s)",
      output.c_str(),
      input.c_str());
}

- (void)test_removeWhiteSpacesWithoutWhitespaces {
  const std::string input = "Hello";
  std::string output = remove_whitespaces(input);
  XCTAssertEqual(
      output,
      input,
      "Output (%s) doesn't match the expected (%s)",
      output.c_str(),
      input.c_str());
}

- (void)test_replace {
  const std::string input = "The quick brown fox jumps over the lazy dog.";
  const std::string expected = "The quick br0wn f0x jumps 0ver the lazy d0g.";
  std::string output = replace(input, 'o', '0');
  XCTAssertEqual(
      output,
      expected,
      "Output (%s) doesn't match the expected (%s)",
      output.c_str(),
      expected.c_str());
}

- (void)test_replaceEmpty {
  const std::string input;
  std::string output = replace(input, 'a', 'b');
  XCTAssertEqual(
      output,
      input,
      "Output (%s) doesn't match the expected (%s)",
      output.c_str(),
      input.c_str());
}

- (void)test_replaceNotMatching {
  const std::string input = "Hello";
  std::string output = replace(input, 'x', 'y');
  XCTAssertEqual(
      output,
      input,
      "Output (%s) doesn't match the expected (%s)",
      output.c_str(),
      input.c_str());
}

- (void)test_contains {
  const std::string str1 = "The quick brown fox jumps over the lazy dog";

  // Test basic contains functionality
  XCTAssertTrue(contains(str1, "quick"));
  XCTAssertTrue(contains(str1, "fox"));
  XCTAssertTrue(contains(str1, "lazy dog"));
  XCTAssertTrue(contains(str1, "The"));

  // Test case sensitivity
  XCTAssertFalse(contains(str1, "QUICK"));
  XCTAssertFalse(contains(str1, "Fox"));

  // Test non-existent substrings
  XCTAssertFalse(contains(str1, "cat"));
  XCTAssertFalse(contains(str1, "elephant"));

  // Test empty search string
  XCTAssertFalse(contains(str1, ""));

  // Test empty main string
  const std::string empty_str;
  XCTAssertFalse(contains(empty_str, "test"));
  XCTAssertFalse(contains(empty_str, ""));

  // Test single character
  XCTAssertTrue(contains(str1, "T"));
  XCTAssertFalse(contains(str1, "X"));
}

- (void)test_contains_case_insensitive {
  const std::string str1 = "The Quick Brown Fox Jumps Over The Lazy Dog";

  // Test basic case-insensitive functionality
  XCTAssertTrue(contains_case_insensitive(str1, "quick"));
  XCTAssertTrue(contains_case_insensitive(str1, "QUICK"));
  XCTAssertTrue(contains_case_insensitive(str1, "QuIcK"));
  XCTAssertTrue(contains_case_insensitive(str1, "fox"));
  XCTAssertTrue(contains_case_insensitive(str1, "FOX"));
  XCTAssertTrue(contains_case_insensitive(str1, "lazy dog"));
  XCTAssertTrue(contains_case_insensitive(str1, "LAZY DOG"));
  XCTAssertTrue(contains_case_insensitive(str1, "the"));
  XCTAssertTrue(contains_case_insensitive(str1, "THE"));

  // Test non-existent substrings
  XCTAssertFalse(contains_case_insensitive(str1, "cat"));
  XCTAssertFalse(contains_case_insensitive(str1, "CAT"));
  XCTAssertFalse(contains_case_insensitive(str1, "elephant"));

  // Test empty search string
  XCTAssertFalse(contains_case_insensitive(str1, ""));

  // Test empty main string
  const std::string empty_str;
  XCTAssertFalse(contains_case_insensitive(empty_str, "test"));
  XCTAssertFalse(contains_case_insensitive(empty_str, ""));

  // Test single character
  XCTAssertTrue(contains_case_insensitive(str1, "t"));
  XCTAssertTrue(contains_case_insensitive(str1, "T"));
  XCTAssertFalse(contains_case_insensitive(str1, "1"));
  XCTAssertFalse(contains_case_insensitive(str1, "2"));

  // Test mixed case scenarios
  const std::string mixed_str = "HeLLo WoRLd";
  XCTAssertTrue(contains_case_insensitive(mixed_str, "hello"));
  XCTAssertTrue(contains_case_insensitive(mixed_str, "WORLD"));
  XCTAssertTrue(contains_case_insensitive(mixed_str, "LLo Wo"));
}

@end
