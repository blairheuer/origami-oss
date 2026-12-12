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

#import <vector>

namespace diamond::types {
inline NSString *stringFromDependencyVector(const std::vector<uint8_t> &vector)
{
  NSString *str = @"{";
  for (uint8_t v : vector) {
    str = [str stringByAppendingFormat:@"%d,", v];
  }
  if (str.length > 1) {
    str = [str substringToIndex:[str length] - 1];
  }
  str = [str stringByAppendingString:@"}"];
  return str;
}
} // namespace diamond::types
