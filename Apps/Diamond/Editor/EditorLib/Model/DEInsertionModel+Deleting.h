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

#import <EditorModel/DEInsertionModel.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEInsertionModel (Deleting)

/// Deletes the patches and layers with these identifiers from this insertion model's container, with everything deleting
/// them takes along (connections, bindings, the mains of deleted Virtual Sublayers), keeping the focus. Nil when it would
/// delete a Virtual Sublayer without the layer that holds it, which the editor does not allow.
- (nullable DEInsertionModel *)modelByDeletingPatches:(NSArray<NSNumber *> *)patchIdentifiers;

@end

NS_ASSUME_NONNULL_END
