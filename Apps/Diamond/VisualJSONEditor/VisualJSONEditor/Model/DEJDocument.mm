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

#import "DEJDocument.h"

#import "DEJNode.h"
#import "DEJOpaqueValueProvider.h"
#import "DEJUndoManager.h"

NSErrorDomain const DEJDocumentErrorDomain = @"DEJDocumentErrorDomain";

@interface DEJDocument ()
@property (nonatomic, readwrite, strong) DEJNode *rootNode;
@property (nonatomic, readwrite, assign) BOOL isModified;
@property (nonatomic, readwrite, strong) DEJUndoManager *undoManager;
@end

@implementation DEJDocument

#pragma mark - Initialization

- (instancetype)init
{
  DEJNode *rootNode = [DEJNode nodeWithType:DEJNodeTypeObject];
  return [self initWithRootNode:rootNode];
}

- (instancetype)initWithRootNode:(DEJNode *)rootNode
{
  if (self = [super init]) {
    _rootNode = rootNode;
    _isModified = NO;
    _undoManager = [[DEJUndoManager alloc] init];
  }
  return self;
}

#pragma mark - Factory Methods

+ (instancetype)documentWithData:(NSData *)data error:(NSError **)error
{
  if (data.length == 0) {
    if (error) {
      *error = [NSError errorWithDomain:@"DEJDocumentErrorDomain"
                                   code:DEJDocumentErrorEmptyData
                               userInfo:@{
                                 NSLocalizedDescriptionKey : @"The file is empty",
                                 NSLocalizedRecoverySuggestionErrorKey : @"The JSON file contains no data."
                               }];
    }
    return nil;
  }

  NSError *parseError = nil;
  id jsonObject = [NSJSONSerialization JSONObjectWithData:data
                                                  options:NSJSONReadingMutableContainers
                                                    error:&parseError];
  if (jsonObject == nil) {
    if (error) {
      *error = [self enhancedErrorFromJSONParseError:parseError data:data];
    }
    return nil;
  }

  DEJNode *rootNode = [DEJNode nodeFromJSONObject:jsonObject key:nil];
  return [[DEJDocument alloc] initWithRootNode:rootNode];
}

+ (NSError *)enhancedErrorFromJSONParseError:(NSError *)parseError data:(NSData *)data
{
  if (parseError == nil) {
    return [NSError errorWithDomain:@"DEJDocumentErrorDomain"
                               code:DEJDocumentErrorMalformedJSON
                           userInfo:@{NSLocalizedDescriptionKey : @"Unknown JSON parsing error"}];
  }

  // Extract line and column from error description if available
  NSString *originalDescription = parseError.localizedDescription;
  NSString *debugDescription = parseError.userInfo[NSDebugDescriptionErrorKey];

  // Try to find position info in the error
  NSInteger lineNumber = 0;
  NSInteger columnNumber = 0;
  NSString *contextSnippet = nil;

  // NSJSONSerialization provides byte offset in some cases
  NSNumber *offsetNumber = parseError.userInfo[@"NSJSONSerializationErrorIndex"];
  if (offsetNumber != nil) {
    NSUInteger byteOffset = [offsetNumber unsignedIntegerValue];
    [self lineNumber:&lineNumber columnNumber:&columnNumber forByteOffset:byteOffset inData:data];

    // Extract context snippet around the error
    contextSnippet = [self contextSnippetFromData:data atByteOffset:byteOffset];
  }

  // Build enhanced error message
  NSMutableString *description = [NSMutableString stringWithString:@"Invalid JSON"];
  if (lineNumber > 0) {
    [description appendFormat:@" at line %ld", (long)lineNumber];
    if (columnNumber > 0) {
      [description appendFormat:@", column %ld", (long)columnNumber];
    }
  }

  NSMutableString *recoverySuggestion = [NSMutableString string];
  if (debugDescription.length > 0) {
    [recoverySuggestion appendFormat:@"%@", debugDescription];
  } else if (originalDescription.length > 0) {
    [recoverySuggestion appendFormat:@"%@", originalDescription];
  }

  if (contextSnippet.length > 0) {
    if (recoverySuggestion.length > 0) {
      [recoverySuggestion appendString:@"\n\n"];
    }
    [recoverySuggestion appendFormat:@"Near: %@", contextSnippet];
  }

  NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
  userInfo[NSLocalizedDescriptionKey] = description;
  if (recoverySuggestion.length > 0) {
    userInfo[NSLocalizedRecoverySuggestionErrorKey] = recoverySuggestion;
  }
  userInfo[NSUnderlyingErrorKey] = parseError;

  return [NSError errorWithDomain:@"DEJDocumentErrorDomain" code:DEJDocumentErrorMalformedJSON userInfo:userInfo];
}

+ (void)lineNumber:(NSInteger *)outLine
      columnNumber:(NSInteger *)outColumn
     forByteOffset:(NSUInteger)byteOffset
            inData:(NSData *)data
{
  if (byteOffset > data.length) {
    *outLine = 0;
    *outColumn = 0;
    return;
  }

  const char *bytes = (const char *)data.bytes;
  NSInteger line = 1;
  NSInteger column = 1;
  NSInteger lastNewlinePos = -1;

  for (NSUInteger i = 0; i < byteOffset && i < data.length; i++) {
    if (bytes[i] == '\n') {
      line++;
      lastNewlinePos = i;
      column = 1;
    } else {
      column++;
    }
  }

  *outLine = line;
  *outColumn = (byteOffset - lastNewlinePos);
}

