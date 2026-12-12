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

@class DEJNode;
@class DEJUndoManager;
@protocol DEJOpaqueValueProvider;

NS_ASSUME_NONNULL_BEGIN

/// Error domain for DEJDocument errors
extern NSErrorDomain const DEJDocumentErrorDomain;

/// Error codes for DEJDocument operations
typedef NS_ENUM(NSInteger, DEJDocumentErrorCode) {
  /// The file contains no data
  DEJDocumentErrorEmptyData = 1,
  /// The JSON data is malformed
  DEJDocumentErrorMalformedJSON = 2,
  /// Failed to serialize the document
  DEJDocumentErrorSerializationFailed = 3,
};

/**
 * Represents a JSON document for the Visual JSON Editor.
 *
 * This class serves as the top-level container for a JSON document,
 * providing parsing from data and serialization back to data.
 */
@interface DEJDocument : NSObject

#pragma mark - Properties

/// The root node of the document. Always non-nil (empty object by default).
@property (nonatomic, readonly, strong) DEJNode *rootNode;

/// The file URL of this document (nil if not loaded from file).
@property (nullable, nonatomic, strong) NSURL *fileURL;

/// Returns YES if the document has been modified since loading or last save.
@property (nonatomic, readonly) BOOL isModified;

/// The undo manager for this document.
@property (nonatomic, readonly, strong) DEJUndoManager *undoManager;

#pragma mark - Factory Methods

/**
 * Creates a new document by parsing JSON data.
 *
 * @param data The JSON data to parse.
 * @param error On output, contains an error if parsing fails.
 * @return A new document, or nil if parsing fails.
 */
+ (nullable instancetype)documentWithData:(NSData *)data error:(NSError **)error;

/**
 * Creates a new document from a file URL.
 *
 * @param fileURL The URL of the JSON file to load.
 * @param error On output, contains an error if loading or parsing fails.
 * @return A new document, or nil if loading fails.
 */
+ (nullable instancetype)documentWithContentsOfURL:(NSURL *)fileURL error:(NSError **)error;

/**
 * Creates a new empty document with an empty root object.
 *
 * @return A new empty document.
 */
+ (instancetype)emptyDocument;

/**
 * Creates a new document by building a node tree directly from an object graph.
 *
 * Unlike documentWithData:error:, this does not require the object graph to be JSON-safe.
 * Non-JSON types (e.g., DResourceReference) are preserved as opaque nodes.
 *
 * @param object The root object (typically NSDictionary or NSArray, but may contain non-JSON values).
 * @return A new document.
 */
+ (instancetype)documentWithObject:(id)object;

#pragma mark - Serialization

/**
 * Serializes the document to JSON data.
 *
 * @param error On output, contains an error if serialization fails.
 * @return The JSON data, or nil if serialization fails.
 */
- (nullable NSData *)jsonDataWithError:(NSError **)error;

/**
 * Serializes the document to a pretty-printed JSON string.
 *
 * @return The JSON string, or nil if serialization fails.
 */
- (nullable NSString *)jsonString;

/**
 * Returns YES if the document's node tree contains any opaque (non-JSON) nodes.
 */
- (BOOL)containsOpaqueNodes;

/**
 * Serializes the node tree to a JSON string, replacing opaque values with
 * placeholder strings using the given provider's displayLabelForValue:.
 *
 * Falls back to "Resource" for opaque values the provider can't handle.
 *
 * @param provider The provider to query for display labels (may be nil).
 * @return A JSON string with opaque values replaced by label strings.
 */
- (nullable NSString *)jsonStringReplacingOpaqueValuesWithProvider:(nullable id<DEJOpaqueValueProvider>)provider;

#pragma mark - Modification Tracking

/**
 * Marks the document as modified.
 */
- (void)markModified;

/**
 * Clears the modified flag (typically after saving).
 */
- (void)clearModified;

@end

NS_ASSUME_NONNULL_END
