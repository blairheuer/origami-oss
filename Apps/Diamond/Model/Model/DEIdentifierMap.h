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

#import <Model/DEIdentifier.h>

typedef DEIdentifier (^DEIdentifierMap)(DEIdentifier);

/// This just returns the identifier, it's a way to ensure we can pass this as nonnull
D_EXTERN DEIdentifierMap DEIdentifierNoOpMapper(void);
/// This remaps to totally random identifiers
D_EXTERN DEIdentifierMap DEIdentifierMapForReshufflingNotForLocalComponents(void);
/// This remaps to totally random identifiers but it preserves XOR schemes
D_EXTERN DEIdentifierMap DEIdentifierMapForReshufflingButPreservingComponentXORScheme(void);
/// This remaps to deterministic identifiers based on the main and the instanceId
D_EXTERN DEIdentifierMap DEIdentifierMapForCopyingMainComponentToInstance(DEIdentifier instanceID, DEIdentifier mainID);

/**
 Returns an identifier map that is equivalent to applying the given identifier maps in order
 */
D_EXTERN DEIdentifierMap DEComposeIdentifierMaps(DEIdentifierMap first,
                                                 DEIdentifierMap second,
                                                 DEIdentifierMap rest,
                                                 ...) NS_REQUIRES_NIL_TERMINATION;
/**
 Something that can be copied while remapping all the internal
 identifiers with the given identifier map
 */
@protocol DECopyingByRemappingIdentifiers <NSObject>

- (instancetype)copyByApplyingIdentifierMap:(DEIdentifierMap)map;

@end