+ (NSString *)contextSnippetFromData:(NSData *)data atByteOffset:(NSUInteger)offset
{
  if (data.length == 0 || offset > data.length) {
    return nil;
  }

  // Get 20 characters before and after the error position
  NSUInteger start = (offset > 20) ? offset - 20 : 0;
  NSUInteger end = MIN(offset + 20, data.length);
  NSUInteger length = end - start;

  NSData *snippetData = [data subdataWithRange:NSMakeRange(start, length)];
  NSString *snippet = [[NSString alloc] initWithData:snippetData encoding:NSUTF8StringEncoding];

  if (snippet == nil) {
    // Try ASCII if UTF-8 fails
    snippet = [[NSString alloc] initWithData:snippetData encoding:NSASCIIStringEncoding];
  }

  if (snippet == nil) {
    return nil;
  }

  // Clean up whitespace for display
  snippet = [snippet stringByReplacingOccurrencesOfString:@"\n" withString:@"↵"];
  snippet = [snippet stringByReplacingOccurrencesOfString:@"\t" withString:@"→"];

  // Add ellipsis if truncated
  NSMutableString *result = [NSMutableString string];
  if (start > 0) {
    [result appendString:@"…"];
  }
  [result appendString:snippet];
  if (end < data.length) {
    [result appendString:@"…"];
  }

  return result;
}

+ (instancetype)documentWithContentsOfURL:(NSURL *)fileURL error:(NSError **)error
{
  NSData *data = [NSData dataWithContentsOfURL:fileURL options:0 error:error];
  if (data == nil) {
    return nil;
  }

  DEJDocument *document = [DEJDocument documentWithData:data error:error];
  if (document) {
    document.fileURL = fileURL;
  }
  return document;
}

+ (instancetype)emptyDocument
{
  DEJNode *rootNode = [DEJNode nodeWithType:DEJNodeTypeObject];
  return [[DEJDocument alloc] initWithRootNode:rootNode];
}

+ (instancetype)documentWithObject:(id)object
{
  DEJNode *rootNode = [DEJNode nodeFromObject:object key:nil];
  return [[DEJDocument alloc] initWithRootNode:rootNode];
}

#pragma mark - Serialization

- (NSData *)jsonDataWithError:(NSError **)error
{
  id jsonObject = [self.rootNode jsonObject];
  if (jsonObject == nil) {
    if (error) {
      *error = [NSError errorWithDomain:DEJDocumentErrorDomain
                                   code:DEJDocumentErrorSerializationFailed
                               userInfo:@{NSLocalizedDescriptionKey : @"Failed to serialize document"}];
    }
    return nil;
  }

  return [NSJSONSerialization
    dataWithJSONObject:jsonObject
               options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys | NSJSONWritingFragmentsAllowed
                 error:error];
}

- (NSString *)jsonString
{
  NSError *error = nil;
  NSData *data = [self jsonDataWithError:&error];
  if (data == nil) {
    return nil;
  }
  return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
}

#pragma mark - Modification Tracking

- (void)markModified
{
  self.isModified = YES;
}

- (void)clearModified
{
  self.isModified = NO;
}

#pragma mark - Opaque Node Support

static BOOL nodeTreeContainsOpaque(DEJNode *node)
{
  if (node.type == DEJNodeTypeOpaque) {
    return YES;
  }
  for (DEJNode *child in node.children) {
    if (nodeTreeContainsOpaque(child)) {
      return YES;
    }
  }
  return NO;
}

- (BOOL)containsOpaqueNodes
{
  return nodeTreeContainsOpaque(self.rootNode);
}

static id jsonObjectReplacingOpaque(DEJNode *node, id<DEJOpaqueValueProvider> provider)
{
  switch (node.type) {
    case DEJNodeTypeObject: {
      NSMutableDictionary<NSString *, id> *dict = [NSMutableDictionary dictionaryWithCapacity:node.children.count];
      for (DEJNode *child in node.children) {
        NSString *key = child.key ?: @"";
        dict[key] = jsonObjectReplacingOpaque(child, provider);
      }
      return dict;
    }

    case DEJNodeTypeArray: {
      NSMutableArray<id> *array = [NSMutableArray arrayWithCapacity:node.children.count];
      for (DEJNode *child in node.children) {
        [array addObject:jsonObjectReplacingOpaque(child, provider)];
      }
      return array;
    }

    case DEJNodeTypeOpaque: {
      id value = node.value;
      if (value != nil && provider != nil && [provider canProvideDisplayForValue:value]) {
        return [provider displayLabelForValue:value];
      }
      return DEJNodeTypeDisplayString(DEJNodeTypeOpaque);
    }

    case DEJNodeTypeString:
      return node.value ?: @"";

    case DEJNodeTypeNumber:
      return node.value ?: @0;

    case DEJNodeTypeBoolean:
      return node.value ?: @NO;

    case DEJNodeTypeNull:
      return [NSNull null];

    default:
      return [NSNull null];
  }
}

- (NSString *)jsonStringReplacingOpaqueValuesWithProvider:(id<DEJOpaqueValueProvider>)provider
{
  id jsonObject = jsonObjectReplacingOpaque(self.rootNode, provider);
  if (jsonObject == nil) {
    return nil;
  }

  NSError *error = nil;
  NSData *data = [NSJSONSerialization
    dataWithJSONObject:jsonObject
               options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys | NSJSONWritingFragmentsAllowed
                 error:&error];
  if (data == nil) {
    return nil;
  }
  return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
}

#pragma mark - Description

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@: %p fileURL=%@ modified=%@ root=%@>",
                                    NSStringFromClass([self class]),
                                    self,
                                    self.fileURL.lastPathComponent,
                                    self.isModified ? @"YES" : @"NO",
                                    self.rootNode];
}

@end
