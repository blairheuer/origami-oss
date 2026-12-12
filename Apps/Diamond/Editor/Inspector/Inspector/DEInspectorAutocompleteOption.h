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

#import <Foundation/Foundation.h>

/**
 Struct to represent dropdown items shown in DEInspectorAutocompletePopupView
 */
struct DEInspectorAutocompleteOption {
  NSString *identifier;
  NSString *title;
  NSString *subtitle;
  NSString *iconName;
  BOOL autoSelectRequiresExactMatch;

  inline bool operator==(const DEInspectorAutocompleteOption &rhs) const
  {
    return [identifier isEqualToString:rhs.identifier] && [title isEqualToString:rhs.title] &&
      [subtitle isEqualToString:rhs.subtitle] && [iconName isEqualToString:rhs.iconName] &&
      (autoSelectRequiresExactMatch == rhs.autoSelectRequiresExactMatch);
  }
};
