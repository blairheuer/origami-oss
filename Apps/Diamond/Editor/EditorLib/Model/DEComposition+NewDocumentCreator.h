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

#import <Model/DEComposition.h>
#import <Model/DIdentifierMutableDictionary.h>

@class DEPatchLibrary;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

struct DEComponentNewDocumentCreator {
  DEComposition *composition = nil;
  DIdentifierDictionary<DEValue *> *values = nil;
};

@interface DEComposition (NewDocumentCreator)

/**
Creates the default document. Because we don't know the device we won't insert a default artboard

@return A new document with patches and values
*/
+ (DEComponentNewDocumentCreator)newDefaultDocumentUsingPatchLibrary:(DEPatchLibrary *)patchLibrary;

+ (DEComponentNewDocumentCreator)newEmptyDocument;

@end

NS_ASSUME_NONNULL_END
