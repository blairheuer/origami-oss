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

#import <Common/DDocument.h>

NS_ASSUME_NONNULL_BEGIN

@interface DDocument (Subclass)

// Valid filenames
@property (nonatomic, copy) NSSet *filenames;

- (NSData *)readDataForFilename:(NSString *)relativePath error:(NSError **)outError;

// Call the internal logic of DDocument to actually set up the document info &c
- (BOOL)_setupDocumentInfoWithError:(NSError **)outError;
- (void)_setupSystemInfoWithError:(NSError **)outError;

/// Optional method for subclasses to do extra setup after being initialized with serialized representation.
- (void)_setupAfterInitWithSerialized;

// On save, this is called on the subclass
// It returns a context object you can use in the following methods
- (id)beginSaveToURL:(NSURL *)saveURL error:(NSError **)outError;

// is the object the subclass returned from -beginSaveToURL
- (void)addFileData:(NSData *)data
  isAlreadyCompressed:(BOOL)alreadyCompressed
             withPath:(NSString *)path
        toSaveContext:(id)context;

// TODO (13492151): stream inputs to files for efficiency
// - (void)addFileStream:(NSInputStream *)stream withPath:(NSString *)path toSaveContext:(id)context;

- (BOOL)addFileContents:(NSURL *)originalFileURL
    isAlreadyCompressed:(BOOL)alreadyCompressed
               withPath:(NSString *)path
          toSaveContext:(id)context
                  error:(NSError **)outError;

- (BOOL)completeSave:(id)result toURL:(NSURL *)saveURL error:(NSError **)outError;

@end

NS_ASSUME_NONNULL_END
