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

NS_ASSUME_NONNULL_BEGIN

/**
 * Represents the JSON data types supported by the Visual JSON Editor.
 */
typedef NS_ENUM(NSInteger, DEJNodeType) {
  /// JSON Object: { "key": value, ... }
  DEJNodeTypeObject = 0,
  /// JSON Array: [ value, value, ... ]
  DEJNodeTypeArray,
  /// JSON String: "text"
  DEJNodeTypeString,
  /// JSON Number: 42, 3.14, -1
  DEJNodeTypeNumber,
  /// JSON Boolean: true or false
  DEJNodeTypeBoolean,
  /// JSON Null: null
  DEJNodeTypeNull,
  /// Opaque non-JSON value (e.g., resource references). Not directly editable.
  DEJNodeTypeOpaque,
};

/**
 * Returns a human-readable string for the given node type.
 */
NS_INLINE NSString *DEJNodeTypeDisplayString(DEJNodeType type)
{
  switch (type) {
    case DEJNodeTypeObject:
      return @"Object";
    case DEJNodeTypeArray:
      return @"Array";
    case DEJNodeTypeString:
      return @"String";
    case DEJNodeTypeNumber:
      return @"Number";
    case DEJNodeTypeBoolean:
      return @"Boolean";
    case DEJNodeTypeNull:
      return @"Null";
    case DEJNodeTypeOpaque:
      return @"Resource";
    default:
      return @"Unknown";
  }
}

/**
 * Returns YES if the node type is a container (Object or Array).
 */
NS_INLINE BOOL DEJNodeTypeIsContainer(DEJNodeType type)
{
  return type == DEJNodeTypeObject || type == DEJNodeTypeArray;
}

NS_ASSUME_NONNULL_END
